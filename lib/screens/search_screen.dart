import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/database_helper.dart';
import '../widgets/folder_item.dart';
import '../widgets/file_item.dart';
import 'folder_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _folderResults = [];
  List<Map<String, dynamic>> _fileResults = [];
  bool _isLoading = false;
  int? _userId;

  @override
  void initState() {
    super.initState();
    _initUserId();
  }

  Future<void> _initUserId() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getInt('user_id');
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty || _userId == null) {
      setState(() {
        _folderResults = [];
        _fileResults = [];
      });
      return;
    }

    setState(() => _isLoading = true);
    
    final folders = await DatabaseHelper.instance.searchFolders(_userId!, query);
    final files = await DatabaseHelper.instance.searchFiles(_userId!, query);

    setState(() {
      _folderResults = folders;
      _fileResults = files;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search for folders or files...',
            hintStyle: TextStyle(color: Colors.grey[400]),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            filled: false,
          ),
          onChanged: _performSearch,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _searchController.clear();
              _performSearch('');
            },
          )
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : (_folderResults.isEmpty && _fileResults.isEmpty && _searchController.text.isNotEmpty)
          ? const Center(child: Text('No results found.', style: TextStyle(color: Colors.white)))
          : ListView(
              children: [
                if (_folderResults.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('Folders', style: TextStyle(color: Color(0xFF39FF14), fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  ..._folderResults.map((folder) => ListTile(
                        leading: const Icon(Icons.folder, color: Color(0xFF39FF14)),
                        title: Text(folder['name'], style: const TextStyle(color: Colors.white)),
                        subtitle: Text(folder['created_at'].toString().substring(0, 10), style: const TextStyle(color: Colors.grey)),
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => FolderScreen(folder: folder)),
                          );
                        },
                      )),
                ],
                if (_fileResults.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('Files', style: TextStyle(color: Color(0xFF39FF14), fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  ..._fileResults.map((file) => ListTile(
                        leading: const Icon(Icons.insert_drive_file, color: Color(0xFF39FF14)),
                        title: Text(file['name'], style: const TextStyle(color: Colors.white)),
                        subtitle: Text(file['created_at'].toString().substring(0, 10), style: const TextStyle(color: Colors.grey)),
                      )),
                ]
              ],
            ),
    );
  }
}
