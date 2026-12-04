import 'package:flutter/widgets.dart';

import 'app.dart';
import 'bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deps = await buildDependencies();
  runApp(MinhasLeiturasApp(deps: deps));
}
