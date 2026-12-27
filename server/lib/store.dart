import 'dart:io';
import 'package:postgres/postgres.dart';
import 'package:redis/redis.dart';
import 'math.dart';

String env(String k, [String fallback = '']) =>
    Platform.environment[k] ?? fallback;

class Store {
  late final Pool db;
  Future<void> init() async {
    db = Pool.withEndpoints(
      [
        Endpoint(
          host: env('PGHOST', '127.0.0.1'),
          port: int.parse(env('PGPORT', '5432')),
          database: env('PGDATABASE', 'learnloop'),
          username: env('PGUSER', 'loop'),
          password: env('PGPASSWORD'),
        ),
      ],
      settings: PoolSettings(
        sslMode: env('PGSSL', 'verifyFull') == 'disable'
            ? SslMode.disable
            : SslMode.verifyFull,
        maxConnectionCount: 5,
      ),
    );
    await db.execute(await File('sql/001_rounds.sql').readAsString());
  }

  Future<void> record(
    String room,
    String token,
    int id,
    int first,
    bool confident,
    int last,
  ) async {
    await db.execute(
      Sql.named(
        'INSERT INTO loop_rounds(room,token,start_id,first_code,confident,follow_code) VALUES (@room,@token,@id,@first,@conf,@last) ON CONFLICT DO NOTHING',
      ),
      parameters: {
        'room': room,
        'token': token,
        'id': id,
        'first': labels[first],
        'conf': confident,
        'last': labels[last],
      },
    );
  }

  Future<Map> report(String room) async {
    final rows = await db.execute(
      Sql.named(
        """SELECT first_code, count(*), count(*) FILTER (WHERE follow_code='ok'), count(*) FILTER (WHERE confident) FROM loop_rounds WHERE room=@room GROUP BY first_code""",
      ),
      parameters: {'room': room},
    );
    return {for (final r in rows) r[0]: r.sublist(1)};
  }
}

Future<dynamic> cache(List<String> cmd) async {
  final conn = RedisConnection();
  try {
    final host = env('REDIS_HOST', '127.0.0.1'),
        port = int.parse(env('REDIS_PORT', '6379'));
    final c =
        await (env('REDIS_TLS', 'true') == 'true'
                ? conn.connectSecure(host, port)
                : conn.connect(host, port))
            .timeout(Duration(seconds: 2));
    if (env('REDIS_PASSWORD').isNotEmpty)
      await c.send_object([
        'AUTH',
        if (env('REDIS_USER').isNotEmpty) env('REDIS_USER'),
        env('REDIS_PASSWORD'),
      ]);
    return await c.send_object(cmd).timeout(Duration(seconds: 2));
  } finally {
    try {
      await conn.close();
    } catch (_) {}
  }
}
