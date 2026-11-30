import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/*
 * Contenitore principale dell'utente autenticato.
 *
 * Gestisce la navigazione tra le sezioni dell'app,
 * mantenendo una barra inferiore sempre visibile.
 */
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // La tab Pomodoro è selezionata inizialmente.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // go_router conserva la pagina di ogni tab.
      body: widget.navigationShell,

      bottomNavigationBar: NavigationBar(
        selectedIndex: widget.navigationShell.currentIndex,

        onDestinationSelected: (index) {
          // Cambia tab senza perdere lo stack corrente.
          widget.navigationShell.goBranch(index);
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Materie',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Gruppi',
          ),
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer),
            label: 'Pomodoro',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profilo',
          ),
        ],
      ),
    );
  }
}
