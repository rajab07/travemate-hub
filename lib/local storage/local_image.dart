import 'dart:io';
import 'package:path_provider/path_provider.dart';

class LocalImageStorage {
  static const String _PROFILE_IMAGES_FOLDER = 'profile_images';
  static const String _IMAGE_EXTENSION = '.jpg';

  // ✅ Get the directory path for storing profile images
  static Future<Directory> _getProfileImagesDirectory() async {
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final Directory profileDir = Directory('${appDocDir.path}/$_PROFILE_IMAGES_FOLDER');
    
    if (!await profileDir.exists()) {
      await profileDir.create(recursive: true);
    }
    return profileDir;
  }

  // ✅ Save profile image to local file storage
  static Future<String?> saveImage(File imageFile, String userId) async {
    try {
      final Directory profileDir = await _getProfileImagesDirectory();
      final String fileName = '${userId}$_IMAGE_EXTENSION';
      final File savedFile = File('${profileDir.path}/$fileName');
      
      await imageFile.copy(savedFile.path);
      
      print('✅ Image saved to: ${savedFile.path}');
      return savedFile.path;
    } catch (e) {
      print('❌ Error saving image to file: $e');
      return null;
    }
  }

  // ✅ Load profile image from local file storage
  static Future<File?> loadImage(String userId) async {
    try {
      final Directory profileDir = await _getProfileImagesDirectory();
      final String fileName = '${userId}$_IMAGE_EXTENSION';
      final File imageFile = File('${profileDir.path}/$fileName');
      
      if (await imageFile.exists()) {
        print('✅ Image loaded from: ${imageFile.path}');
        return imageFile;
      }
      
      return null;
    } catch (e) {
      print('❌ Error loading image from file: $e');
      return null;
    }
  }

  // ✅ Delete profile image from local file storage
  static Future<void> deleteImage(String userId) async {
    try {
      final Directory profileDir = await _getProfileImagesDirectory();
      final String fileName = '${userId}$_IMAGE_EXTENSION';
      final File imageFile = File('${profileDir.path}/$fileName');
      
      if (await imageFile.exists()) {
        await imageFile.delete();
        print('✅ Image deleted from file storage');
      }
    } catch (e) {
      print('❌ Error deleting image: $e');
    }
  }

  // ✅ Delete all profile images (clear cache)
  static Future<void> deleteAllImages() async {
    try {
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final Directory profileDir = Directory('${appDocDir.path}/$_PROFILE_IMAGES_FOLDER');
      
      if (await profileDir.exists()) {
        await profileDir.delete(recursive: true);
        print('✅ All profile images deleted');
      }
    } catch (e) {
      print('❌ Error deleting all profile images: $e');
    }
  }
}