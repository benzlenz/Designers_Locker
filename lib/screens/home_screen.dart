import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/database_helper.dart';
import '../widgets/folder_item.dart';
import '../widgets/custom_text_field.dart';
import 'login_screen.dart';
import 'folder_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int? _userId;
  List<Map<String, dynamic>> _folders = [];
  bool _isLoading = true;
  int _viewMode = 0; // 0: Large, 1: Medium, 2: Small, 3: List

  @override
  void initState() {
    super.initState();
    _loadUserAndFolders();
  }

  Future<void> _loadUserAndFolders() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getInt('user_id');
    if (_userId != null) {
      await _fetchFolders();
    } else {
      if (mounted) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      }
    }
  }

  Future<void> _fetchFolders() async {
    setState(() => _isLoading = true);
    final folders = await DatabaseHelper.instance.getRootFolders(_userId!);
    setState(() {
      _folders = folders;
      _isLoading = false;
    });
  }

  void _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  void _cycleViewMode() {
    setState(() {
      _viewMode = (_viewMode + 1) % 4;
    });
  }

  void _showCreateFolderDialog() {
    final nameController = TextEditingController();
    final passwordController = TextEditingController();
    bool isSecured = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateBuilder) {
            return AlertDialog(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              title: const Text('About folder', style: TextStyle(color: Color(0xFF39FF14))),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomTextField(
                      label: 'Folder Name',
                      controller: nameController,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Theme(
                          data: Theme.of(context).copyWith(
                            unselectedWidgetColor: const Color(0xFF39FF14),
                          ),
                          child: Checkbox(
                            value: isSecured,
                            activeColor: const Color(0xFF39FF14),
                            checkColor: Colors.black,
                            onChanged: (value) {
                              setStateBuilder(() {
                                isSecured = value ?? false;
                              });
                            },
                          ),
                        ),
                        const Text('Secure file', style: TextStyle(color: Colors.white)),
                      ],
                    ),
                    if (isSecured) ...[
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: 'Password',
                        controller: passwordController,
                        isPassword: true,
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty) return;

                    final newFolder = {
                      'user_id': _userId,
                      'name': nameController.text.trim(),
                      'parent_id': null,
                      'is_secured': isSecured ? 1 : 0,
                      'password': isSecured ? passwordController.text : null,
                      'created_at': DateTime.now().toIso8601String(),
                    };

                    final folderId = await DatabaseHelper.instance.createFolder(newFolder);

                    // Automatically create Asset and Draft folders
                    final assetFolder = {
                      'user_id': _userId,
                      'name': 'Asset Folder',
                      'parent_id': folderId,
                      'is_secured': 0,
                      'created_at': DateTime.now().toIso8601String(),
                    };
                    final draftFolder = {
                      'user_id': _userId,
                      'name': 'Draft Folder',
                      'parent_id': folderId,
                      'is_secured': 0,
                      'created_at': DateTime.now().toIso8601String(),
                    };
                    await DatabaseHelper.instance.createFolder(assetFolder);
                    await DatabaseHelper.instance.createFolder(draftFolder);

                    if (mounted) {
                      Navigator.pop(context);
                      _fetchFolders();
                    }
                  },
                  child: const Text('Create Folder'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openFolder(Map<String, dynamic> folder) {
    if (folder['is_secured'] == 1) {
      final passwordController = TextEditingController();
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
             backgroundColor: Theme.of(context).scaffoldBackgroundColor,
             title: const Text('Secured Folder', style: TextStyle(color: Color(0xFF39FF14))),
             content: CustomTextField(
                        label: 'Enter Password',
                        controller: passwordController,
                        isPassword: true,
                      ),
             actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                     if (passwordController.text == folder['password']) {
                         Navigator.pop(context);
                         Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => FolderScreen(folder: folder)),
                        ).then((_) => _fetchFolders());
                     } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Incorrect password', style: TextStyle(color: Colors.white)), backgroundColor: Colors.red),
                        );
                     }
                  },
                  child: const Text('Open'),
                ),
             ],
          );
        }
      );
    } else {
       Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => FolderScreen(folder: folder)),
      ).then((_) => _fetchFolders());
    }
  }

  void _onFolderLongPress(Map<String, dynamic> folder) {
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
                title: const Text('Delete Folder', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  await DatabaseHelper.instance.deleteFolder(folder['id']);
                  if (mounted) {
                    Navigator.pop(context);
                    _fetchFolders();
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit, color: Color(0xFF39FF14)),
                title: const Text('Rename Folder', style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _showRenameDialog(folder);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRenameDialog(Map<String, dynamic> folder) {
    final nameController = TextEditingController(text: folder['name']);
    showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
             backgroundColor: Theme.of(context).scaffoldBackgroundColor,
             title: const Text('Rename Folder', style: TextStyle(color: Color(0xFF39FF14))),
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
                        await DatabaseHelper.instance.renameFolder(folder['id'], nameController.text.trim());
                        if (mounted) {
                           Navigator.pop(context);
                           _fetchFolders();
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

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_folders.isEmpty) {
      return const Center(
        child: Text(
          'Folder is empty, please create folder.',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
      );
    }

    if (_viewMode == 3) {
      // List
      return ListView.builder(
        itemCount: _folders.length,
        itemBuilder: (context, index) {
          final folder = _folders[index];
          return FolderItem(
            folder: folder,
            viewMode: _viewMode,
            onTap: () => _openFolder(folder),
            onLongPress: () => _onFolderLongPress(folder),
          );
        },
      );
    }

    // Grid (Large = 0: 2 cols, Medium = 1: 3 cols, Small = 2: 4 cols)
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
      itemCount: _folders.length,
      itemBuilder: (context, index) {
        final folder = _folders[index];
        return FolderItem(
          folder: folder,
          viewMode: _viewMode,
          onTap: () => _openFolder(folder),
          onLongPress: () => _onFolderLongPress(folder),
        );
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
        title: const Text('Designers Locker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          )
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.search),
                  color: const Color(0xFF39FF14),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SearchScreen()),
                    );
                  },
                ),
                IconButton(
                  icon: Icon(viewIcon),
                  color: const Color(0xFF39FF14),
                  onPressed: _cycleViewMode,
                ),
              ],
            ),
          ),
        ),
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateFolderDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
