import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

// Unsigned upload preset, so no API secret in the app.
class CloudinaryService {
  CloudinaryService();

  static const String cloudName = 'bihbhumw';

  static const String uploadPreset = 'dalil_unsigned';

  static Uri get _uploadUri =>
      Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');

  Future<String> uploadImage(File image, {String? folder}) async {
    final request = http.MultipartRequest('POST', _uploadUri)
      ..fields['upload_preset'] = uploadPreset
      ..fields['folder'] = folder ?? 'dalil'
      ..files.add(await http.MultipartFile.fromPath('file', image.path));

    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode == 200) {
      final json = jsonDecode(body) as Map<String, dynamic>;
      return json['secure_url'] as String;
    }
    String message = 'HTTP ${streamed.statusCode}';
    try {
      message =
          (jsonDecode(body) as Map<String, dynamic>)['error']['message']
              as String;
    } catch (_) {
      // Keep the generic message.
    }
    throw CloudinaryUploadException(message);
  }

  Future<List<String>> uploadImages(List<File> images, {String? folder}) async {
    final urls = <String>[];
    for (final image in images) {
      urls.add(await uploadImage(image, folder: folder));
    }
    return urls;
  }
}

class CloudinaryUploadException implements Exception {
  CloudinaryUploadException(this.message);

  final String message;

  @override
  String toString() => 'Cloudinary upload failed: $message';
}
