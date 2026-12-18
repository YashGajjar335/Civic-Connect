import 'package:clarity_flutter/clarity_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/firebase_options.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AppTelemetry.initializeCrashlytics();

  final clarityConfig = ClarityConfig(
    projectId: AppConstants.clarityProjectId,
    logLevel: LogLevel.None,
  );

  runApp(ClarityWidget(app: const MyApp(), clarityConfig: clarityConfig));
}

/// Root application widget for Civic Connect.
class MyApp extends StatelessWidget {
  /// Creates [MyApp].
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: AppConstants.designSize,
      minTextAdapt: true,
      fontSizeResolver: FontSizeResolvers.radius,
      builder: (_, _) => MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        navigatorObservers: AppTelemetry.navigatorObservers,
        initialRoute: AppRoutes.login,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
