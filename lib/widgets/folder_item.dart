import 'package:flutter/material.dart';

class FolderItem extends StatelessWidget {
  final Map<String, dynamic> folder;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final int viewMode; // 0: Large, 1: Medium, 2: Small, 3: List

  const FolderItem({
    super.key,
    required this.folder,
    required this.onTap,
    required this.onLongPress,
    required this.viewMode,
  });

  @override
  Widget build(BuildContext context) {
    if (viewMode == 3) {
      // List View
      return ListTile(
        leading: Icon(
          folder['is_secured'] == 1 ? Icons.lock_outline : Icons.folder,
          color: Theme.of(context).primaryColor,
        ),
        title: Text(folder['name'], style: const TextStyle(color: Colors.white)),
        onTap: onTap,
        onLongPress: onLongPress,
      );
    }

    // Grid Views
    double iconSize = 48.0;
    if (viewMode == 0) iconSize = 80.0;
    if (viewMode == 2) iconSize = 32.0;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            folder['is_secured'] == 1 ? Icons.lock : Icons.folder,
            size: iconSize,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(height: 8),
          Text(
            folder['name'],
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
