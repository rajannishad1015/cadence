import 'dart:io';
import 'dart:ui' as ui;
import 'package:cadence_lake/main.dart' hide main;
import 'package:cadence_lake/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class Example extends Store {
  @override
  void listen() {}
  @override
  void audio() {}
}

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  binding.deferFirstFrame();
  final db = Example();
  final v12 = Platform.environment['V12'] == '1';
  db.settings.addAll({
    'desktopNotifications': true,
    'dynamicTheme': false,
    'autoStartBreaks': true,
    'dailyGoalMinutes': 70,
  });
  db.projects = [
    for (final e in ['Study', 'Design'].asMap().entries)
      {
        'id': '${e.key}',
        'name': e.value,
        'weeklyTargetMinutes': 300,
        'archived': false,
      },
  ];
  final names = [
    'Read chapter 1',
    'Sketch wireframes',
    'Review notes',
    'Plan the week',
  ];
  db.tasks = [
    for (int i = 0; i < 4; i++)
      {
        'id': 't$i',
        'title': names[i],
        'completed': i == 3,
        'projectId': '${i % 2}',
        'estimatedPomodoros': [3, 2, 1, 1][i],
        'completedPomodoros': i == 0 ? 1 : 0,
        'priority': 'medium',
      },
  ];
  final latest = v12 || Platform.environment['V11'] == '1';
  final today = DateTime.now();
  if (latest) {
    db.tasks[1]['dueDate'] = day(today);
    db.tasks[2]['priority'] = 'high';
    db.settings['planEnd'] = 18 * 60;
    db.settings['dynamicTheme'] = true;
    db.settings['palette'] = 'mint';
  }
  for (final e in [62, 104, 135, 87, 211, 124, 50, 25].asMap().entries) {
    final d = DateTime(
      today.year,
      today.month,
      today.day + (e.key == 7 ? 0 : e.key - 6),
      e.key == 7 ? 11 : 9,
    );
    db.sessions.add({
      'id': 's${e.key}',
      'taskTitle': names[e.key == 7 ? 2 : 0],
      'dateKey': day(d),
      'startedAt': d.toIso8601String(),
      'endedAt': d.add(Duration(minutes: e.value)).toIso8601String(),
      if (latest && e.key.isEven)
        'interruptionTag': e.key == 2 ? 'meeting' : 'message',
      'mode': 'focus',
      'status': 'completed',
      'durationMinutes': e.value,
      'projectId': '${e.key % 2}',
    });
  }
  final frame = GlobalKey(), page = GlobalKey<Lake>();
  final narrow = Platform.environment['SMALL'] == '1';
  if (narrow) db.settings['theme'] = 'dark';
  final size = narrow ? const Size(320, 640) : const Size(420, 806);
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Lake'),
      home: FittedBox(
        child: SizedBox.fromSize(
          size: size,
          child: RepaintBoundary(
            key: frame,
            child: Home(db, key: page),
          ),
        ),
      ),
    ),
  );
  await Future.delayed(const Duration(milliseconds: 650));
  for (
    int i = 0;
    i <
        (latest
            ? 9
            : narrow
            ? 9
            : 16);
    i++
  ) {
    final state = page.currentState!;
    state.tab = i == 15
        ? 4
        : i >= 8
        ? 0
        : i;
    if (i >= 9) {
      db.settings['dynamicTheme'] = true;
      state.nowLocal = DateTime(
        2026,
        12,
        29,
        [8, 14, 18, 22, 6, 19, 17][i - 9],
      );
    }
    if (latest) {
      state.nowLocal = DateTime(
        today.year,
        today.month,
        today.day,
        i == 8 ? 21 : 10,
      );
      state.tab = const [12, 13, 1, 10, 7, 9, 2, 8, 8][i];
      if (i == 7) {
        db.started = iso();
        db.remaining = 680;
        db.elapsed = 820;
      }
    }
    state.zen = !latest && i == 8;
    if (v12) {
      state.zen = false;
      db.settings['dynamicTheme'] = true;
      db.settings['quality'] = narrow ? 'save' : 'auto';
      state.nowLocal = DateTime(
        today.year,
        today.month,
        today.day,
        [9, 11, 15, 18, 21, 11, 13, 12, 10][i],
      );
      state.tab = [0, 0, 0, 0, 0, 1, 2, 4, 14][i];
      db.settings['weather'] = [
        'rain',
        'clouds',
        'fog',
        'snow',
        'storm',
        'clear',
        'clear',
        'clear',
        'clear',
      ][i];
      db.started = i >= 5 ? iso() : null;
      db.remaining = 685;
      db.active = 't0';
      state.islandOpen = i == 6;
    }
    state.reports = i == 2;
    state.refresh();
    await Future.delayed(Duration(milliseconds: v12 || i >= 9 ? 1250 : 650));
    await binding.endOfFrame;
    final layer =
        frame.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await layer.toImage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      'build/${v12
          ? (narrow ? 'small12' : 'new12')
          : latest
          ? (narrow ? 'compact11' : 'v11')
          : narrow
          ? 'night'
          : 'day'}$i.png',
    ).writeAsBytes(png!.buffer.asUint8List());
    image.dispose();
  }
  exit(0);
}
