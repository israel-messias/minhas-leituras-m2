import 'package:flutter/material.dart';

import 'session_view_model.dart';

/// View de login e cadastro. Delega toda ação ao [SessionViewModel].
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.session});

  final SessionViewModel session;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final s = widget.session;
    _signUp
        ? s.signUp(_email.text, _password.text)
        : s.signIn(_email.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: ListenableBuilder(
                listenable: widget.session,
                builder: (context, _) {
                  final s = widget.session;
                  return Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.menu_book_rounded,
                          size: 64,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Minhas Leituras',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                        Text(
                          _signUp
                              ? 'Crie sua conta'
                              : 'Entre para ver sua lista',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          key: const Key('login_email'),
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'E-mail',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => (v == null || !v.contains('@'))
                              ? 'Informe um e-mail válido'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('login_password'),
                          controller: _password,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Senha',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => (v == null || v.length < 6)
                              ? 'Mínimo de 6 caracteres'
                              : null,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        if (s.error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            s.error!,
                            key: const Key('login_error'),
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          key: const Key('login_submit'),
                          onPressed: s.busy ? null : _submit,
                          child: s.busy
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(_signUp ? 'Criar conta' : 'Entrar'),
                        ),
                        TextButton(
                          key: const Key('login_toggle'),
                          onPressed: s.busy
                              ? null
                              : () {
                                  s.clearError();
                                  setState(() => _signUp = !_signUp);
                                },
                          child: Text(
                            _signUp ? 'Já tenho conta' : 'Criar uma conta',
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
