//lib/services/supabase_service.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:firebase_auth/firebase_auth.dart';

class SupabaseService {
  static const String supabaseUrl = 'https://hjnjcdsundxgbrbudrxk.supabase.co';
  static const String supabaseAnonKey =
      'sb_secret_jYE8EAqatqu7A37eR6wUAw_nhmkZaGQ';

  // Nombres de los buckets
  static const String profileImagesBucket = 'profile-images';
  static const String certificationsBucket = 'certifications';
  static const String chatImagesBucket = 'chat-images';

  static SupabaseClient get _client => Supabase.instance.client;

  /// Inicializar Supabase (llamar en main.dart)
  static Future<void> initialize() async {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
      );
      print('✅ Supabase inicializado correctamente');
    } catch (e) {
      print('❌ Error al inicializar Supabase: $e');
      rethrow;
    }
  }

  /// Verificar autenticación de Firebase
  String _getAuthenticatedUserId() {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      throw Exception('Usuario no autenticado en Firebase');
    }
    return firebaseUser.uid;
  }

  /// Subir imagen de perfil
  Future<String?> uploadProfileImage(File imageFile, String userId) async {
    try {
      // 1. Verificar autenticación
      final authenticatedUid = _getAuthenticatedUserId();
      if (authenticatedUid != userId) {
        throw Exception('No puedes subir archivos para otro usuario');
      }

      final String fileExt = path.extension(imageFile.path).toLowerCase();
      final String fileName =
          '$userId-${DateTime.now().millisecondsSinceEpoch}$fileExt';
      final String filePath = 'profiles/$fileName';

      // 2. Leer archivo como bytes
      final bytes = await imageFile.readAsBytes();

      // 3. Subir archivo (el bucket debe ser público o permitir uploads anónimos)
      await _client.storage.from(profileImagesBucket).uploadBinary(
            filePath,
            bytes,
            fileOptions: FileOptions(
              contentType: _getContentType(fileExt),
              upsert: false,
            ),
          );

      // 4. Generar URL firmada válida por 1 año (31536000 segundos)
      final String signedUrl = await _client.storage
          .from(profileImagesBucket)
          .createSignedUrl(filePath, 31536000);

      print('✅ Imagen de perfil subida: $signedUrl');
      return signedUrl;
    } catch (e) {
      print('❌ Error uploading profile image: $e');
      return null;
    }
  }

  /// Subir certificado
  Future<String?> uploadCertification(File file, String userId) async {
    try {
      final authenticatedUid = _getAuthenticatedUserId();
      if (authenticatedUid != userId) {
        throw Exception('No puedes subir archivos para otro usuario');
      }

      final String fileExt = path.extension(file.path).toLowerCase();
      final String fileName =
          '$userId-cert-${DateTime.now().millisecondsSinceEpoch}$fileExt';
      final String filePath = 'nurse-certs/$fileName';

      final bytes = await file.readAsBytes();

      await _client.storage.from(certificationsBucket).uploadBinary(
            filePath,
            bytes,
            fileOptions: FileOptions(
              contentType: _getContentType(fileExt),
              upsert: false,
            ),
          );

      final String signedUrl = await _client.storage
          .from(certificationsBucket)
          .createSignedUrl(filePath, 31536000);

      print('✅ Certificado subido: $signedUrl');
      return signedUrl;
    } catch (e) {
      print('❌ Error uploading certification: $e');
      return null;
    }
  }

  /// Subir imagen de chat
  Future<String?> uploadChatImage(File imageFile, String chatId) async {
    try {
      // Verificar que el usuario esté autenticado
      _getAuthenticatedUserId();

      final String fileExt = path.extension(imageFile.path).toLowerCase();
      final String fileName =
          '$chatId-${DateTime.now().millisecondsSinceEpoch}$fileExt';
      final String filePath = 'chats/$fileName';

      final bytes = await imageFile.readAsBytes();

      await _client.storage.from(chatImagesBucket).uploadBinary(
            filePath,
            bytes,
            fileOptions: FileOptions(
              contentType: _getContentType(fileExt),
              upsert: false,
            ),
          );

      final String signedUrl = await _client.storage
          .from(chatImagesBucket)
          .createSignedUrl(filePath, 31536000);

      print('✅ Imagen de chat subida: $signedUrl');
      return signedUrl;
    } catch (e) {
      print('❌ Error uploading chat image: $e');
      return null;
    }
  }

  /// Eliminar imagen de perfil
  Future<bool> deleteProfileImage(String imageUrl) async {
    try {
      _getAuthenticatedUserId();

      final String filePath = _extractPathFromUrl(imageUrl);

      final List<FileObject> result =
          await _client.storage.from(profileImagesBucket).remove([filePath]);

      print('✅ Imagen de perfil eliminada: ${result.length} archivos');
      return result.isNotEmpty;
    } catch (e) {
      print('❌ Error deleting profile image: $e');
      return false;
    }
  }

  /// Eliminar certificado
  Future<bool> deleteCertification(String certUrl) async {
    try {
      _getAuthenticatedUserId();

      final String filePath = _extractPathFromUrl(certUrl);

      final List<FileObject> result =
          await _client.storage.from(certificationsBucket).remove([filePath]);

      print('✅ Certificado eliminado: ${result.length} archivos');
      return result.isNotEmpty;
    } catch (e) {
      print('❌ Error deleting certification: $e');
      return false;
    }
  }

  /// Seleccionar imagen desde galería
  Future<File?> pickImageFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      print('❌ Error picking image: $e');
      return null;
    }
  }

  /// Tomar foto con cámara
  Future<File?> takePhoto() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (photo != null) {
        return File(photo.path);
      }
      return null;
    } catch (e) {
      print('❌ Error taking photo: $e');
      return null;
    }
  }

  /// Extraer path del URL (funciona con URLs firmadas y públicas)
  String _extractPathFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;

      // Para URLs firmadas: .../object/sign/[BUCKET]/[PATH]?token=...
      final signIndex = segments.indexOf('sign');
      if (signIndex != -1 && signIndex + 2 < segments.length) {
        final pathSegments = segments.sublist(signIndex + 2);
        return pathSegments.join('/');
      }

      // Para URLs públicas: .../object/public/[BUCKET]/[PATH]
      final publicIndex = segments.indexOf('public');
      if (publicIndex != -1 && publicIndex + 2 < segments.length) {
        final pathSegments = segments.sublist(publicIndex + 2);
        return pathSegments.join('/');
      }

      throw Exception('No se pudo extraer el path del URL: $url');
    } catch (e) {
      print('❌ Error extrayendo path: $e');
      rethrow;
    }
  }

  /// Obtener content type según extensión
  String _getContentType(String extension) {
    switch (extension.toLowerCase()) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.gif':
        return 'image/gif';
      case '.webp':
        return 'image/webp';
      case '.pdf':
        return 'application/pdf';
      default:
        return 'application/octet-stream';
    }
  }

  /// Verificar si los buckets existen
  Future<bool> checkBucketsExist() async {
    try {
      final buckets = await _client.storage.listBuckets();
      final bucketNames = buckets.map((b) => b.name).toList();

      final hasProfileImages = bucketNames.contains(profileImagesBucket);
      final hasCertifications = bucketNames.contains(certificationsBucket);
      final hasChatImages = bucketNames.contains(chatImagesBucket);

      print('📦 Buckets encontrados:');
      print('  - $profileImagesBucket: ${hasProfileImages ? "✅" : "❌"}');
      print('  - $certificationsBucket: ${hasCertifications ? "✅" : "❌"}');
      print('  - $chatImagesBucket: ${hasChatImages ? "✅" : "❌"}');

      return hasProfileImages && hasCertifications && hasChatImages;
    } catch (e) {
      print('❌ Error checking buckets: $e');
      return false;
    }
  }

  /// Obtener información del bucket
  Future<void> getBucketInfo(String bucketName) async {
    try {
      final bucket = await _client.storage.getBucket(bucketName);
      print('📦 Info del bucket "$bucketName":');
      print('  - ID: ${bucket.id}');
      print('  - Nombre: ${bucket.name}');
      print('  - Público: ${bucket.public}');
      print('  - Tamaño máximo: ${bucket.fileSizeLimit ?? "Sin límite"}');
    } catch (e) {
      print('❌ Error obteniendo info del bucket: $e');
    }
  }

  /// Listar archivos en un bucket (para debugging)
  Future<List<FileObject>> listFiles(String bucketName,
      {String? folder}) async {
    try {
      final path = folder ?? '';
      final files = await _client.storage.from(bucketName).list(path: path);

      print('📁 Archivos en $bucketName${folder != null ? "/$folder" : ""}:');
      for (var file in files) {
        print('  - ${file.name} (${file.metadata?['size'] ?? 0} bytes)');
      }

      return files;
    } catch (e) {
      print('❌ Error listando archivos: $e');
      return [];
    }
  }
}

/// Helper para mostrar diálogo de selección de imagen
class ImagePickerHelper {
  static Future<File?> showImageSourceDialog(BuildContext context) async {
    return showModalBottomSheet<File?>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Selecciona una opción',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ],
                  ),
                ),

                // Galería
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C5F8D).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.photo_library,
                      color: Color(0xFF2C5F8D),
                    ),
                  ),
                  title: const Text(
                    'Galería',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: const Text(
                    'Selecciona de tu galería',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  onTap: () async {
                    final file = await SupabaseService().pickImageFromGallery();
                    if (context.mounted) Navigator.pop(context, file);
                  },
                ),

                const SizedBox(height: 8),

                // Cámara
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00B4A8).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Color(0xFF00B4A8),
                    ),
                  ),
                  title: const Text(
                    'Cámara',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: const Text(
                    'Toma una foto nueva',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  onTap: () async {
                    final file = await SupabaseService().takePhoto();
                    if (context.mounted) Navigator.pop(context, file);
                  },
                ),

                const SizedBox(height: 8),

                // Cancelar
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE63946).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Color(0xFFE63946),
                    ),
                  ),
                  title: const Text(
                    'Cancelar',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: () => Navigator.pop(context),
                ),

                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Mostrar diálogo de confirmación para eliminar
  static Future<bool> showDeleteConfirmation(
    BuildContext context, {
    String title = 'Eliminar imagen',
    String message = '¿Estás seguro de que quieres eliminar esta imagen?',
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontSize: 15,
            color: Color(0xFF6B7280),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancelar',
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE63946),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Eliminar',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    return result ?? false;
  }
}
