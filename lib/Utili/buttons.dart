import 'package:flutter/material.dart';

class Buttons extends StatelessWidget {
  final String text;
  final VoidCallback onpressed;

  const Buttons({super.key, required this.text, required this.onpressed});

  @override
  Widget build(BuildContext context) {
    return MaterialButton(
      onPressed: onpressed,
      color: Colors.grey[800],
      child: Text(text, style: TextStyle(color: Colors.white)),
    );
  }
}
