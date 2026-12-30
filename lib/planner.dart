part of 'main.dart';

String? _due(D task) {
  final v = task['dueDate'];
  if (v is! String) return null;
  final date = DateTime.tryParse(v);
  return date == null ? null : day(date);
}

String _whenDue(String? date, DateTime today) {
  if (date == null) return 'No deadline';
  if (date == day(today)) return 'Due today';
  if (date == day(offset(today, 1))) return 'Due tomorrow';
  final label = DateFormat('MMM d, y').format(DateTime.parse(date));
  return date.compareTo(day(today)) < 0 ? 'Overdue · $label' : 'Due $label';
}

String _hm(int minute) => minute == 1440 ? '24:00' : clock(minute);

class _Slot {
  final D task;
  final int start, end, cycle, rest;
  _Slot(this.task, this.start, this.end, this.cycle, this.rest);
}

// Use a local minute-of-day window. Recompute on edits and on each minute
// boundary without saving duplicated tasks or creating timer alarms.
class _Plan {
  final slots = <_Slot>[];
  final blocked = <D>[], exhausted = <D>[];
  int deferred = 0;
  final int currentMinute;
  int _afterCurrent(Store db) => currentMinute + (db.remaining / 60).ceil();
  _Plan(Store db, int start, int stop, this.currentMinute) {
    final cfg = db.settings;
    final length = cfg['focusMinutes'] as int;
    final ready = <(int, D)>[];
    for (final (i, t) in db.tasks.indexed) {
      if (t['completed'] == true || db.archived(t['projectId'])) continue;
      if (db.blocked(t)) {
        blocked.add(t);
        continue;
      }
      if (t['completedPomodoros'] >= t['estimatedPomodoros']) {
        exhausted.add(t);
        continue;
      }
      ready.add((i, t));
    }
    const rank = {'high': 0, 'medium': 1, 'low': 2};
    ready.sort((a, b) {
      final d = (_due(a.$2) ?? '9999-12-31').compareTo(
        _due(b.$2) ?? '9999-12-31',
      );
      if (d != 0) return d;
      final p = (rank[a.$2['priority']] ?? 1) - (rank[b.$2['priority']] ?? 1);
      return p != 0 ? p : a.$1.compareTo(b.$1);
    });
    final inProgress = db.started != null && db.mode == 'focus';
    int at = start, cycle = db.cycles;
    if (inProgress) {
      cycle++;
      final long = cycle >= cfg['longBreakInterval'];
      if (long) cycle = 0;
      at = max(
        at,
        _afterCurrent(db) +
            (cfg[long ? 'longBreakMinutes' : 'shortBreakMinutes'] as int),
      );
    } else if (db.started != null && !db.flow) {
      at = max(at, _afterCurrent(db));
    }

    for (final (_, t) in ready) {
      final done =
          (t['completedPomodoros'] as int) +
          (inProgress && db.active == t['id'] ? 1 : 0);
      final total = t['estimatedPomodoros'] as int;
      for (int n = done + 1; n <= total; n++) {
        if (at + length > stop) {
          deferred += total - n + 1;
          break;
        }
        cycle++;
        final long = cycle >= cfg['longBreakInterval'];
        if (long) cycle = 0;
        final rest =
            cfg[long ? 'longBreakMinutes' : 'shortBreakMinutes'] as int;
        slots.add(_Slot(t, at, at + length, n, rest));
        at += length + rest;
      }
    }
  }
}

extension Planning on Lake {
  Widget deadlineRow(BuildContext ctx, StateSetter update, D draft) {
    final key = _due(draft);
    return row(
      'Deadline',
      Icons.event_outlined,
      () async {
        final date = key == null ? DateTime.now() : DateTime.parse(key);
        final selected = await showDatePicker(
          context: ctx,
          initialDate: date,
          firstDate: DateTime(min(1970, date.year)),
          lastDate: DateTime(max(2100, date.year), 12, 31),
        );
        if (ctx.mounted && selected != null)
          update(() => draft['dueDate'] = day(selected));
      },
      detail: _whenDue(key, nowLocal),
      end: key == null
          ? null
          : icon(
              Icons.close,
              () => update(() => draft['dueDate'] = null),
              'Clear deadline',
              size: 21,
            ),
    );
  }

  Widget planner() {
    final cur = nowLocal.hour * 60 + nowLocal.minute;
    final start = max(cur, cfg['planStart'] as int);
    final stop = cfg['planEnd'] as int;
    final plan = _Plan(db, start, stop, cur);
    final slots = plan.slots;
    final focus = slots.length * (cfg['focusMinutes'] as int);
    final busy = db.started != null;
    Future<void> pick(bool from) async {
      final v = from ? (cfg['planStart'] as int) : stop % 1440;
      final result = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: v ~/ 60, minute: v % 60),
      );
      if (!mounted || result == null) return;
      final minutes = result.hour * 60 + result.minute;
      final chosen = !from && minutes == 0 ? 1440 : minutes;
      if (from ? chosen >= stop : chosen <= (cfg['planStart'] as int)) {
        message('Choose a start before the end. Midnight ends the day.');
        return;
      }
      cfg[from ? 'planStart' : 'planEnd'] = chosen;
      db.changed();
    }

    void begin(D task) {
      if (db.started != null) {
        go(0);
        return;
      }
      if (!db.tasks.contains(task) ||
          task['completed'] == true ||
          db.blocked(task))
        return;
      db.setMode('focus');
      playTask(task);
    }

    Widget window(String label, String value, VoidCallback action) => Expanded(
      child: lens(
        tap(
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10 * u),
            child: Column(
              children: [
                t(label, size: 14, color: muted),
                t(value, size: 21, weight: 720),
              ],
            ),
          ),
          action,
        ),
      ),
    );
    return book([
      top('Planner', [icon(Icons.add, () => editTask(), 'New task')]),
      block(DateFormat('EEEE, MMM d').format(nowLocal), [
        Row(
          children: [
            window(
              'From',
              cfg['planStart'] == 0 ? 'Now' : _hm(cfg['planStart']),
              () => pick(true),
            ),
            gap(10),
            window('Until', _hm(stop), () => pick(false)),
            icon(Icons.restart_alt, () {
              cfg['planStart'] = 0;
              cfg['planEnd'] = 1440;
              db.changed();
            }, 'Use rest of today'),
          ],
        ),
        gap(14),
        t('${mins(focus)} of focus', size: 26, weight: 720),
        gap(5),
        t(
          slots.isEmpty
              ? stop <= cur
                    ? 'Today’s window has ended. Choose a later end time.'
                    : plan.deferred > 0
                    ? 'No full focus block fits yet.'
                    : 'No remaining tasks are ready to schedule.'
              : '${slots.length} blocks · ${mins(slots.last.end - slots.first.start - focus)} of breaks · Finish at ${_hm(slots.last.end)}',
          size: 16,
          lines: null,
          color: muted,
        ),
        gap(10),
        meter(focus, max(1, stop - start)),
        gap(10),
        t(
          'Earliest deadline first, then priority and task order. The plan adjusts as time passes. Your availability repeats daily.',
          size: 15,
          lines: null,
          color: muted,
        ),
      ]),
      if (busy)
        block('Session in progress', [
          t(
            'This plan is an estimate. Finish or reset the current timer before starting another block.',
            size: 16,
            lines: null,
          ),
          gap(8),
          pill('Return to timer', () => go(0)),
        ]),
      if (slots.isNotEmpty)
        block('Today’s plan', [
          for (final (i, s) in slots.indexed) ...[
            if (i != 0) ...[
              gap(4),
              t(
                '${slots[i - 1].rest} min break',
                size: 14,
                color: muted,
                align: TextAlign.center,
              ),
              gap(4),
            ],
            tap(
              Padding(
                padding: EdgeInsets.symmetric(vertical: 8 * u),
                child: Row(
                  children: [
                    SizedBox(
                      width: 64 * u,
                      child: Column(
                        children: [
                          t(_hm(s.start), weight: 740, size: 17),
                          t(_hm(s.end), color: muted, size: 15),
                        ],
                      ),
                    ),
                    gap(7),
                    Container(
                      height: 53 * u,
                      width: 4 * u,
                      decoration: BoxDecoration(
                        color: projectColor(s.task['projectId']),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    gap(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          t(title(s.task), weight: 710, lines: 2),
                          t(
                            'Cycle ${s.cycle}/${s.task['estimatedPomodoros']} · ${priorities[s.task['priority']] ?? 'Medium'}',
                            size: 15,
                            color: muted,
                          ),
                          if (_due(s.task) != null)
                            t(
                              _whenDue(_due(s.task), nowLocal),
                              size: 14,
                              color: accent,
                            ),
                        ],
                      ),
                    ),
                    icon(
                      Icons.play_circle_fill_rounded,
                      busy ? null : () => begin(s.task),
                      'Start now',
                      size: 31,
                    ),
                  ],
                ),
              ),
              () => editTask(s.task),
            ),
          ],
          if (!busy) ...[
            gap(9),
            pill(
              'Start first block now',
              () => begin(slots.first.task),
              symbol: Icons.play_arrow,
            ),
          ],
        ]),
      if (plan.deferred > 0 ||
          plan.blocked.isNotEmpty ||
          plan.exhausted.isNotEmpty)
        block('Outside the plan', [
          if (plan.deferred > 0)
            t(
              '${plan.deferred} cycles need more time. Extend your window or adjust the estimates in Tasks.',
              lines: null,
              size: 16,
            ),
          for (final task in plan.blocked)
            row(
              title(task),
              Icons.lock_outline,
              () => editTask(task),
              detail: 'Waiting for a prerequisite',
            ),
          for (final task in plan.exhausted)
            row(
              title(task),
              Icons.task_alt,
              () => editTask(task),
              detail: 'Estimate reached · Review task',
            ),
        ]),
      if (slots.isEmpty)
        inset(pill('Add a task', () => editTask(), symbol: Icons.add)),
      inset(row('All tasks', Icons.checklist_rounded, () => go(1))),
    ]);
  }
}
