import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_env.dart';

/// Servicio para subir imágenes desde cámara o galería directamente al bucket
/// público de Supabase Storage y obtener su URL pública persistible en PostgreSQL.
class SupabaseStorageService {
  Future<String> uploadProductImage(XFile imageFile) async {
    if (!AppEnv.isSupabaseConfigured) {
      throw Exception(
        'Supabase Storage no está configurado. Completa SUPABASE_URL y SUPABASE_ANON_KEY en el archivo .env.',
      );
    }

    final bytes = await imageFile.readAsBytes();
    final extension = _extractExtension(imageFile.name);
    final contentType = _resolveContentType(extension);
    final sanitizedName = _sanitizeFileName(imageFile.name);
    final objectPath =
        'products/${DateTime.now().millisecondsSinceEpoch}_$sanitizedName';

    final storage = Supabase.instance.client.storage.from(
      AppEnv.supabaseBucket,
    );

    await storage.uploadBinary(
      objectPath,
      bytes,
      fileOptions: FileOptions(contentType: contentType, upsert: false),
    );

    return storage.getPublicUrl(objectPath);
  }

  String _extractExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == fileName.length - 1) {
      return 'jpg';
    }
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  String _resolveContentType(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }

  String _sanitizeFileName(String fileName) {
    final cleaned = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return cleaned.isEmpty ? 'product.jpg' : cleaned;
  }
}
