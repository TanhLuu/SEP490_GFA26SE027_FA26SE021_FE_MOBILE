import 'package:flutter/services.dart';

/// A file chosen outside the app. [bytes] is null when the file was larger than the native limit
/// (its [size] is still known, so the caller can say why).
typedef PickedAttachment = ({String name, int size, Uint8List? bytes});

/// Android sources the file_picker plugin does not offer: the camera, the photo album (the system
/// photo picker) and Google Drive.
abstract final class AttachmentPicker {
  static const _channel = MethodChannel('vn.bizconnect/attachment-picker');

  static Future<PickedAttachment?> album() => _pick('album');

  /// Takes a photo with the camera app. Throws [PlatformException] `camera_denied` when the camera
  /// permission is refused.
  static Future<PickedAttachment?> camera() => _pick('camera');

  /// Throws [PlatformException] with code `unavailable` when Google Drive is not installed.
  static Future<PickedAttachment?> drive(List<String> mimeTypes) =>
      _pick('drive', {'mimeTypes': mimeTypes});

  static Future<PickedAttachment?> _pick(String method, [Map<String, Object?>? arguments]) async {
    final reply = await _channel.invokeMapMethod<String, Object?>(method, arguments);
    if (reply == null) return null;
    return (
      name: reply['name'] as String? ?? 'tep',
      size: (reply['size'] as num?)?.toInt() ?? 0,
      bytes: reply['bytes'] as Uint8List?,
    );
  }
}
