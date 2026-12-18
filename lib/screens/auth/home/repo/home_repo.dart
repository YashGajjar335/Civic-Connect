import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/constant.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';

/// Repository for [HomeScreen] data and session sign-out operations.
class HomeRepo {
  /// Shared API helper reserved for upcoming Explore/Reports endpoints.
  final ApiBaseHelper apiHelper;

  /// Creates a [HomeRepo].
  HomeRepo(this.apiHelper);

  /// Loads initial summary data for the active [session].
  Future<LoginSession> loadSessionSummary(LoginSession? session) async {
    return session ??
        const LoginSession(
          email: AppConstants.demoEmail,
          name: AppConstants.demoName,
          isDemo: true,
        );
  }
}
