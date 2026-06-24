import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/shared_prefs.dart';
import '../../../profile/controllers/profile_controller.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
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
            border: Border.all(color: colors.textOnPrimary, width: 1.5),
          ),
          child: CircleAvatar(
            radius: 26.r,
            backgroundColor: colors.skeleton,
            backgroundImage: avatarUrl.isNotEmpty
                ? NetworkImage(avatarUrl)
                : NetworkImage('https://i.pravatar.cc/150?u=$greetingName'),
          ),
        ),
        SizedBox(width: 12.w),
        Text(
          'Hi, $greetingName',
          style: TextStyle(
            color: colors.textOnPrimary,
            fontSize: 20.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Container(
          height: 40.h,
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          decoration: BoxDecoration(
            color: colors.textOnPrimary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: colors.textOnPrimary,
                size: 24.sp,
              ),
              SizedBox(width: 10.w),
              Text(
                'My Wallet',
                style: TextStyle(
                  color: colors.textOnPrimary,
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
