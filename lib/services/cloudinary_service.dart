import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/app_config.dart';

class CloudinaryService {
  /// Uploads an image file to Cloudinary using unsigned preset.
  /// Returns the secure_url of the uploaded image.
  Future<String> uploadImage(
    File imageFile, {
    void Function(double progress)? onProgress,
  }) async {
    _checkConfig();
    final uri = Uri.parse(AppConfig.cloudinaryUploadUrl);
    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = AppConfig.cloudinaryUploadPreset;
    request.fields['folder'] = AppConfig.cloudinaryFolder;

    final bytes = await imageFile.readAsBytes();
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg',
      ),
    );

    try {
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw Exception('La carga expiró. Verifica tu conexión.'),
      );
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 200) {
        final json = jsonDecode(responseBody) as Map<String, dynamic>;
        final secureUrl = json['secure_url'] as String?;
        if (secureUrl == null || secureUrl.isEmpty) {
          throw Exception('Cloudinary no devolvió una URL válida.');
        }
        return secureUrl;
      } else {
        final json = jsonDecode(responseBody) as Map<String, dynamic>;
        final error = json['error']?['message'] ?? 'Error desconocido';
        throw Exception('Error al subir la imagen: $error');
      }
    } on SocketException {
      throw Exception('Error de red. Verifica tu conexión e inténtalo de nuevo.');
    } on FormatException {
      throw Exception('Respuesta inválida del servidor de imágenes.');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Error inesperado al subir: $e');
    }
  }

  /// Uploads raw bytes (useful for compressed images)
  Future<String> uploadBytes(
    Uint8List bytes, {
    String filename = 'profile.jpg',
  }) async {
    _checkConfig();
    final uri = Uri.parse(AppConfig.cloudinaryUploadUrl);
    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = AppConfig.cloudinaryUploadPreset;
    request.fields['folder'] = AppConfig.cloudinaryFolder;

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );

    try {
      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 200) {
        final json = jsonDecode(responseBody) as Map<String, dynamic>;
        final secureUrl = json['secure_url'] as String?;
        if (secureUrl == null) {
          throw Exception('No se recibió la URL de la imagen.');
        }
        return secureUrl;
      } else {
        throw Exception('Error al subir la imagen (${streamedResponse.statusCode})');
      }
    } on SocketException {
      throw Exception('Error de red al subir la imagen.');
    }
  }

  void _checkConfig() {
    if (AppConfig.cloudinaryCloudName == 'YOUR_CLOUD_NAME' ||
        AppConfig.cloudinaryCloudName.isEmpty) {
      throw Exception(
          'Cloudinary no está configurado. Configura tu nombre de nube en AppConfig.cloudinaryCloudName.');
    }
  }
}
