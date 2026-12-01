import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shwapno/providers/ai_provider.dart';
import 'package:shwapno/services/api_service.dart';

void main() {
  test('Clearing a session discards an in-flight AI reply', () async {
    final response = Completer<http.Response>();
    final ai = AiProvider(
      ApiService(client: MockClient((_) => response.future)),
    );
    final pending = ai.send('Suggest rice');
    ai.clear();
    response.complete(
      http.Response('{"reply":"Old account reply","items":[]}', 200),
    );
    await pending;
    expect(ai.messages, isEmpty);
    expect(ai.busy, isFalse);
  });
  test('Unavailable AI shows an error without fabricating an answer', () async {
    final ai = AiProvider(
      ApiService(
        client: MockClient(
          (_) async => http.Response('{"detail":"AI unavailable"}', 503),
        ),
      ),
    );
    await ai.send('Suggest rice');
    expect(ai.messages.length, 1);
    expect(ai.messages.single.role, 'user');
    expect(ai.error, contains('unavailable'));
    expect(ai.busy, isFalse);
  });
}
