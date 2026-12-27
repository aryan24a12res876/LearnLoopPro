import 'package:learnloop_server/coach.dart';
import 'package:learnloop_server/store.dart';
import 'package:learnloop_server/math.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart';
import 'dart:convert';

Future<void> main() async {
  for (int i = 0; i < 8; i++) {
    final q = task(i);
    assert(q['choices'].toSet().length == 4);
    for (int j = 0; j < 4; j++) {
      assert(follow(i, j) != i);
    }
  }
  final client = MockClient((r) async {
    assert(r.headers['x-goog-api-key'] == 'local-mock');
    assert(!r.body.contains('room'));
    return Response(
      jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': 'Slice the cakes equally. What changed?'},
              ],
            },
          },
        ],
      }),
      200,
    );
  });
  final key = 'loop:v2:${env("GEMINI_MODEL", "gemini-3.8-flash")}:0:0:false';
  await cache(['DEL', key]);
  final a = await coach(0, 0, false, client: client);
  assert(a['source'] == 'gemini');
  assert((await coach(0, 0, false, client: client))['source'] == 'redis');
  await cache(['DEL', key]);
  print('Math, mock Gemini and real Redis passed.');
}
