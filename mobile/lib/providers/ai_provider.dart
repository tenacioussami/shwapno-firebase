import 'package:flutter/foundation.dart';

import '../services/api_service.dart';

class ChatMessage {
  final String role, text;
  final Map<String, dynamic>? result;
  const ChatMessage(this.role, this.text, [this.result]);
}

class AiProvider extends ChangeNotifier {
  final ApiService api;
  final List<ChatMessage> messages = [];
  bool busy = false;
  int _generation = 0;
  String? error;
  AiProvider(this.api);
  void clear() {
    _generation++;
    busy = false;
    messages.clear();
    error = null;
    notifyListeners();
  }

  Future<void> send(String text) async {
    if (busy || text.trim().isEmpty) return;
    final generation = _generation;
    final history = messages
        .skip(messages.length > 18 ? messages.length - 18 : 0)
        .map((m) => {'role': m.role, 'content': m.text})
        .toList();
    messages.add(ChatMessage('user', text));
    busy = true;
    error = null;
    notifyListeners();
    try {
      final result = Map<String, dynamic>.from(
        await api.request(
          'ai/assistant/',
          method: 'POST',
          body: {'message': text, 'history': history},
        ),
      );
      if (generation != _generation) return;
      messages.add(ChatMessage('assistant', result['reply'], result));
    } catch (e) {
      if (generation != _generation) return;
      error = e.toString();
    }
    busy = false;
    notifyListeners();
  }
}
