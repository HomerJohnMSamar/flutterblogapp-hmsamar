import 'package:flutter/material.dart';
import 'package:flutter_application_2/pages/HomePage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://rvougnfoxejnrbmzanat.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJ2b3VnbmZveGVqbnJibXphbmF0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjgzMzU4MTAsImV4cCI6MjA4MzkxMTgxMH0.AtpF6rcotAgpv5DL5QJ1aHKYmleS61qiE0Bm4bHlWBo',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      title: 'Flutter Blog App',
      home: const HomePage(),
    );
  }
}