import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_dependencies.dart';
import 'features/auth/login_page.dart';
import 'features/auth/session_view_model.dart';
import 'features/readings/readings_page.dart';

class MinhasLeiturasApp extends StatefulWidget {
  const MinhasLeiturasApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<MinhasLeiturasApp> createState() => _MinhasLeiturasAppState();
}

class _MinhasLeiturasAppState extends State<MinhasLeiturasApp> {
  late final SessionViewModel _session = SessionViewModel(
    widget.deps.auth,
    onSignedOut: widget.deps.readings.clearLocal,
  );

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Minhas Leituras',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF00695C),
        useMaterial3: true,
      ),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ListenableBuilder(
        listenable: _session,
        builder: (context, _) {
          // Proteção de rota: a lista só existe com sessão autenticada.
          return switch (_session.status) {
            SessionStatus.unknown => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            SessionStatus.unauthenticated => LoginPage(session: _session),
            SessionStatus.authenticated => ReadingsPage(
              key: ValueKey(_session.user!.uid),
              session: _session,
              deps: widget.deps,
            ),
          };
        },
      ),
    );
  }
}
