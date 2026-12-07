import 'package:flutter/material.dart';
import 'package:misatv_mobile/app.dart';
import 'package:misatv_mobile/data/repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Repository.instance.load();
  runApp(const MisaApp());
}
