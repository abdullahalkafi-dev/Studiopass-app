import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';

class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.textPrimary),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Subscription Bundles',
          style: TextStyle(color: colors.textPrimary, fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Column(
          children: [
            // Banner
            _buildBanner(context),
            SizedBox(height: 24.h),
            // Select Package Title
            Text(
              'Select Package',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 24.h),
            // Package Grid
            _buildPackageGrid(context),
          ],
        ),
      ),
    );
  }

  Widget _buildBanner(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 20.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withOpacity(0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        children: [
          Text(
            'STUDIO PASS',
            style: TextStyle(
              color: colors.textOnPrimary,
              fontSize: 24.sp,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Subscription Plans',
            style: TextStyle(
              color: colors.textOnPrimary.withOpacity(0.9),
              fontSize: 16.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageGrid(BuildContext context) {
    final packages = [
      _Package(price: '500UGX', messages: '3 Messages', calls: null),
      _Package(price: '1000UGX', messages: '5 Messages', calls: '3 mins Calls'),
      _Package(price: '2000UGX', messages: '8 Messages', calls: '5 mins Calls'),
      _Package(price: '5000UGX', messages: '12 Messages', calls: '10 mins Calls'),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12.w,
        mainAxisSpacing: 12.h,
        childAspectRatio: 0.85,
      ),
      itemCount: packages.length,
      itemBuilder: (context, index) {
        return _buildPackageCard(context, packages[index]);
      },
    );
  }

  Widget _buildPackageCard(BuildContext context, _Package package) {
    final colors = AppColorScheme.of(context);

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Price
          Text(
            package.price,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 16.h),
          // Benefits
          Text(
            'Benefits',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 14.sp,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            package.messages,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 14.sp,
            ),
          ),
          if (package.calls != null) ...[
            SizedBox(height: 4.h),
            Text(
              package.calls!,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 14.sp,
              ),
            ),
          ],
          const Spacer(),
          // Pay Now Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: EdgeInsets.symmetric(vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.r),
                ),
              ),
              child: Text(
                'PAY NOW',
                style: TextStyle(
                  color: colors.textOnPrimary,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Package {
  final String price;
  final String messages;
  final String? calls;

  const _Package({required this.price, required this.messages, this.calls});
}
