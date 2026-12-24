import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/models/message_model.dart';
import 'package:studiopass/core/theme/chat_style.dart';

/// The status a message replies to, above its text: accent line, excerpt, small picture.
class StatusQuoteStrip extends StatelessWidget {
  final StatusQuote quote;
  final bool mine;
  final VoidCallback? onTap;

  const StatusQuoteStrip({super.key, required this.quote, required this.mine, this.onTap});

  String get _excerpt {
    if (quote.text.trim().isNotEmpty) return quote.text.trim();
    return switch (quote.mediaType) { 'video' => 'Video', 'image' => 'Photo', 'sticker' => 'Sticker', _ => 'Status update' };
  }

  @override
  Widget build(BuildContext context) {
    final style = ChatStyle.of(context);
    final accent = mine ? const Color(0xFF94E4FF) : style.link;
    return Semantics(
      button: onTap != null,
      label: 'Reply to status: $_excerpt',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          margin: EdgeInsets.fromLTRB(5.r, 5.r, 5.r, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: mine ? Colors.black.withValues(alpha: 0.2) : style.receivedText.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(11.r),
          ),
          child: Row(
            children: [
              Container(width: 4.w, height: 48.r, color: accent),
              SizedBox(width: 9.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.circleDashed, size: 12.r, color: accent),
                        SizedBox(width: 4.w),
                        Text('Status', style: TextStyle(color: accent, fontSize: 12.sp, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    SizedBox(height: 1.h),
                    Text(
                      _excerpt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: mine ? style.sentMeta : style.receivedMeta, fontSize: 13.sp),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 9.w),
              if (quote.thumbnail != null) _picture(context) else SizedBox(height: 48.r),
            ],
          ),
        ),
      ),
    );
  }

  Widget _picture(BuildContext context) {
    final size = 48.r;
    final path = quote.thumbnail!;
    if (quote.mediaType == 'sticker' && path.startsWith('/stickers/')) {
      return SvgPicture.asset('assets/stickers/${path.split('/').last}', width: size, height: size);
    }
    return CachedNetworkImage(
      imageUrl: ApiEndpoints.minioImageUrl(path),
      width: size,
      height: size,
      fit: BoxFit.cover,
      memCacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      // The picture is removed when the station deletes the status
      errorWidget: (context, url, error) => SizedBox(
        width: size,
        height: size,
        child: Icon(LucideIcons.image, size: 18.r, color: mine ? Colors.white54 : ChatStyle.of(context).receivedMeta),
      ),
    );
  }
}
