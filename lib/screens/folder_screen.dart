import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

import '../core/database_helper.dart';
import '../widgets/folder_item.dart';
import '../widgets/file_item.dart';
import '../widgets/custom_text_field.dart';

class FolderScreen extends StatefulWidget {
  final Map<String, dynamic> folder;

  const FolderScreen({super.key, required this.folder});

  @override
  State<FolderScreen> createState() => _FolderScreenState();
}

class _FolderScreenState extends State<FolderScreen> {
  List<Map<String, dynamic>> _subFolders = [];
  List<Map<String, dynamic>> _files = [];
  bool _isLoading = true;
  int _viewMode = 0; // 0: Large, 1: Medium, 2: Small, 3: List
  int? _userId;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getInt('user_id');

    final folderId = widget.folder['id'];
    final folders = await DatabaseHelper.instance.getSubFolders(folderId);
    final files = await DatabaseHelper.instance.getFiles(folderId);

    setState(() {
      _subFolders = folders;
      _files = files;
      _isLoading = false;
    });
  }

  void _cycleViewMode() {
    setState(() {
      _viewMode = (_viewMode + 1) % 4;
    });
  }

  void _showAddOptions() {
    final isSpecialFolder =
        widget.folder['name'] == 'Asset Folder' || widget.folder['name'] == 'Draft Folder';

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.create_new_folder, color: Color(0xFF39FF14)),
                title: const Text('Create Subfolder', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _showCreateSubfolderDialog();
                },
              ),
              if (isSpecialFolder)
                ListTile(
                  leading: const Icon(Icons.upload_file, color: Color(0xFF39FF14)),
                  title: const Text('Upload files', style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.pop(context);
                    _uploadFiles();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _uploadFiles() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(allowMultiple: true);

      if (result != null) {
        final appDir = await getApplicationDocumentsDirectory();
        
        for (var file in result.files) {
          if (file.path != null) {
            // Copy file to app directory
            final newPath = p.join(appDir.path, '${DateTime.now().millisecondsSinceEpoch}_${file.name}');
            final newFile = await File(file.path!).copy(newPath);

            // Insert into DB
            final newFileData = {
              'folder_id': widget.folder['id'],
              'name': file.name,
              'path': newFile.path,
              'type': file.extension != null ? _getMimeType(file.extension!) : 'unknown',
              'created_at': DateTime.now().toIso8601String(),
              'size': file.size,
            };

            await DatabaseHelper.instance.addFile(newFileData);
          }
        }
        _loadItems();
      }
    } catch (e) {
      debugPrint("Error picking file: $e");
    }
  }

  String _getMimeType(String extension) {
    if (['jpg', 'jpeg', 'png', 'gif'].contains(extension.toLowerCase())) return 'image/$extension';
    if (['mp4', 'mkv', 'avi'].contains(extension.toLowerCase())) return 'video/$extension';
    if (['mp3', 'wav', 'aac'].contains(extension.toLowerCase())) return 'audio/$extension';
    return 'application/octet-stream';
  }

  void _showCreateSubfolderDialog() {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          title: const Text('Create Subfolder', style: TextStyle(color: Color(0xFF39FF14))),
          content: CustomTextField(
            label: 'Folder Name',
            controller: nameController,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isNotEmpty) {
                  final newFolder = {
                    'user_id': _userId,
                    'name': nameController.text.trim(),
                    'parent_id': widget.folder['id'],
                    'is_secured': 0, // Assuming subfolders inherit or are public
                    'created_at': DateTime.now().toIso8601String(),
                  };
                  await DatabaseHelper.instance.createFolder(newFolder);
                  if (mounted) {
                    Navigator.pop(context);
                    _loadItems();
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }

  void _onFolderTap(Map<String, dynamic> folder) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FolderScreen(folder: folder)),
    ).then((_) => _loadItems());
  }

  void _onFolderLongPress(Map<String, dynamic> folder) {
    _showActionMenu(folder, isFolder: true);
  }

  void _onFileLongPress(Map<String, dynamic> file) {
    _showActionMenu(file, isFolder: false);
  }

  void _showActionMenu(Map<String, dynamic> item, {required bool isFolder}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: Text('Delete ${isFolder ? "Folder" : "File"}', style: const TextStyle(color: Colors.red)),
                onTap: () async {
                  if (isFolder) {
                    await DatabaseHelper.instance.deleteFolder(item['id']);
                  } else {
                    await DatabaseHelper.instance.deleteFile(item['id']);
                  }
                  if (mounted) {
                    Navigator.pop(context);
                    _loadItems();
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit, color: Color(0xFF39FF14)),
                title: Text('Rename ${isFolder ? "Folder" : "File"}', style: const TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _showRenameDialog(item, isFolder: isFolder);
                },
              ),
              ListTile(
                leading: const Icon(Icons.drive_file_move, color: Color(0xFF39FF14)),
                title: Text('Move ${isFolder ? "Folder" : "File"}', style: const TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _showMoveDialog(item, isFolder: isFolder);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRenameDialog(Map<String, dynamic> item, {required bool isFolder}) {
    final nameController = TextEditingController(text: item['name']);
    showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
             backgroundColor: Theme.of(context).scaffoldBackgroundColor,
             title: Text('Rename ${isFolder ? "Folder" : "File"}', style: const TextStyle(color: Color(0xFF39FF14))),
             content: CustomTextField(
                        label: 'Name',
                        controller: nameController,
                      ),
             actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                     if (nameController.text.trim().isNotEmpty) {
                        if (isFolder) {
                          await DatabaseHelper.instance.renameFolder(item['id'], nameController.text.trim());
                        } else {
                          await DatabaseHelper.instance.renameFile(item['id'], nameController.text.trim());
                        }
                        if (mounted) {
                           Navigator.pop(context);
                           _loadItems();
                        }
                     }
                  },
                  child: const Text('Rename'),
                ),
             ],
          );
        }
      );
  }

  void _showMoveDialog(Map<String, dynamic> item, {required bool isFolder}) async {
    // simplified implementation: show a list of root folders
    final folders = await DatabaseHelper.instance.getRootFolders(_userId!);
    
    if (mounted) {
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
             backgroundColor: Theme.of(context).scaffoldBackgroundColor,
             title: const Text('Move to', style: TextStyle(color: Color(0xFF39FF14))),
             content: SizedBox(
               width: double.maxFinite,
               child: ListView.builder(
                 shrinkWrap: true,
                 itemCount: folders.length,
                 itemBuilder: (context, index) {
                   final targetFolder = folders[index];
                   return ListTile(
                     leading: const Icon(Icons.folder, color: Color(0xFF39FF14)),
                     title: Text(targetFolder['name'], style: const TextStyle(color: Colors.white)),
                     onTap: () async {
                       if (isFolder) {
                          // Note: complex nested moving is simplified here 
                          // It only allows moving to root folders
                          final db = await DatabaseHelper.instance.database;
                          await db.update('folders', {'parent_id': targetFolder['id']}, where: 'id = ?', whereArgs: [item['id']]);
                       } else {
                          await DatabaseHelper.instance.moveFile(item['id'], targetFolder['id']);
                       }
                       if (mounted) {
                         Navigator.pop(context);
                         _loadItems();
                       }
                     },
                   );
                 },
               ),
             ),
             actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
             ],
          );
        }
      );
    }
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_subFolders.isEmpty && _files.isEmpty) {
      return const Center(
        child: Text(
          'Folder is empty.',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
      );
    }

    List<Widget> items = [];
    
    if (_viewMode == 3) {
      // List
      for (var folder in _subFolders) {
        items.add(FolderItem(
          folder: folder,
          viewMode: _viewMode,
          onTap: () => _onFolderTap(folder),
          onLongPress: () => _onFolderLongPress(folder),
        ));
      }
      for (var file in _files) {
        items.add(FileItem(
          file: file,
          viewMode: _viewMode,
          onTap: () {},
          onLongPress: () => _onFileLongPress(file),
        ));
      }
      return ListView(children: items);
    }

    // Grid
    int crossAxisCount = 2;
    if (_viewMode == 1) crossAxisCount = 3;
    if (_viewMode == 2) crossAxisCount = 4;

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: _subFolders.length + _files.length,
      itemBuilder: (context, index) {
        if (index < _subFolders.length) {
          final folder = _subFolders[index];
          return FolderItem(
            folder: folder,
            viewMode: _viewMode,
            onTap: () => _onFolderTap(folder),
            onLongPress: () => _onFolderLongPress(folder),
          );
        } else {
          final file = _files[index - _subFolders.length];
          return FileItem(
            file: file,
            viewMode: _viewMode,
            onTap: () {},
            onLongPress: () => _onFileLongPress(file),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    IconData viewIcon;
    switch (_viewMode) {
      case 0: viewIcon = Icons.window; break;
      case 1: viewIcon = Icons.grid_view; break;
      case 2: viewIcon = Icons.apps; break;
      case 3: viewIcon = Icons.view_list; break;
      default: viewIcon = Icons.grid_view;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.folder['name']}'),
        actions: [
          IconButton(
            icon: Icon(viewIcon),
            color: const Color(0xFF39FF14),
            onPressed: _cycleViewMode,
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddOptions,
        child: const Icon(Icons.add),
      ),
    );
  }
}
