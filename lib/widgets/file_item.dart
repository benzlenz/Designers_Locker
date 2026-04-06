import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'dart:io';

class FileItem extends StatelessWidget {
  final Map<String, dynamic> file;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final int viewMode;

  const FileItem({
    super.key,
    required this.file,
    required this.onTap,
    required this.onLongPress,
    required this.viewMode,
  });

  @override
  Widget build(BuildContext context) {
    bool isImage = file['type']?.toString().startsWith('image/') ?? false;
    bool isVideo = file['type']?.toString().startsWith('video/') ?? false;
    bool isAudio = file['type']?.toString().startsWith('audio/') ?? false;

    IconData getIcon() {
      if (isImage) return Icons.image;
      if (isVideo) return Icons.video_file;
      if (isAudio) return Icons.audio_file;
      return Icons.insert_drive_file;
    }

    Widget getThumbnail(double size) {
      if (isImage && file['path'] != null) {
        return Image.file(
          File(file['path']),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(Icons.image, size: size, color: Theme.of(context).primaryColor),
        );
      }
      return Icon(getIcon(), size: size, color: Theme.of(context).primaryColor);
    }

    if (viewMode == 3) {
      // List View
      return ListTile(
        leading: getThumbnail(40),
        title: Text(file['name'], style: const TextStyle(color: Colors.white)),
        onTap: () {
          OpenFile.open(file['path']);
        },
        onLongPress: onLongPress,
      );
    }

    // Grid Views
    double iconSize = 48.0;
    if (viewMode == 0) iconSize = 80.0;
    if (viewMode == 2) iconSize = 32.0;

    return InkWell(
      onTap: () {
        OpenFile.open(file['path']);
      },
      onLongPress: onLongPress,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(child: Center(child: getThumbnail(iconSize))),
          const SizedBox(height: 8),
          Text(
            file['name'],
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
