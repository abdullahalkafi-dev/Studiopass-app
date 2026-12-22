import 'package:flutter/material.dart';
import 'package:studiopass/core/utils/station_status_link.dart';
import 'widgets/dashboard_content.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // VA1 (D5): load the status feed a moment after Home shows, so station logos can show their
    // status ring. Delayed so it does not compete with Home's own first requests.
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) StationStatusLink.warmUp();
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.transparent, // VA1: MainScreen paints the page background
      body: DashboardContent(),
    );
  }
}
