import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('designers_locker.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const boolType = 'BOOLEAN NOT NULL';
    const integerType = 'INTEGER';

    await db.execute('''
CREATE TABLE users (
  id $idType,
  email $textType,
  password $textType
  )
''');

    await db.execute('''
CREATE TABLE folders (
  id $idType,
  user_id $integerType NOT NULL,
  name $textType,
  parent_id $integerType,
  is_secured $boolType,
  password TEXT,
  created_at $textType,
  FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  FOREIGN KEY (parent_id) REFERENCES folders (id) ON DELETE CASCADE
  )
''');

    await db.execute('''
CREATE TABLE files (
  id $idType,
  folder_id $integerType NOT NULL,
  name $textType,
  path $textType,
  type $textType,
  created_at $textType,
  size $integerType,
  FOREIGN KEY (folder_id) REFERENCES folders (id) ON DELETE CASCADE
  )
''');
  }

  Future<int> createUser(String email, String password) async {
    final db = await instance.database;
    final map = {'email': email, 'password': password};
    return await db.insert('users', map);
  }

  // Returns user id if successful, else null
  Future<int?> authenticateUser(String email, String password) async {
    final db = await instance.database;
    final maps = await db.query(
      'users',
      columns: ['id'],
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
    );

    if (maps.isNotEmpty) {
      return maps.first['id'] as int;
    } else {
      return null;
    }
  }

  Future<int> createFolder(Map<String, dynamic> folder) async {
    final db = await instance.database;
    return await db.insert('folders', folder);
  }

  Future<List<Map<String, dynamic>>> getRootFolders(int userId) async {
    final db = await instance.database;
    return await db.query('folders', where: 'user_id = ? AND parent_id IS NULL', whereArgs: [userId]);
  }

  Future<List<Map<String, dynamic>>> getSubFolders(int folderId) async {
    final db = await instance.database;
    return await db.query('folders', where: 'parent_id = ?', whereArgs: [folderId]);
  }
  
  Future<List<Map<String, dynamic>>> getFiles(int folderId) async {
    final db = await instance.database;
    return await db.query('files', where: 'folder_id = ?', whereArgs: [folderId]);
  }

  Future<int> addFile(Map<String, dynamic> file) async {
    final db = await instance.database;
    return await db.insert('files', file);
  }

  Future<int> deleteFolder(int id) async {
    final db = await instance.database;
    return await db.delete('folders', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> renameFolder(int id, String newName) async {
    final db = await instance.database;
    return await db.update('folders', {'name': newName}, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteFile(int id) async {
    final db = await instance.database;
    return await db.delete('files', where: 'id = ?', whereArgs: [id]);
  }
  
  Future<int> moveFile(int fileId, int newFolderId) async {
      final db = await instance.database;
      return await db.update('files', {'folder_id': newFolderId}, where: 'id = ?', whereArgs: [fileId]);
  }
  
  Future<int> renameFile(int id, String newName) async {
    final db = await instance.database;
    return await db.update('files', {'name': newName}, where: 'id = ?', whereArgs: [id]);
  }
  
  Future<List<Map<String, dynamic>>> searchFolders(int userId, String query) async {
      final db = await instance.database;
      return await db.query('folders', where: 'user_id = ? AND name LIKE ?', whereArgs: [userId, '%$query%']);
  }
  
  Future<List<Map<String, dynamic>>> searchFiles(int userId, String query) async {
      final db = await instance.database;
      return await db.rawQuery('''
        SELECT f.* FROM files f
        JOIN folders fd ON f.folder_id = fd.id
        WHERE fd.user_id = ? AND f.name LIKE ?
      ''', [userId, '%$query%']);
  }
}
