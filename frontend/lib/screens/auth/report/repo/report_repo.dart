import 'package:image_picker/image_picker.dart' show XFile;

import 'package:civic_connect/screens/auth/report/models/report_models.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';

/// Repository handling civic issue creation for `ReportScreen`.
class ReportRepo {
  final ApiBaseHelper _apiHelper;
  final bool? _useMockOverride;

  /// Creates a [ReportRepo] backed by [_apiHelper].
  ReportRepo(this._apiHelper, {bool? useMockData})
    : _useMockOverride = useMockData;

  bool get _useMockData =>
      _useMockOverride ??
      (_apiHelper.client == null &&
          _apiHelper.baseUrl == ApiConst.placeholderBaseUrl);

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
      final suffix = 1080 + (DateTime.now().millisecond % 900);
      return SubmittedIssueReport(
        code: 'CC-$suffix',
        category: category,
        title: normalizedTitle,
        description: normalizedDescription,
        location: location,
        photo: photo,
      );
    }

    final imageUrl = await _uploadPhoto(photo);
    final response = await _apiHelper.post(
      ApiConst.issues,
      body: {
        'category': category.name,
        'title': normalizedTitle,
        'description': normalizedDescription,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'locationLabel': location.label,
        'imageUrl': ?imageUrl,
      },
    );

    final data = ApiConst.authData(response.data);
    final code = data['code']?.toString() ?? 'CC-NEW';

    return SubmittedIssueReport(
      code: code,
      category: category,
      title: normalizedTitle,
      description: normalizedDescription,
      location: location,
      photo: photo,
    );
  }

  /// Uploads [photo] and returns the hosted image URL, or `null` when the
  /// captured file can no longer be read from the device.
  Future<String?> _uploadPhoto(CapturedIssuePhoto photo) async {
    final List<int> bytes;
    try {
      bytes = await XFile(photo.path).readAsBytes();
    } catch (_) {
      return null;
    }
    final response = await _apiHelper.uploadFile(
      ApiConst.uploads,
      fieldName: 'photo',
      bytes: bytes,
      filename: photo.name,
    );
    final url = ApiConst.authData(response.data)['imageUrl'];
    return url is String && url.isNotEmpty ? url : null;
  }
}
