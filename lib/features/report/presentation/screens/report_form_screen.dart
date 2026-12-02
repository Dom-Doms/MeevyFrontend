import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../view_models/report_form_view_model.dart';

/*
 * Schermata per inviare una segnalazione.
 *
 * Il tipo e il contenuto segnalato sono già
 * definiti dal ViewModel della schermata.
 */
class ReportFormScreen extends StatelessWidget {
  final String? targetLabel;

  const ReportFormScreen({super.key, this.targetLabel});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReportFormViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Nuova segnalazione')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: vm.createdReport != null
                ? _buildSuccess(context, vm)
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Icon(
                        Icons.report_outlined,
                        size: 48,
                        color: theme.colorScheme.primary,
                      ),

                      const SizedBox(height: 16),

                      Text(
                        'Invia una segnalazione',
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Descrivi il problema in modo chiaro. '
                        'La segnalazione sarà esaminata '
                        'dai responsabili competenti.',
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 24),

                      Card(
                        elevation: 0,
                        child: ListTile(
                          leading: const Icon(Icons.flag_outlined),
                          title: Text(vm.targetType.label),
                          subtitle: targetLabel == null
                              ? null
                              : Text(targetLabel!),
                        ),
                      ),

                      const SizedBox(height: 20),

                      TextField(
                        enabled: !vm.isSubmitting,
                        maxLength: 1500,
                        minLines: 4,
                        maxLines: 7,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Motivazione',
                          hintText: 'Descrivi il problema...',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                        onChanged: vm.setReason,
                      ),

                      if (vm.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          vm.errorMessage!,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],

                      if (vm.isSubmitting) ...[
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(),
                      ],

                      const SizedBox(height: 20),

                      FilledButton.icon(
                        onPressed: vm.canSubmit
                            ? () async {
                                await vm.submit();
                              }
                            : null,
                        icon: const Icon(Icons.send_outlined),
                        label: Text(
                          vm.isSubmitting
                              ? 'Invio in corso...'
                              : 'Invia segnalazione',
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // Mostra la conferma dopo la risposta del backend.
  Widget _buildSuccess(BuildContext context, ReportFormViewModel vm) {
    final report = vm.createdReport!;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 60),

        Icon(
          Icons.check_circle_outline,
          size: 72,
          color: Theme.of(context).colorScheme.primary,
        ),

        const SizedBox(height: 20),

        Text(
          'Segnalazione inviata',
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 16),

        Text(
          'La segnalazione #${report.id} '
          'è stata registrata correttamente.',
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 12),

        const Text(
          'Puoi consultarne lo stato nella '
          'sezione Le mie segnalazioni.',
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 24),

        if (context.canPop())
          FilledButton(
            onPressed: () => context.pop(true),
            child: const Text('Torna indietro'),
          ),
      ],
    );
  }
}
