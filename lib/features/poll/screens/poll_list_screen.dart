import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/features/poll/controllers/poll_controller.dart';
import 'package:studiopass/features/poll/screens/poll_detail_screen.dart';
import 'package:studiopass/core/widgets/app_states.dart';

class PollListScreen extends StatelessWidget {
  const PollListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(PollController());
    final station = Get.arguments;
    final stationId = station?.id;
    final theme = Theme.of(context);

    // Fetch polls for this station on first load
    if (controller.polls.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.refreshPolls(stationId: stationId);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Polls', style: TextStyle(fontWeight: FontWeight.w600)),
        elevation: 0,
      ),
      body: Obx(() {
        final displayPolls = controller.filteredPolls;

        return Column(
          children: [
            // Summary Header
            if (!controller.isLoading.value && controller.polls.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    _buildSummaryChip(label: '${controller.activeCount} active', color: Colors.green),
                    const SizedBox(width: 8),
                    _buildSummaryChip(label: '${controller.completedCount} completed', color: Colors.grey),
                  ],
                ),
              ),

            // Tab Filters
            if (!controller.isLoading.value && controller.polls.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _buildTab(context, controller, 'all', 'All'),
                    const SizedBox(width: 8),
                    _buildTab(context, controller, 'active', 'Active'),
                    const SizedBox(width: 8),
                    _buildTab(context, controller, 'completed', 'Completed'),
                  ],
                ),
              ),

            const SizedBox(height: 8),

            // Poll List
            Expanded(
              child: _buildContent(context, controller, displayPolls),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildSummaryChip({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  Widget _buildTab(BuildContext context, PollController controller, String value, String label) {
    final isActive = controller.activeFilter.value == value;
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () => controller.activeFilter.value = value,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF00B2FF) : theme.dividerColor.withOpacity(0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isActive ? Colors.white : theme.textTheme.bodySmall?.color,
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, PollController controller, List displayPolls) {
    final theme = Theme.of(context);

    if (controller.isLoading.value && controller.polls.isEmpty) {
      return AppSkeletons.cards();
    }

    if (displayPolls.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.how_to_vote_outlined, size: 48, color: theme.textTheme.bodySmall?.color?.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(
              controller.polls.isEmpty ? 'No polls yet' : 'No polls in this category',
              style: TextStyle(fontSize: 16, color: theme.textTheme.bodySmall?.color),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => controller.refreshPolls(),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: displayPolls.length,
        itemBuilder: (context, index) {
          final poll = displayPolls[index];
          final isActive = poll.isActive && !poll.isExpired;
          final hasVoted = controller.votedPollIds.contains(poll.id);

          return GestureDetector(
            onTap: () => Get.to(() => PollDetailScreen(pollId: poll.id)),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.cardTheme.color ?? theme.scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isActive
                      ? const Color(0xFF00B2FF).withOpacity(0.3)
                      : theme.dividerColor.withOpacity(0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status badge + Question
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.green.withOpacity(0.1)
                              : Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isActive ? 'ACTIVE' : 'COMPLETED',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isActive ? Colors.green[700] : Colors.grey[600],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          poll.question,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Show name (if assigned)
                  if (poll.showName != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.tv, size: 14, color: theme.textTheme.bodySmall?.color),
                        const SizedBox(width: 4),
                        Text(
                          poll.showName!,
                          style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 12),

                  // Bottom row: votes + expiry + CTA
                  Row(
                    children: [
                      Icon(Icons.how_to_vote_outlined, size: 16, color: theme.textTheme.bodySmall?.color),
                      const SizedBox(width: 4),
                      Text(
                        '${poll.totalVotes} votes',
                        style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                      ),
                      const Spacer(),
                      if (poll.expiresAt != null) ...[
                        Icon(Icons.access_time, size: 14, color: theme.textTheme.bodySmall?.color),
                        const SizedBox(width: 4),
                        Text(
                          poll.expiryLabel,
                          style: TextStyle(
                            fontSize: 11,
                            color: poll.isExpired ? Colors.red[400] : theme.textTheme.bodySmall?.color,
                            fontWeight: poll.isExpired ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: hasVoted
                              ? Colors.green.withOpacity(0.15)
                              : isActive
                                  ? const Color(0xFF00B2FF)
                                  : theme.dividerColor.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          hasVoted
                              ? '✓ Voted'
                              : isActive
                                  ? 'Vote Now'
                                  : 'View Results',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: hasVoted
                                ? Colors.green[700]
                                : isActive
                                    ? Colors.white
                                    : theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
