import "package:learnloop_server/coach.dart";
import "package:learnloop_server/math.dart";
import "package:learnloop_server/store.dart";
import 'dart:convert';
import 'dart:io' show File, Directory;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod/src/generated/protocol.dart' as core;

// Only HTTP routes are exposed. No RPC endpoints or custom serialized types.
class NoRpc extends EndpointDispatch {
  @override
  void initializeEndpoints(Server server) {}
}

Future<void> main(List<String> args) async {
  final store = Store();
  await store.init();
  final pod = Serverpod(args, core.Protocol(), NoRpc());
  pod.webServer.addRoute(Api(store), '/lab');
  pod.webServer.addRoute(StaticRoute.file(File('web/index.html')), '/');
  pod.webServer.addRoute(StaticRoute.directory(Directory('web')), '/');
  await pod.start();
}

class Api extends Route {
  final Store store;
  Api(this.store) : super(methods: {Method.post});
  @override
  Future<Result> handleCall(Session session, Request request) async {
    Result reply(Map data) => Response.ok(
      body: Body.fromString(jsonEncode(data), mimeType: MimeType.json),
    );
    try {
      final raw = await request.readAsString();
      if (raw.length > 1024) return Response.notFound();
      final data = jsonDecode(raw) as Map;
      final room = data['room'] as String;
      if (!RegExp(r'^[A-Z0-9]{4,10}$').hasMatch(room))
        return Response.notFound();
      final op = data['op'];
      if (op == 'report') return reply({'rows': await store.report(room)});
      if (op == 'status')
        return reply({
          'cache': await cache(['PING']) == 'PONG',
          'ai': env('GEMINI_API_KEY').isNotEmpty,
        });
      final id = data['id'] as int;
      if (id < 0 || id >= pairs.length) return Response.notFound();
      if (op == 'start') return reply(task(id));
      final first = data['first'] as int;
      if (first < 0 || first >= 4) return Response.notFound();
      if (op == 'coach')
        return reply(await coach(id, first, data['hi'] == true));
      if (op == 'next') return reply(task(follow(id, first)));
      if (op == 'save') {
        final token = data['token'] as String, last = data['last'] as int;
        if (!RegExp(r'^[a-zA-Z0-9]{10,40}$').hasMatch(token) ||
            last < 0 ||
            last >= 4)
          return Response.notFound();
        await store.record(
          room,
          token,
          id,
          first,
          data['confident'] as bool,
          last,
        );
        return reply({'saved': true, 'recovered': first != 3 && last == 3});
      }
    } catch (_) {
      return reply({'error': 'Could not complete this request.'});
    }
    return Response.notFound();
  }
}
