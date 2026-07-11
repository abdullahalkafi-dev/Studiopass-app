import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/features/poll/controllers/poll_controller.dart';

class PollDetailScreen extends StatelessWidget {
  final String pollId;
  const PollDetailScreen({super.key, required this.pollId});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(PollController());
    controller.fetchPollById(pollId);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Poll Details', style: TextStyle(fontWeight: FontWeight.w600)),
        elevation: 0,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final poll = controller.selectedPoll.value;
        if (poll == null) {
          return const Center(child: Text('Poll not found'));
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Question
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF00B2FF).withOpacity(isDark ? 0.15 : 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF00B2FF).withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      poll.question,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (poll.showName != null) ...[
                          Icon(Icons.tv, size: 14, color: theme.textTheme.bodySmall?.color),
                          const SizedBox(width: 4),
                          Text(poll.showName!, style: TextStyle(fontSize: 13, color: theme.textTheme.bodySmall?.color)),
                          const SizedBox(width: 12),
                        ],
                        Icon(Icons.how_to_vote, size: 14, color: theme.textTheme.bodySmall?.color),
                        const SizedBox(width: 4),
                        Text('${poll.totalVotes} votes', style: TextStyle(fontSize: 13, color: theme.textTheme.bodySmall?.color)),
                      ],
                    ),
                    if (poll.expiresAt != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.access_time, size: 14, color: poll.isExpired ? Colors.red[400] : theme.textTheme.bodySmall?.color),
                          const SizedBox(width: 4),
                          Text(
                            poll.isExpired ? 'This poll has expired' : 'Expires in ${poll.expiryLabel}',
                            style: TextStyle(
                              fontSize: 12,
                              color: poll.isExpired ? Colors.red[400] : theme.textTheme.bodySmall?.color,
                              fontWeight: poll.isExpired ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Options
              Text('Options', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.textTheme.bodyLarge?.color)),
              const SizedBox(height: 12),
              ...List.generate(poll.options.length, (index) {
                final option = poll.options[index];
                final pct = poll.totalVotes > 0
                    ? (option.votes / poll.totalVotes * 100).round()
                    : 0;
                return GestureDetector(
                  onTap: (poll.isActive && !poll.isExpired && !controller.votedPollIds.contains(poll.id))
                      ? () => controller.votePoll(poll.id, index)
                      : null,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color ?? theme.scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                option.label,
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: theme.textTheme.bodyLarge?.color),
                              ),
                            ),
                            Text(
                              '$pct%',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF00B2FF),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: poll.totalVotes > 0 ? option.votes / poll.totalVotes : 0,
                          backgroundColor: theme.dividerColor.withOpacity(0.3),
                          color: const Color(0xFF00B2FF),
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${option.votes} votes',
                          style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              if (poll.isCompleted || poll.isExpired) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.dividerColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'This poll is closed. Voting is no longer available.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: theme.textTheme.bodySmall?.color),
                  ),
                ),
              ] else if (controller.votedPollIds.contains(poll.id)) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 16, color: Colors.blue[700]),
                      const SizedBox(width: 6),
                      Text(
                        'You have already voted in this poll',
                        style: TextStyle(fontSize: 13, color: Colors.blue[700], fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      }),
    );
  }
}
