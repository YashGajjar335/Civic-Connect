import 'package:clarity_flutter/clarity_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/firebase_options.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/services/app_telemetry.dart';
import 'package:civic_connect/services/auth_session.dart';
import 'package:civic_connect/services/auth_session_cubit.dart';
import 'package:civic_connect/utils/app_routes.dart';
import 'package:civic_connect/utils/constant.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AppTelemetry.initializeCrashlytics();
  final savedSession = await AuthSession.restore();

  final clarityConfig = ClarityConfig(
    projectId: AppConstants.clarityProjectId,
    logLevel: LogLevel.None,
  );

  runApp(
    ClarityWidget(
      app: MyApp(initialSession: savedSession),
      clarityConfig: clarityConfig,
    ),
  );
}

/// Root application widget for Civic Connect.
class MyApp extends StatelessWidget {
  /// Restored session from local storage, if the user previously logged in.
  final LoginSession? initialSession;

  /// Creates [MyApp].
  const MyApp({super.key, this.initialSession});

  @override
  Widget build(BuildContext context) {
    final session = initialSession;
    return ScreenUtilInit(
      designSize: AppConstants.designSize,
      minTextAdapt: true,
      fontSizeResolver: FontSizeResolvers.radius,
      builder: (_, _) => BlocProvider(
        create: (_) => AuthSessionCubit(initialSession: session),
        child: MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          navigatorObservers: AppTelemetry.navigatorObservers,
          initialRoute: session == null ? AppRoutes.login : AppRoutes.home,
          onGenerateInitialRoutes: session == null
              ? null
              : (_) => [
                  AppRoutes.onGenerateRoute(
                    RouteSettings(name: AppRoutes.home, arguments: session),
                  ),
                ],
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      ),
    );
  }
}
