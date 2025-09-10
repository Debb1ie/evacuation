import 'package:flutter/material.dart';

class MonitoringDashboardPage extends StatelessWidget {
  const MonitoringDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather & Flood Dashboard'),
      ),
      body: const Center(
        child: Text(
          'Monitoring Dashboard Content Goes Here',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}