import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:civic_connect/screens/auth/home/bloc/home_cubit.dart';
import 'package:civic_connect/screens/auth/home/home.dart';
import 'package:civic_connect/screens/auth/home/repo/home_repo.dart';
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

  /// Authenticated home route.
  static const String home = '/home';

  /// Builds routes injecting screen-specific repositories and Cubits.
  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    ApiBaseHelper? apiHelper,
  }) {
    final helper = apiHelper ?? ApiBaseHelper();

    switch (settings.name) {
      case home:
        final session = settings.arguments as LoginSession?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => HomeCubit(HomeRepo(helper))..initialize(session),
            child: const HomeScreen(),
          ),
        );
      case register:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => RegisterCubit(RegisterRepo(helper)),
            child: const RegisterScreen(),
          ),
        );
      case login:
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => LoginCubit(LoginRepo(helper)),
            child: const LoginScreen(),
          ),
        );
    }
  }
}
