import 'package:firebase_core/firebase_core.dart';

/// Configuração pública do app Android no Firebase (não é segredo: o
/// acesso aos dados é controlado por Authentication e firestore.rules).
class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDmEQQuFtsq43VcH7-KRuC81bZbk_Ywr64',
    appId: '1:1074932371452:android:7bb4876e562c4656db2c79',
    messagingSenderId: '1074932371452',
    projectId: 'minhas-leituras-m2-051f',
    storageBucket: 'minhas-leituras-m2-051f.firebasestorage.app',
  );
}
