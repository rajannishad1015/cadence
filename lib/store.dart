import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

typedef D = Map<String, dynamic>;
const bridge = MethodChannel('cadence/device');
const defaults = <String, dynamic>{
  'weather': 'auto',
  'quality': 'auto',
  'island': true,
  'backgroundAudio': true,
  'planStart': 0,
  'planEnd': 1440,
  'soundFollow': true,
  'palette': 'classic',
  'focusMinutes': 25,
  'shortBreakMinutes': 5,
  'longBreakMinutes': 15,
  'longBreakInterval': 4,
  'dailyGoalMinutes': 150,
  'autoStartBreaks': false,
  'autoStartFocus': false,
  'autoAdvanceTasks': true,
  'theme': 'light',
  'dynamicTheme': true,
  'localDayCycle': true,
  'livingLake': true,
  'haptics': true,
  'deepFocus': false,
  'scene': 'lake',
  'dial': 'classic',
  'hue': -1.0,
  'opacity': .5,
  'desktopNotifications': false,
  'activePreset': 'classic',
  'chimeSound': 'bell',
  'chimeVolume': 0.7,
  'ambientSound': 'none',
  'ambientVolume': 0.45,
};
const scenes = {
  'lake': 'Lake',
  'garden': 'Japanese Garden',
  'snow': 'Snow Mountains',
  'ocean': 'Ocean',
  'space': 'Space',
  'aurora': 'Northern Lights',
  'lantern': 'Lantern Garden',
};
const unlocks = {'aurora': 100, 'lantern': 250};
const streakBonuses = {3: 15, 7: 35, 14: 70, 30: 150};

class Progress {
  final totals = <String, int>{}, counts = <String, int>{};
  final completedMinutes = <String, int>{},
      weekCounts = <String, int>{},
      weekDays = <String, int>{};
  int plants = 0;
  int xp = 0, longest = 0, bestMinutes = 0, bestWeek = 0, bestWeekDays = 0;
  bool earned(String key) => switch (key) {
    'mint' => bestMinutes >= 45,
    'iris' => bestWeekDays >= 5,
    _ => key == 'classic',
  };
  Progress(Iterable<D> rows) {
    for (final s in rows) {
      if (!work(s)) continue;
      final String key = s['dateKey'];
      final m = (s['durationMinutes'] as num).round();
      totals[key] = (totals[key] ?? 0) + m;
      if (s['status'] == 'completed') {
        plants++;
        counts[key] = (counts[key] ?? 0) + 1;
        completedMinutes[key] = (completedMinutes[key] ?? 0) + m;
        xp += 10 + m;
        if (counts[key] == 2) xp += 15;
      }
    }
    DateTime? prev;
    int run = 0;
    for (final key in counts.keys.toList()..sort()) {
      final d = DateTime.parse(key);
      final monday = day(offset(d, 1 - d.weekday));
      final n = completedMinutes[key]!;
      bestMinutes = max(bestMinutes, n);
      if (n >= 45) xp += 20;
      weekCounts[monday] = (weekCounts[monday] ?? 0) + counts[key]!;
      weekDays[monday] = (weekDays[monday] ?? 0) + 1;
      run = prev != null && offset(prev, 1) == d ? run + 1 : 1;
      longest = max(longest, run);
      prev = d;
    }
    for (final week in weekCounts.keys) {
      final total = weekCounts[week]!, active = weekDays[week]!;
      bestWeek = max(bestWeek, total);
      bestWeekDays = max(bestWeekDays, active);
      if (total >= 8) xp += 40;
      if (active >= 5) xp += 55;
    }
    for (final e in streakBonuses.entries) {
      if (longest >= e.key) xp += e.value;
    }
  }
  int get level => xp ~/ 100 + 1;
  int active(DateTime today) {
    final start = counts.containsKey(day(today)) ? 0 : 1;
    int k = start;
    while (counts.containsKey(day(offset(today, -k)))) {
      k++;
    }
    return k - start;
  }
}

const dialOptions = {
  'classic': 'Classic',
  'orbit': 'Orbit',
  'dots': 'Pearl',
  'simple': 'Minimal',
};
// Gains for the existing device-side synthesizer. The user's mix stays
// separate so turning off Follow wallpaper restores the previous blend.
const soundscapes = <String, Map<String, double>>{
  'lake': {'softRain': .24, 'forest': .25, 'ocean': .16},
  'garden': {'forest': .64, 'softRain': .15},
  'snow': {'fire': .52, 'brownNoise': .20},
  'ocean': {'ocean': .78, 'softRain': .09},
  'space': {'brownNoise': .30, 'binaural': .18},
  'aurora': {'brownNoise': .22, 'softRain': .14, 'binaural': .11},
  'lantern': {'forest': .32, 'fire': .48, 'softRain': .13},
};
const silent = <String, dynamic>{
  'brownNoise': 0.0,
  'softRain': 0.0,
  'fire': 0.0,
  'ocean': 0.0,
  'forest': 0.0,
  'thunder': 0.0,
  'master': .72,
  'binaural': 0.0,
  'mechanicalTick': false,
  'tickVolume': 0.35,
};
const modes = {
  'focus': 'Focus',
  'shortBreak': 'Short break',
  'longBreak': 'Long break',
  'flow': 'Flowmodoro',
};
int _lastId = 0;
String uid() {
  _lastId = max(_lastId + 1, DateTime.now().microsecondsSinceEpoch);
  return _lastId.toString();
}

String iso() => DateTime.now().toUtc().toIso8601String();
int get now => DateTime.now().millisecondsSinceEpoch;
final _dayFormat = DateFormat('yyyy-MM-dd');
String day(DateTime dt) => _dayFormat.format(dt);
DateTime offset(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
String mins(num m) => m.round() < 60
    ? '${m.round()}m'
    : '${m.round() ~/ 60}h${m.round() % 60 == 0 ? '' : ' ${m.round() % 60}m'}';
String clock(int s) =>
    '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
bool work(D s) => s['mode'] == 'focus' || s['mode'] == 'flow';
int minutes(Iterable<D> ss) =>
    ss.fold(0, (sum, s) => sum + (s['durationMinutes'] as num).round());
List<D> rows(dynamic input) => (input as List).cast<D>().toList();
String title(D t) => t['title'] ?? t['taskTitle'] ?? 'Focus session';

String _encodeWorkspace(D document) => jsonEncode(document);

class Store extends ChangeNotifier {
  List<D> projects = [], tasks = [], sessions = [];
  D settings = {
    ...defaults,
    'ambientMix': {...silent},
  };
  String? active;
  String mode = 'focus';
  int remaining = 1500, cycles = 0, elapsed = 0;
  int? deadline, flowStart;
  String? started;
  int flowBase = 0;
  bool get running => deadline != null || flowStart != null;
  bool get focus => mode == 'focus' || mode == 'flow';
  bool get flow => mode == 'flow';
  int duration(String m) => m == 'flow' ? 0 : settings['${m}Minutes'] * 60;
  D get mix => settings['ambientMix'];
  bool get follow => settings['soundFollow'] == true;
  D get outputMix => follow
      ? <String, dynamic>{
          ...silent,
          ...soundscapes[scene]!,
          'master': mix['master'],
        }
      : mix;
  void editBlend() {
    if (!follow) return;
    final current = outputMix;
    settings['soundFollow'] = false;
    mix.addAll(current);
  }

  D? get task => tasks.where((t) => t['id'] == active).firstOrNull;
  String project(dynamic id) =>
      projects.where((p) => p['id'] == id).firstOrNull?['name'] ?? 'General';
  bool blocked(D t) {
    final deps = t['dependsOn'] as List?;
    if (deps == null || deps.isEmpty) return false;
    return tasks.any((p) => p['completed'] != true && deps.contains(p['id']));
  }

  bool get inSession => focus && started != null;
  bool available(D t) =>
      t['completed'] != true && !blocked(t) && !archived(t['projectId']);
  bool archived(dynamic id) =>
      projects.any((p) => p['id'] == id && p['archived'] == true);
  // A task cycle is always derived from a completed work entry with a matching ID.
  void _recount() {
    _progress = null;
    final counts = <String, int>{};
    for (final s in sessions) {
      final id = s['taskId'];
      if (id is String && work(s) && s['status'] == 'completed') {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }
    for (final t in tasks) {
      t['completedPomodoros'] = counts[t['id']] ?? 0;
    }
  }

  void removeProject(D project) {
    if (!projects.remove(project)) return;
    for (final item in tasks.followedBy(sessions)) {
      if (item['projectId'] == project['id']) item['projectId'] = 'general';
    }
    changed();
  }

  void removeTask(D deleted) {
    if (!tasks.remove(deleted)) return;
    for (final item in tasks) {
      item['dependsOn']?.remove(deleted['id']);
    }
    for (final item in sessions) {
      if (item['taskId'] == deleted['id']) item.remove('taskId');
    }
    if (active == deleted['id']) {
      active = null;
      if (!inSession) nextTask();
    }
    changed();
  }

  void removeSession(D entry) {
    if (!sessions.remove(entry)) return;
    _recount();
    changed();
  }

  void saveSession(D? existing, D entry) {
    if (existing == null) {
      sessions.insert(0, entry);
    } else {
      if (!sessions.contains(existing)) return;
      existing
        ..clear()
        ..addAll(entry);
    }
    _recount();
    changed(sync: true);
  }

  List<D> get history => sessions.where(work).toList();
  List<D> forDay(DateTime dt) {
    final key = day(dt);
    return history.where((s) => s['dateKey'] == key).toList()
      ..sort((a, b) => a['startedAt'].compareTo(b['startedAt']));
  }

  int get streak => progress.active(DateTime.now());

  Progress? _progress;
  int _historyLength = -1;
  // In-place edits also invalidate through _recount().
  Progress get progress {
    if (_historyLength != sessions.length) {
      _historyLength = sessions.length;
      _progress = null;
    }
    return _progress ??= Progress(sessions);
  }

  String get scene {
    final String key = settings['scene'];
    final need = unlocks[key];
    return need == null || progress.xp >= need ? key : 'lake';
  }

  int _lastImpact = 0;
  void haptic({bool firm = false}) {
    if (!foreground ||
        settings['haptics'] != true ||
        (now - _lastImpact).abs() < 65)
      return;
    _lastImpact = now;
    if (firm) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void rewardBuzz() {
    if (!foreground || settings['haptics'] != true) return;
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 115), () {
      if (!_disposed) haptic(firm: true);
    });
  }

  bool _disposed = false, _listening = false;
  int remoteRevision = 0;
  bool requestingExpiry = false;
  String? _lastClock;
  File? file;
  String? warning;
  Future<void> writes = Future.value();
  Timer? pulse;
  final seconds = ValueNotifier<int>(0);
  void Function(D)? reflect;
  VoidCallback? wallClockChanged;
  bool foreground = true,
      saver = false,
      guardEnabled = false,
      guardAvailable = false;
  List<String> guarded = [];
  void Function(String)? alert;
  Future<void> deviceInfo() async {
    if (file == null) return;
    try {
      final power = await bridge.invokeMethod<bool>('power') ?? false;
      final state = await bridge.invokeMapMethod<String, dynamic>('guardState');
      if (_disposed || state == null) return;
      saver = power;
      guardEnabled = state['enabled'] == true;
      guardAvailable = state['access'] == true;
      guarded = List<String>.from(state['apps']);
      notifyListeners();
    } on PlatformException {
      alert?.call('Could not read Android settings.');
    }
  }

  Future<void> guard(bool enable, List<String> ids) async {
    try {
      await bridge.invokeMethod('guardSave', {'enabled': enable, 'apps': ids});
      await deviceInfo();
    } on PlatformException {
      alert?.call('Could not update Strict Focus.');
    }
  }

  D get data => {
    'tasks': tasks,
    'projects': projects,
    'sessions': sessions,
    'activeTaskId': active,
    'settings': settings,
  };
  D get snapshot => {
    'mode': mode,
    'cycles': cycles,
    'remaining': remaining,
    'started': started,
    'deadline': deadline,
    'flowBase': flowBase,
    'flowStart': flowStart,
  };
  static void _repairLinks(List<D> ts, List<D> ps, List<D> ss) {
    Set<String> ids(List<D> rows) {
      final keys = <String>{};
      for (final row in rows) {
        final id = row['id'];
        if (id is! String || id.isEmpty || !keys.add(id)) {
          throw const FormatException('Invalid or duplicate ID');
        }
      }
      return keys;
    }

    final taskIds = ids(ts), projectIds = ids(ps)..add('general');
    for (final t in ts) {
      t['dependsOn'] = (t['dependsOn'] as List? ?? [])
          .whereType<String>()
          .where((id) => id != t['id'] && taskIds.contains(id))
          .toSet()
          .toList();
      t['tags'] = (t['tags'] as List? ?? [])
          .whereType<String>()
          .toSet()
          .toList();
      final steps = rows(t['subtasks'] ?? []);
      for (final step in steps) {
        if (step['title'] is! String ||
            step['completed'] != null && step['completed'] is! bool) {
          throw const FormatException('Invalid checklist');
        }
        step['completed'] ??= false;
        step['id'] ??= uid();
      }
      t['subtasks'] = steps;
      if (!['high', 'medium', 'low'].contains(t['priority']))
        t['priority'] = 'medium';
    }
    // Reject cycles before replacing a working workspace.
    final waiting = <String, int>{}, dependents = <String, List<String>>{};
    for (final t in ts) {
      final deps = t['dependsOn'] as List;
      waiting[t['id']] = deps.length;
      for (final id in deps) {
        (dependents[id] ??= []).add(t['id']);
      }
    }
    final free = waiting.keys.where((id) => waiting[id] == 0).toList();
    while (free.isNotEmpty) {
      for (final id in dependents[free.removeLast()] ?? const <String>[]) {
        if ((waiting[id] = waiting[id]! - 1) == 0) free.add(id);
      }
    }
    if (waiting.values.any((v) => v != 0))
      throw const FormatException('Circular task dependency');
    for (final s in ss) {
      s['id'] ??= uid();
      if (!taskIds.contains(s['taskId'])) s.remove('taskId');
      if (s['focusRating'] != null &&
              (s['focusRating'] is! num ||
                  s['focusRating'] < 1 ||
                  s['focusRating'] > 5) ||
          s['durationMinutes'] < 0 ||
          s['note'] != null && s['note'] is! String ||
          s['interruptionTag'] != null && s['interruptionTag'] is! String) {
        throw const FormatException('Invalid session');
      }
      s['durationMinutes'] = (s['durationMinutes'] as num).round();
      if (s['focusRating'] is num)
        s['focusRating'] = (s['focusRating'] as num).round();
      if (s['status'] == null && work(s)) s['status'] = 'completed';
    }
    ids(ss);
    for (final row in ts.followedBy(ss)) {
      if (!projectIds.contains(row['projectId'])) row['projectId'] = 'general';
    }
  }

  void restore(D src, [D? timer]) {
    final ts = rows(src['tasks']),
        ps = rows(src['projects']),
        ss = rows(src['sessions']);
    final cfg = <String, dynamic>{...defaults, ...?src['settings'] as D?};
    // Turn on the new clock schedule once when opening a pre-v10 workspace.
    if (src['settings']?['localDayCycle'] != true) {
      cfg['dynamicTheme'] = true;
      cfg['localDayCycle'] = true;
    }
    cfg['ambientMix'] = {...silent, ...?cfg['ambientMix'] as D?};
    if (![
      'auto',
      'clear',
      'rain',
      'storm',
      'fog',
      'snow',
      'clouds',
    ].contains(cfg['weather']))
      cfg['weather'] = 'auto';
    if (!['auto', 'full', 'save'].contains(cfg['quality']))
      cfg['quality'] = 'auto';
    if (!scenes.containsKey(cfg['scene'])) cfg['scene'] = 'lake';
    if (!dialOptions.containsKey(cfg['dial'])) cfg['dial'] = 'classic';
    for (final key in ['hue', 'opacity']) {
      if (cfg[key] is! num) cfg[key] = defaults[key];
    }
    if (cfg['planStart'] is! int ||
        cfg['planEnd'] is! int ||
        cfg['planStart'] < 0 ||
        cfg['planEnd'] > 1440 ||
        cfg['planStart'] >= cfg['planEnd']) {
      cfg['planStart'] = 0;
      cfg['planEnd'] = 1440;
    }
    if (!['classic', 'mint', 'iris'].contains(cfg['palette']))
      cfg['palette'] = 'classic';
    cfg['hue'] = (cfg['hue'] as num).clamp(-1, 359).toDouble();
    cfg['opacity'] = (cfg['opacity'] as num).clamp(0, 1).toDouble();
    if (cfg['chimeVolume'] is num)
      cfg['chimeVolume'] = (cfg['chimeVolume'] as num).clamp(0, 1);
    if (ts.any(
          (t) =>
              t['completed'] != null && t['completed'] is! bool ||
              t['estimatedPomodoros'] != null &&
                  t['estimatedPomodoros'] is! int ||
              t['completedPomodoros'] != null &&
                  t['completedPomodoros'] is! int ||
              t['notes'] != null && t['notes'] is! String,
        ) ||
        ps.any(
          (p) =>
              p['archived'] != null && p['archived'] is! bool ||
              p['weeklyTargetMinutes'] != null &&
                  p['weeklyTargetMinutes'] is! num,
        ) ||
        ss.any(
          (s) =>
              s['taskTitle'] is! String ||
              s['dateKey'] is! String ||
              DateTime.tryParse(s['dateKey']) == null,
        )) {
      throw const FormatException('Invalid Cadence rows');
    }
    for (final p in ps) {
      p['archived'] ??= false;
      p['weeklyTargetMinutes'] = (p['weeklyTargetMinutes'] as num? ?? 300)
          .round();
    }
    for (final k in silent.keys) {
      if (silent[k] is num && cfg['ambientMix'][k] is! num ||
          silent[k] is bool && cfg['ambientMix'][k] is! bool)
        cfg['ambientMix'][k] = silent[k];
    }
    if (ts.any(
          (t) =>
              t['id'] is! String ||
              t['title'] is! String ||
              (t['subtasks'] ?? []) is! List ||
              (t['dependsOn'] ?? []) is! List ||
              (t['tags'] ?? []) is! List,
        ) ||
        ps.any((p) => p['name'] is! String || p['id'] is! String) ||
        ss.any(
          (s) =>
              s['durationMinutes'] is! num ||
              DateTime.tryParse(s['startedAt'] ?? '') == null ||
              DateTime.tryParse(s['endedAt'] ?? '') == null ||
              s['dateKey'] is! String,
        ) ||
        defaults.entries.any(
          (e) =>
              e.value is bool && cfg[e.key] is! bool ||
              e.value is int && cfg[e.key] is! int,
        ) ||
        !['bell', 'marimba', 'chime'].contains(cfg['chimeSound']) ||
        cfg['chimeVolume'] is! num)
      throw const FormatException('Invalid Cadence backup');
    if (src['settings']?['soundFollow'] == null) {
      final saved = cfg['ambientMix'] as D;
      if (saved.keys.any(
        (key) =>
            key != 'master' &&
            saved[key] is num &&
            saved[key] > 0 &&
            (key != 'tickVolume' || saved['mechanicalTick'] == true),
      ))
        cfg['soundFollow'] = false;
    }
    for (final key in [
      'focusMinutes',
      'shortBreakMinutes',
      'longBreakMinutes',
      'dailyGoalMinutes',
      'longBreakInterval',
    ]) {
      if (cfg[key] < 1 || cfg[key] > (key == 'longBreakInterval' ? 8 : 1440))
        throw const FormatException('Invalid interval');
    }
    for (final t in ts) {
      t['completedPomodoros'] ??= 0;
      t['estimatedPomodoros'] ??= 1;
      t['priority'] ??= 'medium';
      t['completed'] ??= false;
    }
    _repairLinks(ts, ps, ss);
    active = src['activeTaskId'];
    tasks = ts;
    projects = ps;
    sessions = ss;
    _recount();
    settings = cfg;
    if (task == null || timer?['started'] == null && !available(task!))
      active = null;
    mode = timer?['mode'] ?? 'focus';
    remaining = timer?['remaining'] ?? duration(mode);
    cycles = timer?['cycles'] ?? 0;
    deadline = timer?['deadline'];
    flowStart = timer?['flowStart'];
    flowBase = timer?['flowBase'] ?? 0;
    started = timer?['started'];
    elapsed = flow ? flowBase : max(0, duration(mode) - remaining);
  }

  Future<void> load() async {
    try {
      final path = await bridge.invokeMethod<String>('path');
      final target = File('$path/workspace.json');
      if (await target.exists()) {
        final d = jsonDecode(await target.readAsString());
        restore(d, d['timer']);
        remoteRevision = d['remoteRevision'] ?? 0;
        sleepEnd = d['sleepEnd'] as int?;
        mutedSession = d['mutedSession'] as String?;
        if (sleepEnd != null) armSleep();
      } else {
        final raw = await bridge.invokeMethod<String>('legacy');
        if (raw != null) {
          final list = jsonDecode(raw) as List;
          if (list.first != null)
            restore(
              jsonDecode(list.first),
              list.last == null ? null : jsonDecode(list.last),
            );
        }
      }
      file = target;
      bridge.setMethodCallHandler((call) async {
        if (call.method == 'batterySaver') {
          saver = call.arguments == true;
          notifyListeners();
        }
        if (call.method == 'playbackUnavailable' &&
            settings['backgroundAudio'] == true) {
          settings['backgroundAudio'] = false;
          changed(sync: true);
          alert?.call(
            'Background playback unavailable. Foreground sound is enabled.',
          );
        }
        if (call.method == 'localTimeChanged') wallClockChanged?.call();
        if (call.method == 'clockChanged') applyClock(call.arguments as String);
      });
      await readClock();
      await deviceInfo();
      save();
    } catch (e) {
      warning =
          'Saved data unavailable. Restore a JSON backup in Settings. Automatic saving is paused.';
    }
  }

  Future<void> import(String raw) async {
    final parsed = jsonDecode(raw) as D;
    if (parsed['activeTaskId'] != null && parsed['activeTaskId'] is! String)
      throw const FormatException('Invalid active task');
    final path = await bridge.invokeMethod<String>('path');
    restore(parsed);
    clearSleep();
    file = File('$path/workspace.json');
    warning = null;
    changed(sync: true);
    await writes;
  }

  void save() {
    if (file == null) return;
    final revision = remoteRevision;
    final target = file!;
    final document = <String, dynamic>{
      ...data,
      'timer': snapshot,
      'remoteRevision': revision,
      'sleepEnd': sleepEnd,
      'mutedSession': mutedSession,
    };
    // Copy the snapshot before any later edits. Serialize large workspaces
    // away from the UI isolate and commit files in submission order.
    final encoded = sessions.length + tasks.length >= 400
        ? compute(_encodeWorkspace, document)
        : Future.value(jsonEncode(document));
    writes = writes
        .then((_) async {
          final raw = await encoded;
          final tmp = File('${target.path}.new');
          await tmp.writeAsString(raw, flush: true);
          await tmp.rename(target.path);
          if (revision > 0 && revision > _ack) {
            await bridge.invokeMethod('clockAck', revision);
            _ack = revision;
          }
        })
        .catchError((Object e) {
          warning = 'Could not save changes. Export a backup.';
          if (!_disposed) {
            alert?.call(warning!);
            notifyListeners();
          }
        });
  }

  int _ack = 0;
  int get plants => progress.plants;

  // Android owns remote transitions even when the Flutter activity is gone.
  // Only acknowledge completion records once the workspace rename succeeded.
  Future<void> readClock() async {
    if (file == null) return;
    final raw = await bridge.invokeMethod<String>('clockRead');
    if (raw != null) applyClock(raw);
  }

  void applyClock(String raw) {
    final remote = jsonDecode(raw) as D;
    final int revision = remote['rev'] ?? 0;
    if (revision <= remoteRevision || remote['timer'] == null) return;
    final oldEnd = deadline;
    final t = remote['timer'] as D;
    remoteRevision = revision;
    if (remote.containsKey('mutedSession')) {
      mutedSession = remote['mutedSession'];
      if (sleepEnd != null && remote['sleepEnd'] == null) {
        sleep?.cancel();
        sleepEnd = null;
        sleepStatus.value = null;
        monitor = false;
      }
    }
    _progress = null;
    D? newest;
    for (final entry in remote['pending'] ?? const []) {
      if (sessions.any((s) => s['id'] == entry['id'])) continue;
      final session = entry as D;
      sessions.insert(0, session);
      if (!tasks.any((t) => t['id'] == session['taskId']))
        session.remove('taskId');
      if (!projects.any((p) => p['id'] == session['projectId']))
        session['projectId'] = 'general';
      newest = session;
    }
    if (newest != null) _recount();
    mode = t['mode'];
    cycles = t['cycles'] ?? 0;
    remaining = t['remaining'] ?? duration(mode);
    flowBase = t['flowBase'] ?? 0;
    flowStart = t['flowStart'];
    started = t['started'];
    deadline = t['deadline'];
    elapsed = flow ? flowBase : max(0, duration(mode) - remaining);
    if (oldEnd != null &&
        oldEnd == remote['finished'] &&
        foreground &&
        now - oldEnd < 4000) {
      chime();
      rewardBuzz();
    }
    _lastClock = null;
    if (active != null && !inSession && (task == null || !available(task!)))
      nextTask();
    save();
    tick();
    schedulePulse();
    audio();
    notifyListeners();
    if (newest != null) publish();
    if (newest != null && foreground) reflect?.call(newest);
  }

  void changed({bool sync = false}) {
    if (active != null && !inSession && (task == null || !available(task!)))
      nextTask();
    schedulePulse();
    if (sync || follow && (monitor || sleepEnd != null || running && focus))
      audio();
    publish();
    save();
    notifyListeners();
  }

  Future<void> publish() async {
    if (file == null) return;
    final raw = jsonEncode({
      'rev': remoteRevision,
      'timer': snapshot,
      'plants': plants,
      'sleepEnd': sleepEnd,
      'mutedSession': mutedSession,
      if (settings['backgroundAudio'] == true) 'bgMix': outputMix,
      'taskId': active,
      'title': task?['title'] ?? 'Deep Focus Block',
      'projectId': task?['projectId'] ?? 'general',
      'dark': settings['theme'] == 'dark',
      for (final key in [
        'desktopNotifications',
        'dynamicTheme',
        'autoStartBreaks',
        'autoStartFocus',
        'longBreakInterval',
        'focusMinutes',
        'shortBreakMinutes',
        'longBreakMinutes',
      ])
        key: settings[key],
    });
    if (raw == _lastClock) return;
    _lastClock = raw;
    try {
      final stale = await bridge.invokeMethod<String>('clockSave', raw);
      if (stale != null) applyClock(stale);
    } on PlatformException {
      _lastClock = null;
    }
  }

  void syncDevice() {
    publish();
    audio();
  }

  Future<void> expire(int end) async {
    if (requestingExpiry) return;
    requestingExpiry = true;
    try {
      final raw = await bridge.invokeMethod<String>('clockExpire', end);
      if (raw != null) applyClock(raw);
    } on PlatformException {
      _lastClock = null;
    } finally {
      requestingExpiry = false;
    }
    if (deadline == end && end <= now) finish();
    schedulePulse();
  }

  bool monitor = false;
  Timer? sleep;
  int? sleepEnd;
  String? mutedSession;
  final sleepStatus = ValueNotifier<int?>(null);
  bool get quiet => started != null && started == mutedSession;
  void clearSleep() {
    sleep?.cancel();
    sleepEnd = null;
    mutedSession = null;
    sleepStatus.value = null;
  }

  void armSleep() {
    sleep?.cancel();
    sleepStatus.value = sleepEnd;
    if (sleepEnd == null) return;
    sleep = Timer(Duration(milliseconds: max(0, sleepEnd! - now)), endSleep);
  }

  void endSleep() {
    sleep?.cancel();
    sleepEnd = null;
    monitor = false;
    mutedSession = focus ? started : null;
    sleepStatus.value = null;
    publish();
    audio();
    save();
    notifyListeners();
  }

  void setSleep(int minutes) {
    monitor = false;
    clearSleep();
    if (minutes > 0) {
      if (!follow &&
          !mix.entries.any(
            (e) =>
                e.key != 'master' &&
                e.value is num &&
                e.value > 0 &&
                (e.key != 'tickVolume' || mix['mechanicalTick'] == true),
          ))
        mix['softRain'] = .42;
      sleepEnd = now + minutes * 60000;
      armSleep();
    }
    publish();
    audio();
    save();
    notifyListeners();
  }

  void audio() {
    if (sleepEnd != null && now >= sleepEnd!) {
      endSleep();
      return;
    }
    final playing = sleepEnd != null || running && focus && !quiet;
    final service =
        settings['backgroundAudio'] == true && playing && file != null;
    bridge.invokeMethod(
      'sound',
      !service && foreground && (monitor || playing)
          ? outputMix
          : <String, dynamic>{},
    );
    if (service && foreground) bridge.invokeMethod('bgLevels', outputMix);
  }

  void chime() => bridge.invokeMethod('chime', {
    'tone': settings['chimeSound'],
    'volume': settings['chimeVolume'],
  });
  void pick(String? id) {
    if (inSession && id != active) return;
    active = id;
    changed();
  }

  void nextTask() {
    if (inSession) return;
    if (task == null || !available(task!)) {
      active = settings['autoAdvanceTasks']
          ? (tasks.where(available).firstOrNull?['id'])
          : null;
    }
  }

  void setMode(String m, {int? seconds}) {
    mode = m;
    deadline = flowStart = null;
    started = null;
    flowBase = elapsed = 0;
    remaining = seconds ?? duration(m);
  }

  void reset(String m) {
    setMode(m);
    changed(sync: true);
  }

  void start() {
    started ??= iso();
    if (flow) {
      flowStart = now;
    } else {
      deadline = now + remaining * 1000;
    }
  }

  void toggle() {
    if (running) {
      tick();
      if (!running || requestingExpiry) return;
      if (flow) flowBase = elapsed;
      deadline = flowStart = null;
    } else {
      start();
    }
    changed(sync: true);
  }

  void tick() {
    if (!running) return;
    if (flow) {
      final value = flowBase + max<int>(0, (now - flowStart!) ~/ 1000);
      if (elapsed == value) return;
      elapsed = value;
    } else {
      final left = ((deadline! - now) / 1000).ceil();
      if (left <= 0) {
        if (file == null) {
          finish();
        } else {
          expire(deadline!);
        }
        return;
      }
      if (remaining == left) return;
      remaining = left;
      elapsed = max(0, duration(mode) - remaining);
    }
    seconds.value++;
  }

  void finish({bool skip = false, bool early = false}) {
    final wasFocus = focus;
    final end = early || skip || flow ? now : deadline ?? now;
    final used = early || flow ? elapsed : duration(mode);
    D? session;
    if (!skip) {
      if (wasFocus) {
        final count = max(1, (used / 60).round());
        session = {
          'id': !early && !flow ? 'clock-$end' : uid(),
          'taskId': active,
          'projectId': task?['projectId'] ?? 'general',
          'taskTitle':
              task?['title'] ??
              (flow ? 'Flowmodoro Session' : 'Deep Focus Block'),
          'durationMinutes': count,
          'plannedMinutes': flow ? count : duration(mode) ~/ 60,
          'dateKey': day(DateTime.fromMillisecondsSinceEpoch(end)),
          'startedAt': started ?? iso(),
          'endedAt': DateTime.fromMillisecondsSinceEpoch(
            end,
          ).toUtc().toIso8601String(),
          'source': 'timer',
          'mode': mode,
          'status': early && !flow ? 'partial' : 'completed',
        };
        sessions.insert(0, session);
        _recount();
      }
      if (!early && foreground) {
        chime();
        rewardBuzz();
      }
      if (settings['desktopNotifications'] && !early)
        bridge.invokeMethod('finish', {'end': end, 'focus': focus});
    }
    if (flow) {
      setMode(
        'shortBreak',
        seconds: ((used ~/ 60) * .2).round().clamp(1, 45) * 60,
      );
    } else if (wasFocus) {
      cycles++;
      final long = cycles >= settings['longBreakInterval'];
      if (long) cycles = 0;
      setMode(long ? 'longBreak' : 'shortBreak');
    } else {
      setMode('focus');
    }
    if (!skip && settings[wasFocus ? 'autoStartBreaks' : 'autoStartFocus'])
      start();
    changed(sync: true);
    if (session != null) reflect?.call(session);
  }

  // Wake only at the next visible second boundary. Android handles deadlines
  // when the app is hidden, and the wall clock reconciles on resume.
  void schedulePulse() {
    pulse?.cancel();
    if (!running || !foreground || _disposed || !_listening) return;
    final ms = flow
        ? (1000 - (now - flowStart!) % 1000)
        : max(1, deadline! - now);
    final next = (ms - 1) % 1000 + 1;
    pulse = Timer(Duration(milliseconds: next + 3), () {
      tick();
      if (!requestingExpiry) schedulePulse();
    });
  }

  void listen() {
    _listening = true;
    syncDevice();
    tick();
    schedulePulse();
  }

  @override
  void dispose() {
    _disposed = true;
    sleep?.cancel();
    sleepStatus.dispose();
    pulse?.cancel();
    if (file != null) bridge.setMethodCallHandler(null);
    seconds.dispose();
    super.dispose();
  }
}
