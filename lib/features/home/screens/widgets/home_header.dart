import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/shared_prefs.dart';
import '../../../profile/controllers/profile_controller.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final userData = SharedPrefs.getUserData();
    final fullName = userData?['fullName'] ?? 'there';
    final greetingName = fullName.split(' ').first;
    final avatar = userData?['avatar'];
    final avatarUrl = ProfileController.resolveAvatarUrl(avatar);

    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: CircleAvatar(
            radius: 26.r,
            backgroundColor: Colors.grey[300],
            backgroundImage: avatarUrl.isNotEmpty
                ? NetworkImage(avatarUrl)
                : NetworkImage('https://i.pravatar.cc/150?u=$greetingName'),
          ),
        ),
        SizedBox(width: 12.w),
        Text(
          'Hi, $greetingName',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Container(
          height: 40.h,
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 24.sp,
              ),
              SizedBox(width: 10.w),
              Text(
                'My Wallet',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
