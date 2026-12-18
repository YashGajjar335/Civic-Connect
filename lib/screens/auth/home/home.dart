import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/widget/ui/civic_brand_logo.dart';
import 'package:civic_connect/widget/ui/common_loader.dart';
import 'package:civic_connect/widget/view/common_button.dart';
import 'package:civic_connect/screens/auth/home/bloc/home_cubit.dart';
import 'package:civic_connect/screens/auth/home/bloc/home_state.dart';

/// Authenticated landing screen reached after login or "Explore demo".
class HomeScreen extends StatelessWidget {
  /// Creates a [HomeScreen].
  const HomeScreen({super.key});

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
              child: Padding(
                padding: const EdgeInsets.all(ResFonts.spaceLg),
                child: Container(
                  padding: const EdgeInsets.all(ResFonts.spaceLg),
                  decoration: BoxDecoration(
                    color: ResColors.white,
                    borderRadius: BorderRadius.circular(ResFonts.radiusCard),
                    border: Border.all(color: ResColors.line),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        session.isDemo
                            ? 'Demo Mode · ${AppConstants.defaultCity}'
                            : 'Welcome, ${session.name}',
                        style: ResTextStyles.h1,
                      ),
                      const SizedBox(height: 6),
                      Text(session.email, style: ResTextStyles.subtitle),
                      const SizedBox(height: 16),
                      _buildStatusBadge(),
                      const SizedBox(height: 20),
                      CommonButton(
                        label: 'Sign out',
                        variant: CommonButtonVariant.soft,
                        onPressed: () => context.read<HomeCubit>().signOut(),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: ResColors.statusResolvedBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: ResColors.statusResolvedAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Authenticated shell ready for Explore & Reports',
              style: ResTextStyles.caption.copyWith(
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
