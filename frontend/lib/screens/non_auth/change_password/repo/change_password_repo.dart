import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';

class ChangePasswordRepo {
  final ApiBaseHelper _apiHelper;
  ChangePasswordRepo(this._apiHelper);

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _apiHelper.post(
      ApiConst.changePassword,
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }
}
