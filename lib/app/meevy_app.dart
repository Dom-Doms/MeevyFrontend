import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/meevy_theme.dart';
import 'package:go_router/go_router.dart';
import 'navigation/app_router.dart';

import 'session/session_view_model.dart';

/*
 * Configura l'applicazione Flutter e seleziona
 * le schermate in base allo stato di autenticazione.
 */
class MeevyApp extends StatefulWidget {
  const MeevyApp({super.key});

  @override
  State<MeevyApp> createState() => _MeevyAppState();
}

class _MeevyAppState extends State<MeevyApp> {
  late final GoRouter _router;
  @override
  void initState() {
    super.initState();

    final session = context.read<SessionViewModel>();

    // Il router è creato una sola volta.
    _router = AppRouter.create(session);

    // Verifica la sessione dopo il primo frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      session.initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Meevy',
      debugShowCheckedModeBanner: false,

      // Conserviamo il tema esistente.
      theme: MeevyTheme.light,

      // Tutta la navigazione passa dal router centrale.
      routerConfig: _router,
    );
  }

  @override
  void dispose() {
    // Rilascia le risorse del router.
    _router.dispose();
    super.dispose();
  }
}
