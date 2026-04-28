import 'package:flutter/material.dart';
import 'widgets/dashboard_content.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: DashboardContent(),
    );
  }
}
