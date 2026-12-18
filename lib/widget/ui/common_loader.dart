import 'package:flutter/material.dart';

import 'package:civic_connect/res/res_colors.dart';

/// Reusable centered loading indicator for screen and overlay states.
class CommonLoader extends StatelessWidget {
  /// Optional size of the circular indicator.
  final double size;

  /// Optional message displayed below the spinner.
  final String? message;

  /// Creates a [CommonLoader].
  const CommonLoader({super.key, this.size = 28, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: const CircularProgressIndicator(
              strokeWidth: 2.6,
              color: ResColors.primary,
            ),
          ),
          if (message != null && message!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              message!,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
