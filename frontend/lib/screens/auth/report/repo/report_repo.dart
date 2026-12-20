import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/report/models/report_models.dart';
import 'package:civic_connect/utils/api/api_base_helper.dart';
import 'package:civic_connect/utils/api/api_const.dart';
import 'package:image_picker/image_picker.dart';

/// Repository handling civic issue creation for `ReportScreen`.
class ReportRepo {
  final ApiBaseHelper _apiHelper;

  /// Creates a [ReportRepo] backed by [_apiHelper].
  ReportRepo(this._apiHelper);

  Future<List<ExploreIssue>> nearby(ReportLocationSelection pin) async {
    final rows = await _apiHelper.pages(
      ApiConst.issues,
      'issues',
      query: {
        'duplicateCheck': true,
        'lat': pin.latitude,
        'lng': pin.longitude,
        'radius': 100,
        'sort': 'nearest',
      },
    );
    // Keep older deployments that ignore duplicateCheck compatible.
    return rows
        .where(
          (row) =>
              row['category'] != 'notice' &&
              const {
                'open',
                'in_progress',
                'repair_submitted',
              }.contains(row['status']) &&
              (row['distanceMeters'] as num? ?? double.infinity) <= 100,
        )
        .map(ExploreIssue.fromJson)
        .toList();
  }

  Future<void> supportExisting(String id) async {
    await _apiHelper.post('/issues/$id/support');
  }

  /// Submits a newly reported civic issue with location, category, title,
  /// description, and camera photo metadata.
  Future<SubmittedIssueReport> submitIssue({
    required ReportIssueCategory category,
    required String title,
    required String description,
    required ReportLocationSelection location,
    required CapturedIssuePhoto photo,
    IssueSeverity? severity,
    bool dangerToLife = false,
  }) async {
    final normalizedTitle = title.trim();
    final normalizedDescription = description.trim();

    final imageUrl = await _apiHelper.uploadPhoto(
      await XFile(photo.path).readAsBytes(),
      photo.name,
    );
    final response = await _apiHelper.post(
      ApiConst.issues,
      body: {
        'category': category.name,
        'title': normalizedTitle,
        'description': normalizedDescription,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'locationLabel': location.label,
        'imageUrl': imageUrl,
        if (severity != null) 'severity': severity.key,
        'dangerToLife': dangerToLife,
      },
    );

    final code = ApiConst.authData(response.data)['code'] as String;
    return SubmittedIssueReport(
      code: code,
      category: category,
      title: normalizedTitle,
      description: normalizedDescription,
      location: location,
      photo: photo,
    );
  }
}
