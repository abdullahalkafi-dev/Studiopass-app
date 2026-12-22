import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/app_theme.dart';

import '../models/challenge_model.dart';

/// VA1 challenge card (client "promo" card): banner photo or gradient,
/// type badge, countdown, title, host × sponsor, prize and an Enter pill.
class VaChallengeCard extends StatefulWidget {
  final ChallengeModel challenge;
  final String hostName;
  final VoidCallback onTap;

  const VaChallengeCard({
    super.key,
    required this.challenge,
    required this.hostName,
    required this.onTap,
  });

  @override
  State<VaChallengeCard> createState() => _VaChallengeCardState();
}

class _VaChallengeCardState extends State<VaChallengeCard> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Refresh the countdown text every 30 s while the card is visible
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static String _span(Duration d) {
    if (d.inDays >= 1) return '${d.inDays}d ${d.inHours % 24}h';
    if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m';
    if (d.inMinutes >= 1) return '${d.inMinutes}m';
    return '<1m';
  }

  String? _countdown(ChallengeModel c) {
    final now = DateTime.now();
    final start = (c.startsAt ?? c.startDate).toLocal();
    final end = (c.endsAt ?? c.endDate).toLocal();
    switch (c.status) {
      case 'scheduled':
        return start.isAfter(now) ? 'Starts in ${_span(start.difference(now))}' : 'Starting';
      case 'active':
        return end.isAfter(now) ? 'Ends in ${_span(end.difference(now))}' : 'Ending';
      case 'completed':
        return 'Ended';
      case 'cancelled':
        return 'Cancelled';
      default:
        return null;
    }
  }

  String _badge(ChallengeModel c) {
    switch (c.type) {
      case 'quiz':
        return 'QUIZ · PLAY & WIN';
      case 'fastest_answer':
        return 'FASTEST WINS';
      case 'question_of_day':
        return 'QUESTION OF THE DAY';
      default:
        return c.typeLabel.toUpperCase();
    }
  }

  String _prize(ChallengeModel c) {
    final value = c.prizeValue?.trim() ?? '';
    final label = c.prizeLabel?.trim() ?? '';
    if (value.isNotEmpty) {
      final amount = int.tryParse(value.replaceAll(',', ''));
      final money = c.currency != null && amount != null;
      final v = money ? '${c.currency} ${_thousands(amount)}' : value;
      // Money prizes read "UGX 20000 · Mobile Money"; item prizes show the item name
      return money && label.isNotEmpty ? '$v · $label' : v;
    }
    if (c.rewardText.isNotEmpty) return c.rewardText;
    return label.isNotEmpty ? label : 'Prize to win';
  }

  /// 50000 -> "50,000"
  static String _thousands(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.challenge;
    final canPlay = c.status == 'active' && !c.hasParticipated;
    final ended = c.status == 'completed' || c.status == 'cancelled';
    final cover = c.coverImage != null ? ApiEndpoints.minioImageUrl(c.coverImage!) : '';
    final countdown = _countdown(c);
    final sponsor = c.sponsorName?.trim() ?? '';
    final host = widget.hostName.trim();
    final byline = [if (host.isNotEmpty) host, if (sponsor.isNotEmpty) sponsor].join(' × ');

    final ctaText = canPlay
        ? 'Enter'
        : c.hasParticipated || ended
            ? 'Results'
            : 'Soon';

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 14.h),
        constraints: BoxConstraints(minHeight: 215.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22.r),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7A1D4F).withValues(alpha: 0.22),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22.r),
          child: Stack(
            children: [
              // ── Art: banner photo, else gradient with a large trophy mark ──
              Positioned.fill(child: _Fallback(dimmed: ended)),
              if (cover.isNotEmpty)
                Positioned.fill(
                  child: CachedNetworkImage(
                    imageUrl: cover,
                    fit: BoxFit.cover,
                    fadeInDuration: const Duration(milliseconds: 200),
                    errorWidget: (_, _, _) => const SizedBox.shrink(),
                    color: ended ? Colors.black.withValues(alpha: 0.35) : null,
                    colorBlendMode: ended ? BlendMode.darken : null,
                  ),
                ),
              // ── Readability overlay ──
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, 0.38, 1],
                      colors: [
                        Colors.black.withValues(alpha: 0.30),
                        Colors.black.withValues(alpha: 0.05),
                        Colors.black.withValues(alpha: 0.82),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 14.h, 14.w, 14.h),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: 187.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Wrap(
                              spacing: 6.w,
                              runSpacing: 6.h,
                              children: [
                                _Pill(
                                  gradient: AppColors.fireGradient,
                                  child: Text(_badge(c), style: _pillText()),
                                ),
                                if (c.hasParticipated)
                                  _Pill(
                                    color: Colors.white.withValues(alpha: 0.20),
                                    child: Text('PLAYED', style: _pillText()),
                                  ),
                                if (c.billingMode == 'credits' && c.creditCost > 0)
                                  _Pill(
                                    color: Colors.white.withValues(alpha: 0.20),
                                    child: Text(
                                      '${c.creditCost} CREDIT${c.creditCost > 1 ? 'S' : ''}',
                                      style: _pillText(),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (countdown != null) ...[
                            SizedBox(width: 8.w),
                            _Pill(
                              color: Colors.black.withValues(alpha: 0.38),
                              border: Colors.white.withValues(alpha: 0.22),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(LucideIcons.clock, size: 12.sp, color: Colors.white),
                                  SizedBox(width: 4.w),
                                  Text(countdown, style: _pillText(weight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: 40.h),
                      Text(
                        c.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppFonts.display,
                          fontSize: 23.sp,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                      if (byline.isNotEmpty) ...[
                        SizedBox(height: 4.h),
                        Text(
                          byline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                      SizedBox(height: 12.h),
                      Row(
                        children: [
                          Icon(LucideIcons.trophy, size: 16.sp, color: const Color(0xFFFFC94D)),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              _prize(c),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFFFE3A3),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          _EnterPill(text: ctaText, primary: canPlay),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle _pillText({FontWeight weight = FontWeight.w700}) => TextStyle(
        fontSize: 10.5.sp,
        fontWeight: weight,
        letterSpacing: 0.4,
        color: Colors.white,
      );
}

class _Fallback extends StatelessWidget {
  final bool dimmed;
  const _Fallback({required this.dimmed});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dimmed
              ? const [Color(0xFF3A4249), Color(0xFF1F2529)]
              : const [Color(0xFF2B0F45), Color(0xFFB80D60), Color(0xFFFF6323)],
        ),
      ),
      child: Align(
        alignment: const Alignment(1.15, -0.2),
        child: Icon(
          LucideIcons.trophy,
          size: 150.sp,
          color: Colors.white.withValues(alpha: 0.12),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final Widget child;
  final Gradient? gradient;
  final Color? color;
  final Color? border;

  const _Pill({required this.child, this.gradient, this.color, this.border});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null ? color : null,
        borderRadius: BorderRadius.circular(999),
        border: border != null ? Border.all(color: border!) : null,
      ),
      child: child,
    );
  }
}

class _EnterPill extends StatelessWidget {
  final String text;
  final bool primary;
  const _EnterPill({required this.text, required this.primary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: primary ? Colors.white : Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: primary ? null : Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
              color: primary ? const Color(0xFF14181B) : Colors.white,
            ),
          ),
          SizedBox(width: 4.w),
          Icon(
            LucideIcons.arrowRight,
            size: 14.sp,
            color: primary ? const Color(0xFF14181B) : Colors.white,
          ),
        ],
      ),
    );
  }
}
