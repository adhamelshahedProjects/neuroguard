import 'package:flutter/material.dart';

import 'app.dart';
import 'state/neuroguard_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = NeuroGuardController();
  // Begin loading theme preference, saved local history, and TFLite runtime.
  controller.bootstrap();
  runApp(NeuroGuardApp(controller: controller));
}
