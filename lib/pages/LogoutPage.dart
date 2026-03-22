import 'package:flutter/material.dart';
import 'package:flutter_application_2/pages/HomePage.dart';

class Logoutpage extends StatefulWidget {
  const Logoutpage({super.key});

  @override
  State<Logoutpage> createState() => _LogoutpageState();
}

class _LogoutpageState extends State<Logoutpage> {
  @override
  Widget build(BuildContext context) {
    return const HomePage();
  }
}