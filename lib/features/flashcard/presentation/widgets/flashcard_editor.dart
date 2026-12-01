import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../data/models/lease.dart';
import '../../data/repositories/lease_repository.dart';

// Dati aggiornati della flashcard prima dell'editing.
typedef FlashcardSnapshot = ({String question, String answer, int version});

/*
 * Editor riutilizzabile per flashcard personali e di gruppo.
 *
 * Il lease viene acquisito prima dell'apertura,
 * rinnovato durante la modifica e rilasciato
 * quando il dialog viene chiuso.
 */
abstract final class FlashcardEditor {
  static Future<void> open({
    required BuildContext context,
    required int cardId,
    required LeaseRepository leaseRepository,
    required Future<LeaseToken> Function() acquire,
    required Future<FlashcardSnapshot> Function() load,
    required Future<bool> Function(
      String question,
      String answer,
      int version,
      String token,
    )
    save,
    required String? Function() errorText,
  }) async {
    LeaseToken? lease;
    Timer? timer;
    Future<bool>? pendingRenewal;

    bool leaseLost = false;
    VoidCallback? refreshDialog;

    /*
     * Evita richieste di rinnovo sovrapposte.
     *
     * Se il rinnovo fallisce, non permettiamo
     * ulteriori salvataggi con un lease incerto.
     */
    Future<bool> renew() {
      if (leaseLost || lease == null) {
        return Future.value(false);
      }

      if (pendingRenewal != null) {
        return pendingRenewal!;
      }

      final request = leaseRepository
          .renew(cardId: cardId, token: lease!.token)
          .then((updated) {
            lease = updated;
            return true;
          })
          .catchError((Object _) {
            leaseLost = true;
            timer?.cancel();
            refreshDialog?.call();
            return false;
          });

      pendingRenewal = request;

      return request.whenComplete(() {
        pendingRenewal = null;
      });
    }

    try {
      // Il server decide se possiamo iniziare a modificare.
      lease = await acquire();

      // Recuperiamo domanda, risposta e versione
      // dopo aver acquisito il lease.
      final current = await load();

      if (!context.mounted) return;

      String question = current.question;
      String answer = current.answer;
      String? formError;
      bool saving = false;

      final formKey = GlobalKey<FormState>();

      // Il backend usa lease di due minuti.
      // Il rinnovo ogni 45 secondi lascia un margine.
      timer = Timer.periodic(
        const Duration(seconds: 45),
        (_) => unawaited(renew()),
      );

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              refreshDialog = () {
                if (dialogContext.mounted) {
                  setDialogState(() {});
                }
              };

              return PopScope(
                canPop: !saving,
                child: AlertDialog(
                  title: const Text('Modifica flashcard'),
                  content: Form(
                    key: formKey,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextFormField(
                            initialValue: question,
                            enabled: !saving && !leaseLost,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Domanda',
                            ),
                            onChanged: (value) => question = value,
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Inserisci una domanda.'
                                : null,
                          ),

                          const SizedBox(height: 12),

                          TextFormField(
                            initialValue: answer,
                            enabled: !saving && !leaseLost,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              labelText: 'Risposta',
                            ),
                            onChanged: (value) => answer = value,
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Inserisci una risposta.'
                                : null,
                          ),

                          if (leaseLost || formError != null) ...[
                            const SizedBox(height: 16),
                            Text(
                              leaseLost
                                  ? 'La sessione di modifica '
                                        'non è più valida. '
                                        'Chiudi e riapri la flashcard.'
                                  : formError!,
                              style: TextStyle(
                                color: Theme.of(
                                  dialogContext,
                                ).colorScheme.error,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  actions: [
                    TextButton(
                      onPressed: saving
                          ? null
                          : () => Navigator.pop(dialogContext),
                      child: const Text('Annulla'),
                    ),

                    FilledButton(
                      onPressed: saving || leaseLost
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) {
                                return;
                              }

                              setDialogState(() {
                                saving = true;
                                formError = null;
                              });

                              // Ricontrolliamo il lease anche
                              // dopo un'eventuale sospensione dell'app.
                              final valid = await renew();

                              if (!dialogContext.mounted) return;

                              if (!valid) {
                                setDialogState(() {
                                  saving = false;
                                  leaseLost = true;
                                });
                                return;
                              }

                              final success = await save(
                                question.trim(),
                                answer.trim(),
                                current.version,
                                lease!.token,
                              );

                              if (!dialogContext.mounted) return;

                              if (success) {
                                setDialogState(() {
                                  saving = false;
                                });

                                Navigator.pop(dialogContext);
                              } else {
                                setDialogState(() {
                                  saving = false;
                                  formError =
                                      errorText() ?? 'Modifica non riuscita.';
                                });
                              }
                            },
                      child: saving
                          ? const Text('Salvataggio...')
                          : const Text('Salva'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    } on DioException catch (error) {
      if (!context.mounted) return;

      final message = switch (error.response?.statusCode) {
        409 => 'La flashcard è già in modifica da un altro utente.',
        403 => 'Non hai il permesso di modificare questa flashcard.',
        404 => 'Flashcard non disponibile.',
        _ => 'Impossibile avviare la modifica.',
      };

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossibile aprire l’editor. Riprova.'),
          ),
        );
      }
    } finally {
      timer?.cancel();
      refreshDialog = null;

      // Attendiamo l'eventuale rinnovo già iniziato.
      if (pendingRenewal != null) {
        await pendingRenewal;
      }

      // Rilasciamo il lease anche dopo Annulla
      // o un errore durante il caricamento.
      if (lease != null) {
        try {
          await leaseRepository.release(cardId: cardId, token: lease!.token);
        } catch (_) {
          // Il backend farà comunque scadere il lease.
        }
      }
    }
  }
}
