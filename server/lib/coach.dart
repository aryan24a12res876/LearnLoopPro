import 'dart:convert';
import 'package:http/http.dart' as http;
import 'store.dart';
import 'math.dart';

Future<Map> coach(int id, int first, bool hi, {http.Client? client}) async {
  final q = task(id);
  final model = env('GEMINI_MODEL', 'gemini-3.8-flash');
  final key = 'loop:v2:$model:$id:$first:$hi';
  final fallback = {
    'source': 'rules',
    'text': hi
        ? [
            'हर को जोड़ने से टुकड़ों का आकार बदल जाता है। दोनों को बराबर हिस्सों में बाँटें।',
            'पहले हर को रखने से दूसरे हिस्से का मान बदलता है। दोनों हर का लघुत्तम समापवर्त्य लें।',
            'आपका हर सही है। अंश को भी उसी गुणक से बढ़ाएँ।',
            'सही! अब सोचें कि दोनों भिन्नों के बराबर आकार के हिस्से क्यों चाहिए।',
          ][first]
        : [
            'Adding denominators changes the size of each piece. Cut both wholes into equal-sized pieces first.',
            'The first denominator cannot describe both pieces here. Find a shared multiple.',
            'The denominator is right. Scale each numerator by the same factor as its denominator.',
            'Correct. Can you explain why the pieces need to be the same size?',
          ][first],
  };
  try {
    final hit = await cache(['GET', key]);
    if (hit is String) return {'source': 'redis', 'text': hit};
    final secret = env('GEMINI_API_KEY');
    if (secret.isEmpty) return fallback;
    // Shared per-hour cap. Stop remote inference if Redis cannot enforce the limit.
    final bucket =
        'loop:budget:${DateTime.now().millisecondsSinceEpoch ~/ 3600000}';
    final n = await cache(['INCR', bucket]);
    if (n == 1) await cache(['EXPIRE', bucket, '7200']);
    if (n > int.parse(env('AI_HOURLY_CAP', '30'))) return fallback;
    final prompt =
        'Explain the idea of adding 1/${q["a"]} and 1/${q["b"]} in ${hi ? "simple Hindi in Devanagari" : "plain English"}. The learner chose ${q["choices"][first]}. Possible reasoning: ${causes[first]}. Correct result ${q["choices"][3]}. Use a concrete analogy with equal pieces, followed by one reflective question. Maximum 40 words. Plain text only. Do not include digits or equations. Do not assign a grade.';
    final api = client ?? http.Client();
    try {
      final res = await api
          .post(
            Uri.https(
              'generativelanguage.googleapis.com',
              '/v1beta/models/$model:generateContent',
            ),
            headers: {
              'x-goog-api-key': secret,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt},
                  ],
                },
              ],
            }),
          )
          .timeout(Duration(seconds: 9));
      if (res.statusCode != 200) return fallback;
      final text =
          (jsonDecode(
                    utf8.decode(res.bodyBytes),
                  )['candidates'][0]['content']['parts'].last['text']
                  as String)
              .trim();
      if (text.isEmpty ||
          text.length > 500 ||
          RegExp(r'[0-9०-९=]').hasMatch(text))
        return fallback;
      await cache(['SET', key, text, 'EX', '86400']);
      return {'source': 'gemini', 'text': text};
    } finally {
      if (client == null) api.close();
    }
  } catch (_) {
    return fallback;
  }
}
