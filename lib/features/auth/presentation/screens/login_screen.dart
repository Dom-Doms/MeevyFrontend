import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../app/session/session_view_model.dart';
import '../../../../app/theme/meevy_theme.dart';
import '../view_models/login_view_model.dart';

// Schermata di accesso a Meevy.
// La logica di autenticazione rimane nel LoginViewModel.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _showPassword = false;

  // Invia le credenziali e conferma la sessione se il login riesce.
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final success = await context.read<LoginViewModel>().login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      context.read<SessionViewModel>().onLoginSucceeded();
    }
  }

  // Apre la registrazione tramite GoRouter.
  Future<void> _openRegister() async {
    final registered = await context.push<bool>(AppRoutes.register);

    if (!mounted) return;

    if (registered == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account creato con successo! Ora puoi accedere.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(
    String label,
    IconData icon, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF53665A)),
      prefixIcon: Icon(icon, color: MeevyTheme.darkGreen),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: MeevyTheme.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFB9C9BD)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: MeevyTheme.primaryGreen, width: 1.5),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD6E1D9)),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.error,
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MeevyTheme.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // La pagina rimane scorrevole sui dispositivi piccoli e con tastiera.
            final heroHeight = (constraints.maxHeight * 0.36)
                .clamp(170.0, 285.0)
                .toDouble();

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(26, 16, 26, 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 440,
                    minHeight: (constraints.maxHeight - 32)
                        .clamp(0.0, double.infinity)
                        .toDouble(),
                  ),
                  child: Consumer<LoginViewModel>(
                    builder: (context, login, _) {
                      final warning =
                          context.watch<SessionViewModel>().logoutWarning;

                      return Form(
                        key: _formKey,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _LoginHero(height: heroHeight),
                            const SizedBox(height: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Accedi',
                                  style: TextStyle(
                                    fontSize: 46,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.8,
                                    height: 1.12,
                                    color: MeevyTheme.darkGreen,
                                  ),
                                ),
                                const SizedBox(height: 26),
                                TextFormField(
                                  controller: _emailController,
                                  enabled: !login.isLoading,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autocorrect: false,
                                  decoration: _decoration('Email', Icons.mail_outline),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Inserisci la tua email';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _passwordController,
                                  enabled: !login.isLoading,
                                  obscureText: !_showPassword,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) {
                                    if (!login.isLoading) _login();
                                  },
                                  decoration: _decoration(
                                    'Password',
                                    Icons.lock_outline,
                                    suffixIcon: IconButton(
                                      tooltip: _showPassword
                                          ? 'Nascondi password'
                                          : 'Mostra password',
                                      onPressed: login.isLoading
                                          ? null
                                          : () => setState(() {
                                              _showPassword = !_showPassword;
                                            }),
                                      icon: Icon(
                                        _showPassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: MeevyTheme.darkGreen,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Inserisci la password';
                                    }
                                    return null;
                                  },
                                ),
                                if (warning != null) ...[
                                  const SizedBox(height: 16),
                                  Text(warning),
                                ],
                                if (login.errorMessage != null) ...[
                                  const SizedBox(height: 16),
                                  Text(
                                    login.errorMessage!,
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 26),
                                FilledButton(
                                  onPressed: login.isLoading ? null : _login,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: MeevyTheme.darkGreen,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(56),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  child: login.isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text('Accedi'),
                                            SizedBox(width: 12),
                                            Icon(Icons.arrow_forward, size: 22),
                                          ],
                                        ),
                                ),
                                const SizedBox(height: 19),
                                const Row(
                                  children: [
                                    Expanded(child: Divider(color: Color(0xFFD0DBD2))),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 15),
                                      child: Text(
                                        'oppure',
                                        style: TextStyle(color: Color(0xFF53665A)),
                                      ),
                                    ),
                                    Expanded(child: Divider(color: Color(0xFFD0DBD2))),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                // La modalità ospite continua a usare la sessione esistente.
                                OutlinedButton(
                                  onPressed: login.isLoading
                                      ? null
                                      : () => context.read<SessionViewModel>().enterGuestMode(),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: MeevyTheme.darkGreen,
                                    minimumSize: const Size.fromHeight(56),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                    side: const BorderSide(color: MeevyTheme.primaryGreen),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  child: const Text(
                                    'Usa il Pomodoro come Guest',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 18),
                              child: Column(
                                children: [
                                  const Divider(color: Color(0xFFDCE6DE)),
                                  TextButton(
                                    onPressed: login.isLoading ? null : _openRegister,
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: 'Non hai un account? ',
                                            style: TextStyle(
                                              color: login.isLoading
                                                  ? null
                                                  : const Color(0xFF53665A),
                                            ),
                                          ),
                                          const TextSpan(
                                            text: 'Registrati',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              decoration: TextDecoration.underline,
                                            ),
                                          ),
                                        ],
                                      ),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// Intestazione puramente grafica: logo ufficiale e immagine decorativa.
class _LoginHero extends StatelessWidget {
  const _LoginHero({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            top: 54,
            child: Image.asset(
              'assets/branding/login_hero.png',
              fit: BoxFit.contain,
              alignment: Alignment.bottomRight,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          Align(
            alignment: Alignment.topLeft,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/branding/meevy_icon.png',
                    width: 48,
                    height: 48,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Meevy',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8,
                          color: MeevyTheme.darkGreen,
                          height: 1.1,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'PICCOLI PASSI, GRANDI TRAGUARDI',
                        style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF53665A),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
