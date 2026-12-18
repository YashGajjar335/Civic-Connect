import 'package:image_picker/image_picker.dart';

import 'package:civic_connect/screens/auth/report/models/report_models.dart';

/// Abstraction over device camera photo capture for `ReportScreen` testing.
abstract interface class ReportCameraService {
  /// Captures a single photo from the device camera and returns
  /// [CapturedIssuePhoto], or `null` if the user cancels the camera UI.
  Future<CapturedIssuePhoto?> capturePhoto();
}

/// Production [ReportCameraService] powered by `package:image_picker`.
class ImagePickerReportCameraService implements ReportCameraService {
  final ImagePicker _picker;

  /// Creates an [ImagePickerReportCameraService].
  ImagePickerReportCameraService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  @override
  Future<CapturedIssuePhoto?> capturePhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (file == null) return null;
    final name = file.name.isNotEmpty
        ? file.name
        : file.path.split('/').last;
    return CapturedIssuePhoto(path: file.path, name: name);
  }
}
