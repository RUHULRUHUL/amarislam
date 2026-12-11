import 'package:amarislam/app/app.dart';
import 'package:amarislam/app/bindings.dart';
import 'package:amarislam/core/error_handler.dart';
import 'package:amarislam/storage/hive_helper.dart';
import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  await HiveHelper().init();
  DependencyInjection().dependencies();
  runApp(const MyApp());
}
