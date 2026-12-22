import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import '../controllers/main_controller.dart';
import '../widgets/custom_bottom_nav_bar.dart';
import '../../../core/widgets/va_background.dart';
import '../../home/screens/home_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../chat/screens/chat_list_screen.dart';
import '../../call/screens/call_list_screen.dart';
import '../../call/widgets/call_bar.dart';
import '../../status/screens/status_list_screen.dart';

class MainScreen extends GetView<MainController> {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // VA1: one page background behind the status bar, every tab and the glass nav bar
    return VaScaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Active call bar (persistent across tabs)
            const CallBar(),
            // "No connection" / "Slow connection" strip
            const OfflineBanner(),
            // Tab content
            Expanded(
              child: Obx(
                () => _LazyIndexedStack(
                  index: controller.selectedIndex.value,
                  builders: const [
                    HomeScreen.new,
                    ChatListScreen.new,
                    StatusListScreen.new,
                    CallListScreen.new,
                    ProfileScreen.new,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomNavBar(),
    );
  }
}

/// Like [IndexedStack], but a tab is created the first time it is opened (and then kept alive).
/// Building all five tabs at start fired every tab's requests at the same moment, which on a slow
/// connection delayed the first paint of Home.
class _LazyIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget Function()> builders;

  const _LazyIndexedStack({required this.index, required this.builders});

  @override
  State<_LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<_LazyIndexedStack> {
  final Set<int> _visited = <int>{};

  @override
  Widget build(BuildContext context) {
    _visited.add(widget.index);
    return IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.builders.length; i++)
          _visited.contains(i) ? widget.builders[i]() : const SizedBox.shrink(),
      ],
    );
  }
}
