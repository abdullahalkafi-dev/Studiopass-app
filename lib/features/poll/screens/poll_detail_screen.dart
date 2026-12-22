import 'package:flutter/material.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/models/poll_model.dart';
import 'package:studiopass/core/widgets/full_screen_image_viewer.dart';
import 'package:studiopass/features/poll/controllers/poll_controller.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/core/widgets/app_states.dart';

class PollDetailScreen extends StatelessWidget {
  final String pollId;
  final String? controllerTag;
  const PollDetailScreen({super.key, required this.pollId, this.controllerTag});

  @override
  Widget build(BuildContext context) {
    // Use the same controller instance as the source screen if tag is provided
    final controller = controllerTag != null
        ? Get.find<PollController>(tag: controllerTag)
        : Get.put(PollController());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchPollById(pollId);
    });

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
                  color: const Color(0xFF00B4F5).withOpacity(isDark ? 0.15 : 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF00B4F5).withOpacity(0.3)),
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
                final optionLabel = _getOptionLabel(option);
                final optionImg = _getOptionImage(option);
                final optionVotes = _getOptionVotes(option);
                final pct = poll.totalVotes > 0
                    ? (optionVotes / poll.totalVotes * 100).round()
                    : 0;
                final hasVoted = controller.votedPollIds.contains(poll.id);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: (poll.isActive &&
                              !poll.isExpired &&
                              !hasVoted &&
                              !controller.isVoting.value)
                          ? () => controller.votePoll(poll.id, index)
                          : null,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: hasVoted
                              ? const Color(0xFF00B4F5).withOpacity(0.08)
                              : theme.cardTheme.color ?? theme.scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: hasVoted
                                ? const Color(0xFF00B4F5).withOpacity(0.4)
                                : theme.dividerColor.withOpacity(0.5),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      if (hasVoted) ...[
                                        Icon(Icons.check_circle, size: 16, color: AppColorScheme.of(context).accentText),
                                        const SizedBox(width: 8),
                                      ],
                                      Expanded(
                                        child: Text(
                                          optionLabel,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: hasVoted ? FontWeight.w600 : FontWeight.w500,
                                            color: theme.textTheme.bodyLarge?.color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '$pct%',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF00B4F5),
                                  ),
                                ),
                              ],
                            ),
                            if (optionImg != null && optionImg.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: () {
                                  final imgUrl = ProfileController.resolveAvatarUrl(optionImg);
                                  FullScreenImageViewer.show(context, imageUrl: imgUrl);
                                },
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: double.infinity,
                                    color: Colors.black.withOpacity(0.2),
                                    child: AspectRatio(
                                      aspectRatio: 16 / 9,
                                      child: AppNetworkImage(url: ProfileController.resolveAvatarUrl(optionImg), fit: BoxFit.contain, fallback: const SizedBox.shrink()),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: poll.totalVotes > 0 ? optionVotes / poll.totalVotes : 0,
                              backgroundColor: theme.dividerColor.withOpacity(0.3),
                              color: const Color(0xFF00B4F5),
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$optionVotes votes',
                              style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                            ),
                          ],
                        ),
                      ),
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
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 16, color: AppColorScheme.of(context).accentText),
                      const SizedBox(width: 6),
                      Text(
                        'You have already voted in this poll',
                        style: TextStyle(fontSize: 13, color: AppColorScheme.of(context).accentText, fontWeight: FontWeight.w500),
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

String _getOptionLabel(dynamic opt) {
  if (opt == null) return '';
  if (opt is PollOption) return opt.label;
  if (opt is Map) return opt['label']?.toString() ?? '';
  try { return (opt as dynamic).label?.toString() ?? ''; } catch (_) { return ''; }
}

String? _getOptionImage(dynamic opt) {
  if (opt == null) return null;
  if (opt is PollOption) return opt.imageUrl;
  if (opt is Map) return (opt['imageUrl'] ?? opt['image'])?.toString();
  try { return (opt as dynamic).imageUrl?.toString() ?? (opt as dynamic).image?.toString(); } catch (_) { return null; }
}

int _getOptionVotes(dynamic opt) {
  if (opt == null) return 0;
  if (opt is PollOption) return opt.votes;
  if (opt is Map) return (opt['votes'] as num?)?.toInt() ?? 0;
  try { return ((opt as dynamic).votes as num).toInt(); } catch (_) { return 0; }
}
