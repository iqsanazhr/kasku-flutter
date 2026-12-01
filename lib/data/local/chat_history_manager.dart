import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../domain/models/transaction_models.dart';

class ChatHistoryManager {
  Future<File> get _file async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}kasku_chat_history.json');
  }

  Future<List<ChatSessionItem>> loadSessions() async {
    try {
      final f = await _file;
      if (!await f.exists()) return [];
      final content = await f.readAsString();
      if (content.trim().isEmpty) return [];
      final decoded = jsonDecode(content) as List<dynamic>;
      return decoded
          .map((e) => ChatSessionItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSessions(List<ChatSessionItem> sessions) async {
    try {
      final f = await _file;
      final content = jsonEncode(sessions.map((e) => e.toJson()).toList());
      await f.writeAsString(content);
    } catch (_) {}
  }

  Future<void> clearAll() async {
    try {
      final f = await _file;
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }
}
