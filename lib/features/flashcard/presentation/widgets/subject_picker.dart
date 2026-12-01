import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../subject/data/repositories/subjects_repository.dart';
import '../../../subject/presentation/view_models/subjects_view_model.dart';

/*
 * Permette di scegliere una materia personale
 * come destinazione di una flashcard duplicata.
 *
 * Riutilizza il ViewModel delle materie esistente.
 */
class SubjectPicker extends StatelessWidget {
  const SubjectPicker({super.key});

  /*
   * Apre il selettore e restituisce l'ID
   * della materia scelta, oppure null se annullato.
   */
  static Future<int?> pick(BuildContext context) {
    final dio = context.read<Dio>();

    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return ChangeNotifierProvider(
          create: (_) => SubjectsViewModel(SubjectsRepository(dio))..load(),
          child: const SubjectPicker(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SubjectsViewModel>();
    final theme = Theme.of(context);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.6,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Scegli una materia', style: theme.textTheme.titleLarge),

            const SizedBox(height: 8),

            const Text(
              'La flashcard verrà copiata nella materia '
              'selezionata e sarà indipendente '
              'da quella condivisa.',
            ),

            const SizedBox(height: 20),

            Expanded(child: _buildContent(context, vm)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, SubjectsViewModel vm) {
    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (vm.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(vm.errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: vm.load,
              icon: const Icon(Icons.refresh),
              label: const Text('Riprova'),
            ),
          ],
        ),
      );
    }

    if (vm.subjects.isEmpty) {
      return const Center(
        child: Text(
          'Non hai ancora materie personali.\n'
          'Crea una materia prima di duplicare '
          'la flashcard.',
          textAlign: TextAlign.center,
        ),
      );
    }

    // Mostra esclusivamente le materie dell'utente.
    return ListView.separated(
      itemCount: vm.subjects.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final subject = vm.subjects[index];

        return Card(
          elevation: 0,
          child: ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(subject.name),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).pop(subject.id);
            },
          ),
        );
      },
    );
  }
}
