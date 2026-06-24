import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'About us',
          style: TextStyle(color: Colors.white, fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 24.h),
        child: Column(
          children: [
                // About Text Card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(20.w),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Text(
                    _aboutText,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14.sp,
                      height: 1.6,
                    ),
                    textAlign: TextAlign.justify,
                  ),
                ),
                SizedBox(height: 16.h),
                // Platforms + Contact Card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(20.w),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Platforms
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Platforms:',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 12.h),
                            Row(
                              children: [
                                _buildSocialIcon(Icons.close, Colors.white), // Twitter/X placeholder
                                SizedBox(width: 8.w),
                                _buildSocialIcon(Icons.facebook, Color(0xFF1877F2)),
                                SizedBox(width: 8.w),
                                _buildSocialIcon(Icons.business, Color(0xFF0A66C2)), // LinkedIn
                                SizedBox(width: 8.w),
                                _buildSocialIcon(Icons.camera_alt, Color(0xFFE4405F)), // Instagram
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 16.w),
                      // Customer Care
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Customer care:',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 12.h),
                            _buildContactRow('+235 8065445798'),
                            SizedBox(height: 8.h),
                            _buildContactRow('+235 8065445768'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
        ),
      ),
    );
  }

  Widget _buildSocialIcon(IconData icon, Color color) {
    return Container(
      width: 36.w,
      height: 36.w,
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 18.w),
    );
  }

  Widget _buildContactRow(String phone) {
    return Row(
      children: [
        Icon(Icons.phone, color: AppColors.primary, size: 16.w),
        SizedBox(width: 8.w),
        Text(
          phone,
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 13.sp,
          ),
        ),
      ],
    );
  }

  static const String _aboutText = '''
StudioPass is a powerful communication and engagement platform that connects listeners and viewers directly with their favorite radio and TV stations. Rather than just consuming content, StudioPass gives audiences a voice—creating a space where interaction, feedback, and community come alive.

With StudioPass, users can easily discover, follow, and subscribe to their preferred stations, ensuring they stay closely connected to the shows, presenters, and content they love. The app makes it simple to engage in real time—whether it's sending messages, sharing opinions, participating in discussions, or responding to live programs as they happen.

For listeners and viewers, StudioPass transforms the experience from passive to interactive. It offers a direct line to broadcasters, making it easier than ever to be heard, contribute to conversations, and feel like part of the station's community.

Designed for a connected generation, StudioPass bridges the gap between media platforms and their audiences. It's more than just an app—it's a hub for communication, connection, and community, bringing people and their favorite stations closer together than ever before.
''';
}
