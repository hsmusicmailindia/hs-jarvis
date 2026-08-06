import 'package:flutter/material.dart';

import 'app.dart';
import 'services/cloud_backend.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CloudBackend.initialize();
  runApp(const HsMusicApp());
}
