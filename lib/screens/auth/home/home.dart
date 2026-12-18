import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/home/bloc/home_cubit.dart';
import 'package:civic_connect/screens/auth/home/bloc/home_state.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/widget/ui/civic_brand_logo.dart';
import 'package:civic_connect/widget/ui/common_loader.dart';
import 'package:civic_connect/widget/view/common_button.dart';

/// Authenticated landing screen reached after login or sign up.
class HomeScreen extends StatefulWidget {
  /// Creates a [HomeScreen].
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(
      AppTelemetry.logScreenView(
        screenName: 'home_screen',
        screenClass: 'HomeScreen',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ResColors.canvasBg,
      appBar: AppBar(
        backgroundColor: ResColors.white,
        surfaceTintColor: Colors.transparent,
        title: const CivicBrandLogo(emblemSize: 28, fontSize: 19),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: ResColors.line),
        ),
      ),
      body: BlocConsumer<HomeCubit, HomeState>(
        listener: (context, state) {
          if (state is HomeSignedOut) {
            unawaited(AppTelemetry.setUserId(null));
            Navigator.of(context).pushReplacementNamed(AppRoutes.login);
          }
        },
        builder: (context, state) => switch (state) {
          HomeLoading() || HomeSignedOut() => const CommonLoader(),
          HomeLoaded(:final session) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppConstants.railMaxWidth,
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.all(ResFonts.spaceLg.r),
                child: Container(
                  padding: EdgeInsets.all(ResFonts.spaceLg.r),
                  decoration: BoxDecoration(
                    color: ResColors.white,
                    borderRadius: BorderRadius.circular(ResFonts.radiusCard.r),
                    border: Border.all(color: ResColors.line),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Welcome, ${session.name}',
                        style: ResTextStyles.h1.copyWith(fontSize: 24.sp),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        session.email,
                        style: ResTextStyles.subtitle.copyWith(fontSize: 14.sp),
                      ),
                      SizedBox(height: 16.h),
                      _buildStatusBadge(),
                      SizedBox(height: 20.h),
                      CommonButton(
                        label: 'Sign out',
                        variant: CommonButtonVariant.soft,
                        onPressed: () {
                          unawaited(AppTelemetry.logEvent('sign_out'));
                          context.read<HomeCubit>().signOut();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        },
      ),
    );
  }

  Widget _buildStatusBadge() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: ResColors.statusResolvedBg,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7.w,
            height: 7.h,
            decoration: const BoxDecoration(
              color: ResColors.statusResolvedAccent,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              'Resident portal active · Ready to report and track issues',
              style: ResTextStyles.caption.copyWith(
                fontSize: 13.sp,
                color: ResColors.statusResolvedText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
