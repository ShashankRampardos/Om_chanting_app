import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class Sound {
  final int id;
  final String name;
  final String previewUrl;
  final String downloadLink;
  final String localFullPath;
  final String localPreviewPath;

  const Sound({
    required this.id,
    required this.name,
    required this.previewUrl,
    required this.downloadLink,
    required this.localFullPath,
    required this.localPreviewPath,
  });

  // Factory constructor to restore a Sound instance from saved local JSON
  factory Sound.fromJson(Map<String, dynamic> json) {
    final previews = json['previews'] as Map<String, dynamic>?;
    final String url =
        (previews?['preview-lq-mp3'] ?? previews?['preview-hq-mp3'] ?? '')
            as String;
    final String savedPreviewPath = (json['localPreviewPath'] as String?) ?? '';
    final String savedFullPath =
        (json['localFullPath'] as String?) ?? savedPreviewPath;

    return Sound(
      id: json['id'] as int,
      name: json['name'] as String,
      previewUrl: url,
      downloadLink: (json['download'] as String?) ?? '',
      localPreviewPath: savedPreviewPath,
      localFullPath: savedFullPath,
    );
  }

  // Parses Freesound API response and assigns a unique local file path
  static Future<Sound?> fromJsonWithPaths(Map<String, dynamic> json) async {
    try {
      final int id = json['id'] as int;
      final String rawName = (json['name'] as String).trim();
      final int dotIndex = rawName.lastIndexOf('.');
      final String name = dotIndex > 0
          ? rawName.substring(0, dotIndex).trim()
          : rawName;

      final String? previewUrl = json['previews']?['preview-lq-mp3'] as String?;

      if (previewUrl == null || previewUrl.isEmpty) return null;

      final dir = await getApplicationDocumentsDirectory();
      final String safeName = name
          .replaceAll(RegExp(r'[^\w\s-]'), '')
          .trim()
          .replaceAll(RegExp(r'\s+'), '_');
      final String previewPath = '${dir.path}/${id}_$safeName.mp3';

      return Sound(
        id: id,
        name: name,
        previewUrl: previewUrl,
        downloadLink: (json['download'] as String?) ?? '',
        localFullPath: previewPath,
        localPreviewPath: previewPath,
      );
    } catch (e, st) {
      debugPrint('error in Sound.fromJsonWithPaths: $e');
      debugPrint('stackTrace: $st');
      return null;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'previews': {'preview-lq-mp3': previewUrl},
      'download': downloadLink,
      'localFullPath': localFullPath,
      'localPreviewPath': localPreviewPath,
    };
  }
}
