import 'package:civic_connect/screens/auth/report/models/report_models.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

/// Repository handling civic issue creation for `ReportScreen`.
class ReportRepo {
  final ApiBaseHelper _apiHelper;
  final bool? _useMockOverride;

  /// Creates a [ReportRepo] backed by [_apiHelper].
  ReportRepo(this._apiHelper, {bool? useMockData})
    : _useMockOverride = useMockData;

  bool get _useMockData =>
      _useMockOverride ??
      (_apiHelper.client == null && _apiHelper.baseUrl == ApiConst.baseUrl);

  /// Submits a newly reported civic issue with location, category, title,
  /// description, and camera photo metadata.
  Future<SubmittedIssueReport> submitIssue({
    required ReportIssueCategory category,
    required String title,
    required String description,
    required ReportLocationSelection location,
    required CapturedIssuePhoto photo,
  }) async {
    final normalizedTitle = title.trim();
    final normalizedDescription = description.trim();

    if (_useMockData) {
      return _localSubmitResult(
        category: category,
        title: normalizedTitle,
        description: normalizedDescription,
        location: location,
        photo: photo,
      );
    }

    try {
      final response = await _apiHelper.post(
        ApiConst.issues,
        body: {
          'category': category.name,
          'title': normalizedTitle,
          'description': normalizedDescription,
          'latitude': location.latitude,
          'longitude': location.longitude,
          'locationLabel': location.label,
          'photoPath': photo.path,
          'photoName': photo.name,
        },
      );

      final data = response.data;
      final code = data is Map<String, dynamic>
          ? (data['code']?.toString() ?? 'CC-NEW')
          : 'CC-NEW';

      return SubmittedIssueReport(
        code: code,
        category: category,
        title: normalizedTitle,
        description: normalizedDescription,
        location: location,
        photo: photo,
      );
    } on NotFoundException {
      return _localSubmitResult(
        category: category,
        title: normalizedTitle,
        description: normalizedDescription,
        location: location,
        photo: photo,
      );
    }
  }

  SubmittedIssueReport _localSubmitResult({
    required ReportIssueCategory category,
    required String title,
    required String description,
    required ReportLocationSelection location,
    required CapturedIssuePhoto photo,
  }) {
    final suffix = 1080 + (DateTime.now().millisecond % 900);
    return SubmittedIssueReport(
      code: 'CC-$suffix',
      category: category,
      title: title,
      description: description,
      location: location,
      photo: photo,
    );
  }
}
