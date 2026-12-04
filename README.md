# Minhas Leituras

Trabalho final de **Desenvolvimento Mobile II** (Unilavras, 2º semestre/2026).

Aplicativo Flutter para quem quer organizar a própria lista de leitura:
a pessoa entra com e-mail e senha, busca livros na **Open Library**,
adiciona à sua lista no **Cloud Firestore** (somente ela vê os próprios
documentos), marca a situação (quero ler / lendo / lido), pode ler o
**ISBN pela câmera** e continua vendo a última lista salva quando está
sem rede.

## Arquitetura (MVVM)

```
View (lib/features/*/..._page.dart)
  └─> ViewModel (ChangeNotifier, estados selados em lib/core/view_state.dart)
        └─> Repository (lib/features/readings/readings_repository.dart)
              ├─> Service remoto: FirestoreReadingsSource (cloud_firestore)
              └─> Cache local: ReadingsLocalCache (shared_preferences)
Services: OpenLibraryService (http), FirebaseAuthService (firebase_auth),
          PermissionHandlerGateway (permission_handler), mobile_scanner_view.dart
Composição: lib/bootstrap.dart -> AppDependencies
```

As Views não importam Firebase, `http` nem plugins nativos.

## Requisitos

- Flutter **3.47.6** (Dart 3.13.5), Android SDK, JDK 21
- Node 22 (apenas para os testes de regras/Emulator Suite)

## Configuração segura

- `lib/firebase_options.dart` contém apenas a configuração **pública** do app
  Android no Firebase. A proteção dos dados está em `firestore.rules`.
- A chave de upload (`upload-keystore.jks`) e `android/key.properties`
  **não estão no Git**. No CI são recriados a partir de GitHub Secrets.
  Sem `key.properties`, `flutter build apk --release` compila com a chave
  de debug (apenas para uso local; não é o candidato avaliado).

## Reproduzir

```sh
git clone https://github.com/israel-messias/minhas-leituras-m2.git
cd minhas-leituras-m2
git checkout m2-final
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test test/                       # unidade + widget (fakes, sem rede)
dart run tool/api_smoke.dart             # Open Library real: online, falha e timeout
flutter run                              # usa o projeto Firebase real
```

Regras do Firestore (Emulator Suite):

```sh
npm ci --prefix tests/rules
npx firebase-tools emulators:exec --only firestore --project demo-minhas-leituras "npm --prefix tests/rules test"
```

Jornada de integração (Android Emulator + Auth/Firestore Emulator no host):

```sh
npx firebase-tools emulators:start --only auth,firestore --project <projectId>
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart --dart-define=USE_FIREBASE_EMULATOR=true
```

Release:

```sh
flutter build apk --release
flutter build appbundle --release
```

O workflow `.github/workflows/ci.yml` executa tudo isso a cada push e, em
tags, publica APK e AAB assinados na página de Releases.

## Offline e privacidade

- Sem rede, a lista vem do cache local com a faixa
  “Offline — dados salvos às HH:MM” e fica **somente leitura**.
  O cache é substituído a cada leitura bem-sucedida e apagado no logout.
- A câmera é pedida só ao tocar em “Ler ISBN”. Negada ou indisponível,
  o formulário oferece “Digitar ISBN”. Quadros da câmera não são gravados;
  apenas o número do ISBN é guardado. Nenhum log registra e-mail, token ou
  conteúdo pessoal.

## Fontes

Flutter e Dart (docs.flutter.dev), FlutterFire (firebase.flutter.dev),
Firebase Security Rules e Emulator Suite (firebase.google.com/docs),
Open Library Search API (openlibrary.org/dev/docs/api/search),
pacotes listados em `pubspec.yaml`. Código escrito com apoio do assistente
de IA Claude (Anthropic), revisado e validado pelo autor.
