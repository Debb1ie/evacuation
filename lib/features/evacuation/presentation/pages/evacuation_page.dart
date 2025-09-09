import 'package:flutter/material.dart';

class EvacuationPage extends StatelessWidget {
  const EvacuationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Evacuation Centers'),
      ),
      body: const Center(
        child: Text(
          'Evacuation Center List Goes Here',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}