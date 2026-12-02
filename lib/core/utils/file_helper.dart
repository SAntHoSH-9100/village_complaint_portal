import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class FileHelper {
  /// Builds a cross-platform image widget from an [XFile].
  /// Works seamlessly across Web, Android, iOS, and Desktop without `dart:io`.
  static Widget buildXImagePreview(
    XFile file, {
    double width = double.infinity,
    double height = 230,
    BoxFit fit = BoxFit.cover,
  }) {
    return FutureBuilder<Uint8List>(
      future: file.readAsBytes(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: width,
            height: height,
            color: Colors.grey.shade100,
            child: const Center(child: CircularProgressIndicator.adaptive()),
          );
        }

        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            width: width,
            height: height,
            color: Colors.grey.shade200,
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.broken_image, color: Colors.grey, size: 40),
                SizedBox(height: 8),
                Text(
                  'Unable to load preview',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          );
        }

        return Image.memory(
          snapshot.data!,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: width,
              height: height,
              color: Colors.grey.shade200,
              child: const Icon(
                Icons.broken_image,
                color: Colors.grey,
                size: 40,
              ),
            );
          },
        );
      },
    );
  }

  /// Safely extracts the display filename from an [XFile] without `Platform.pathSeparator`.
  static String getFileName(XFile file) {
    if (file.name.isNotEmpty) {
      return file.name;
    }
    final path = file.path;
    if (path.isEmpty) return 'Attached Media';
    final normalizedPath = path.replaceAll('\\', '/');
    return normalizedPath.split('/').last;
  }
}
