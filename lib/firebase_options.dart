import 'package:firebase_core/firebase_core.dart';

/// Configuração pública do app Android no Firebase (não é segredo: o
/// acesso aos dados é controlado por Authentication e firestore.rules).
class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'PENDENTE_API_KEY',
    appId: 'PENDENTE_APP_ID',
    messagingSenderId: 'PENDENTE_SENDER_ID',
    projectId: 'demo-minhas-leituras',
  );
}
