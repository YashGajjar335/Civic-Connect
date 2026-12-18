import 'package:flutter/material.dart';
import 'package:civic_connect/services/auth_session.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/auth/home/bloc/home_cubit.dart';
import 'package:civic_connect/screens/auth/home/home.dart';
import 'package:civic_connect/screens/auth/home/repo/home_repo.dart';
import 'package:civic_connect/screens/auth/report/report.dart';
import 'package:civic_connect/screens/auth/report/repo/report_repo.dart';
import 'package:civic_connect/screens/non_auth/login/bloc/login_cubit.dart';
import 'package:civic_connect/screens/non_auth/login/login.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/screens/non_auth/register/bloc/register_cubit.dart';
import 'package:civic_connect/screens/non_auth/register/register.dart';
import 'package:civic_connect/screens/non_auth/register/repo/register_repo.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';

/// Centralized route names and route generator for Civic Connect.
abstract final class AppRoutes {
  /// Non-authenticated login route.
  static const String login = '/login';

  /// Non-authenticated registration route.
  static const String register = '/register';

  /// Authenticated dashboard route.
  static const String home = '/home';

  /// Report issue screen launched from the dashboard's central FAB.
  static const String report = '/report';

  /// Builds routes injecting screen-specific repositories and Cubits.
  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    ApiBaseHelper? apiHelper,
  }) {
    final helper = apiHelper ?? AuthSession.client();

    final protected = settings.name == report || settings.name == home;
    if (protected && !LocalSessionStore.instance.hasActiveSession) {
      return onGenerateRoute(
        const RouteSettings(name: login),
        apiHelper: apiHelper,
      );
    }
    switch (settings.name) {
      case home:
        final session = settings.arguments;
        if (session is! LoginSession || session.token.isEmpty) {
          return onGenerateRoute(
            const RouteSettings(name: login),
            apiHelper: apiHelper,
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => HomeCubit(HomeRepo(helper))..initialize(session),
            child: const HomeScreen(),
          ),
        );
      case report:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              ReportScreen(repo: ReportRepo(apiHelper ?? ApiBaseHelper())),
        );
      case register:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => RegisterCubit(RegisterRepo(helper)),
            child: RegisterScreen(apiHelper: helper),
          ),
        );
      case login:
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => LoginCubit(LoginRepo(helper)),
            child: LoginScreen(apiHelper: helper),
          ),
        );
    }
  }
}
