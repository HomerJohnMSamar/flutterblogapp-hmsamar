import 'package:flutter/material.dart';

class AppStyles {

  static const titleText = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
  );

  static const inputDecoration = InputDecoration(
    border: OutlineInputBorder(),
  );

  static final panelDecoration = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(10),
    boxShadow: const [
      BoxShadow(
        blurRadius: 10,
        color: Colors.black12,
        offset: Offset(0, 4),
      )
    ],
  );
}