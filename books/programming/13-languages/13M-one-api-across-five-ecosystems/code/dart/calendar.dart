import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

Never stop(int status, String reason) {
  stderr.writeln(reason);
  exit(status);
}

Future<void> main(List<String> args) async {
  if (args.length != 2) stop(64, 'Usage');
  final milliseconds = int.tryParse(args[1]);
  if (milliseconds == null || milliseconds < 1 || milliseconds > 60000) {
    stop(64, 'Usage');
  }
  final client = HttpClient();
  String body;
  try {
    body = await (() async {
      final request = await client.getUrl(Uri.parse(args[0]));
      final response = await request.close();
      if (response.statusCode != 200) stop(69, 'HttpStatus ${response.statusCode}');
      return utf8.decoder.bind(response).join();
    })().timeout(Duration(milliseconds: milliseconds));
  } on TimeoutException catch (e) {
    client.close(force: true);
    stop(75, e.runtimeType.toString());
  } catch (e) {
    stop(74, e.runtimeType.toString());
  } finally {
    client.close(force: true);
  }

  try {
    tzdata.initializeTimeZones();
    final fields = body.trimRight().split('\t');
    if (fields.length != 2) stop(65, 'InvalidCalendarRecord');
    final instant = DateTime.parse(fields[0]);
    final local = tz.TZDateTime.from(instant, tz.getLocation(fields[1]));
    String pad(int x) => x.toString().padLeft(2, '0');
    stdout.writeln('${pad(local.hour)}:${pad(local.minute)}\t${local.timeZoneOffset.inMinutes}');
  } catch (e) {
    stop(65, e.runtimeType.toString());
  }
}
