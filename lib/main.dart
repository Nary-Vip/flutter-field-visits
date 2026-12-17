// Keep using the SDK's Material library until material_ui is approved.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(const FieldVisitsApp());

class FieldVisitsApp extends StatelessWidget {
  const FieldVisitsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Visits',
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        appBar: AppBar(title: const Text("Today's visits")),
        body: const Center(child: Text('No visits yet')),
      ),
    );
  }
}
