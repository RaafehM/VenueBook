import 'package:flutter/material.dart';
import 'package:venuebook/app/database_loader.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Don't start database initialization here - let DatabaseLoader handle it
  // after the first frame renders to avoid blocking the main thread
  runApp(const DatabaseLoader());
}
