import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

/// Service helper to upload an article image to Firebase Storage and obtain the public URL.
/// Usage:
///   final url = await ArticleImageUploader.upload(file);
/// The returned URL can be stored in the `imageUrl` field of `ArtikelModel`.
class ArticleImageUploader {
  /// Uploads the given [file] to the `artikel_gambar/` folder in Firebase Storage.
  /// The file name is prefixed with the current timestamp to avoid collisions.
  /// Returns the download URL which can be saved directly to Firestore.
  static Future<String> upload(File file) async {
    // Generate a unique path: artikel_gambar/<timestamp>_<originalName>
    final String fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.uri.pathSegments.last}';
    final Reference storageRef = FirebaseStorage.instance.ref().child('artikel_gambar').child(fileName);

    // Upload the file.
    final UploadTask uploadTask = storageRef.putFile(file);
    // Await completion (throws if fails).
    await uploadTask.whenComplete(() => null);

    // Get the public download URL.
    final String downloadUrl = await storageRef.getDownloadURL();
    return downloadUrl;
  }
}
