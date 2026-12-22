import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import '../widgets/va_rows.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    // VA1: client About page: inner header, Space Grotesk headings on the page,
    // a glass card for the long text, contacts and a Customer care link row.
    final paragraphs = _aboutText.trim().split('\n\n');
    final bodyStyle = TextStyle(color: colors.textSecondary, fontSize: 15.sp, height: 1.55);
    return VaScaffold(
      appBar: vaInnerAppBar(context, title: 'About StudioPass'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(19.w, 8.h, 19.w, 32.h),
        children: [
          _heading(context, 'From listener to guest'),
          SizedBox(height: 8.h),
          Text(paragraphs.first, style: bodyStyle),
          SizedBox(height: 16.h),
          Container(
            padding: EdgeInsets.fromLTRB(17.w, 17.h, 17.w, 19.h),
            decoration: vaGlass(context, radius: 20.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _heading(context, 'Why StudioPass'),
                for (final p in paragraphs.skip(1)) ...[
                  SizedBox(height: 10.h),
                  Text(p, style: bodyStyle),
                ],
              ],
            ),
          ),
          SizedBox(height: 22.h),
          Text(
            'PLATFORMS',
            style: TextStyle(color: colors.textSecondary, fontSize: 12.sp, fontWeight: FontWeight.w600, letterSpacing: 1.2),
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              _buildSocialIcon(context, Icons.close),
              _buildSocialIcon(context, Icons.facebook),
              _buildSocialIcon(context, Icons.business),
              _buildSocialIcon(context, Icons.camera_alt_outlined),
            ],
          ),
          SizedBox(height: 22.h),
          Text(
            'CUSTOMER CARE',
            style: TextStyle(color: colors.textSecondary, fontSize: 12.sp, fontWeight: FontWeight.w600, letterSpacing: 1.2),
          ),
          SizedBox(height: 4.h),
          _buildContactRow(context, '+235 8065445798'),
          SizedBox(height: 8.h),
          _buildContactRow(context, '+235 8065445768'),
          SizedBox(height: 8.h),
          vaLinkCard(
            context,
            icon: LucideIcons.headphones,
            title: 'Customer care',
            onTap: () => Get.toNamed(AppRoutes.supportChat),
          ),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, String text) {
    final colors = AppColorScheme.of(context);
    return Text(
      text,
      style: TextStyle(
        fontFamily: AppFonts.display,
        color: colors.textPrimary,
        fontSize: 20.sp,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
      ),
    );
  }

  Widget _buildSocialIcon(BuildContext context, IconData icon) {
    final colors = AppColorScheme.of(context);
    return Container(
      width: 42.r,
      height: 42.r,
      decoration: vaGlass(context, circle: true),
      child: Icon(icon, color: colors.accentText, size: 19.r),
    );
  }

  Widget _buildContactRow(BuildContext context, String phone) {
    return VaRowCard(
      leading: const VaRowIcon(LucideIcons.phone),
      title: phone,
    );
  }

  static const String _aboutText = '''
StudioPass is a powerful communication and engagement platform that connects listeners and viewers directly with their favorite radio and TV stations. Rather than just consuming content, StudioPass gives audiences a voice—creating a space where interaction, feedback, and community come alive.

With StudioPass, users can easily discover, follow, and subscribe to their preferred stations, ensuring they stay closely connected to the shows, presenters, and content they love. The app makes it simple to engage in real time—whether it's sending messages, sharing opinions, participating in discussions, or responding to live programs as they happen.

For listeners and viewers, StudioPass transforms the experience from passive to interactive. It offers a direct line to broadcasters, making it easier than ever to be heard, contribute to conversations, and feel like part of the station's community.

Designed for a connected generation, StudioPass bridges the gap between media platforms and their audiences. It's more than just an app—it's a hub for communication, connection, and community, bringing people and their favorite stations closer together than ever before.
''';
}
