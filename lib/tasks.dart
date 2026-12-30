part of 'main.dart';

const priorities = {'high': 'High', 'medium': 'Medium', 'low': 'Low'};

extension TaskScreens on Lake {
  Widget taskPage() {
    final set = db.tasks.where(
      (x) =>
          (filter == '' || filter == x['projectId']) &&
          (priority == '' || priority == x['priority']),
    );
    final todo = set.where((t) => !t['completed']).toList(),
        done = set.where((t) => t['completed']).toList();
    final ready = todo.where(db.available);
    final play = ready.contains(db.task) ? db.task : ready.firstOrNull;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              top('Tasks', [
                icon(Icons.tune, filters, 'Filter tasks'),
                icon(Icons.add, () => editTask(), 'New task'),
              ]),
              art('tasks', min(122 * u, h * .16)),
              inset(
                row(
                  'Smart Focus Planner',
                  Icons.event_note_rounded,
                  () => go(12),
                  detail: 'Plan today around deadlines',
                ),
              ),
              panel(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 49 * u,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          heading('Up next'),
                          t(
                            '${todo.length} ${todo.length == 1 ? 'task' : 'tasks'}',
                          ),
                        ],
                      ),
                    ),
                    line(),
                    for (final task in todo) ...[
                      taskRow(task, task == play),
                      line(),
                    ],
                    if (todo.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 30 * u),
                        child: tap(
                          t(
                            filter + priority != ''
                                ? 'Clear filters'
                                : done.isEmpty
                                ? 'Add your first task to begin.'
                                : 'All caught up.',
                            align: TextAlign.center,
                            color: muted,
                          ),
                          () {
                            filter = priority = '';
                            refresh();
                          },
                        ),
                      ),
                    if (done.isNotEmpty) ...[
                      tap(
                        SizedBox(
                          height: 48 * u,
                          child: Row(
                            children: [
                              t('Completed', size: 22, weight: 740),
                              gap(10),
                              Icon(
                                expanded
                                    ? Icons.keyboard_arrow_down
                                    : Icons.chevron_right,
                                color: text,
                              ),
                            ],
                          ),
                        ),
                        () {
                          expanded = !expanded;
                          refresh();
                        },
                      ),
                      if (expanded)
                        for (final task in done) taskRow(task, false),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24 * u, 10 * u, 24 * u, 8 * u),
          child: pill('Add task', () => editTask(), symbol: Icons.add),
        ),
      ],
    );
  }

  void playTask(D task) {
    if (!db.available(task)) return;
    if (db.started != null && (!db.focus || db.active != task['id'])) {
      message('Finish or reset the current timer first.');
      return;
    }
    db.active = task['id'];
    if (!db.running) {
      if (!db.focus) db.setMode('focus');
      db.start();
    }
    tab = 0;
    zen = true;
    db.changed(sync: true);
  }

  Widget taskRow(D task, bool play) {
    final bool done = task['completed'], locked = db.blocked(task);
    final total = task['estimatedPomodoros'] as int;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: (done ? 44 : 81) * u),
      child: Row(
        children: [
          tap(
            SizedBox(
              width: 44 * u,
              height: 44,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Icon(
                  done
                      ? Icons.check_circle_outline
                      : locked
                      ? Icons.lock_outline
                      : Icons.circle_outlined,
                  size: 33 * u,
                  color: done ? muted : text,
                ),
              ),
            ),
            () {
              if (locked && !done) {
                message('Complete the prerequisite first.');
                return;
              }
              task['completed'] = !done;
              if (db.task == task || db.task == null) db.nextTask();
              db.haptic();
              db.changed();
            },
            label: done ? 'Reopen' : 'Complete',
          ),
          Expanded(
            child: tap(
              Padding(
                padding: EdgeInsets.symmetric(vertical: 9 * u),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title(task),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          style(
                            done ? 20 : 22,
                            weight: done ? 500 : 750,
                            color: done ? text.withValues(alpha: .68) : text,
                          ).copyWith(
                            decoration: done
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: text,
                          ),
                    ),
                    if (!done) ...[
                      gap(2),
                      t(
                        "${db.project(task['projectId'])} · ${task['completedPomodoros']}/$total ${total == 1 ? 'cycle' : 'cycles'}",
                        size: 17.5,
                      ),
                      if (_due(task) != null)
                        t(
                          _whenDue(_due(task), nowLocal),
                          size: 15,
                          color: accent,
                        ),
                    ],
                  ],
                ),
              ),
              () => editTask(task),
            ),
          ),
          if (!done) ...[
            SizedBox(
              width: 64 * u,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8 * u,
                runSpacing: 5 * u,
                children: [
                  for (int i = 0; i < min(12, total); i++)
                    dot(i < task['completedPomodoros'] ? accent : edge),
                ],
              ),
            ),
            gap(14),
            SizedBox.square(
              dimension: 44 * u,
              child: play
                  ? IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: primary,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => playTask(task),
                      icon: Icon(
                        Icons.play_arrow_rounded,
                        color: page,
                        size: 26 * u,
                      ),
                    )
                  : null,
            ),
          ],
        ],
      ),
    );
  }

  void filters() {
    String project = filter, level = priority;
    sheet(
      'Filter tasks',
      (c, update) => Column(
        children: [
          select('Project', project, {
            '': 'All projects',
            ...projectNames,
          }, (v) => project = v),
          select('Priority', level, {
            '': 'Any priority',
            ...priorities,
          }, (v) => level = v),
          gap(12),
          pill('Show tasks', () {
            filter = project;
            priority = level;
            refresh();
            Navigator.pop(c);
          }),
          TextButton(
            onPressed: () {
              filter = priority = '';
              refresh();
              Navigator.pop(c);
            },
            child: t('Clear filters'),
          ),
        ],
      ),
    );
  }

  void editTask([D? task, String? projectId]) {
    final draft = <String, dynamic>{
      'id': uid(),
      'createdAt': iso(),
      'title': '',
      'projectId': projectId ?? (filter == '' ? 'general' : filter),
      'priority': priority == '' ? 'medium' : priority,
      'estimatedPomodoros': 2,
      'completedPomodoros': 0,
      'completed': false,
      ...?task,
    };
    final subs = [for (final s in draft['subtasks'] ?? []) D.from(s)];
    final deps = List<String>.from(draft['dependsOn'] ?? []);
    final fields = GlobalKey<FormState>();
    String step = '', error = '';
    int stepKey = 0;
    bool saved = false;
    if (task == null && db.archived(draft['projectId']))
      draft['projectId'] = 'general';
    bool selectable() =>
        db.available({...draft, 'dependsOn': deps}) &&
        (!db.inSession || db.active == draft['id']);
    // Walk reverse edges once. A dependent cannot also be a prerequisite.
    final children = <String, List<String>>{};
    for (final item in db.tasks) {
      for (final id in item['dependsOn'] ?? const <String>[]) {
        (children[id] ??= []).add(item['id']);
      }
    }
    final excluded = <String>{}, pending = <String>[draft['id']];
    while (pending.isNotEmpty) {
      final id = pending.removeLast();
      if (excluded.add(id)) pending.addAll(children[id] ?? const <String>[]);
    }
    final choices = db.tasks
        .where((item) => !excluded.contains(item['id']))
        .toList();
    bool save(StateSetter update) {
      if (saved) return false;
      if (draft['title'].trim().isEmpty ||
          draft['estimatedPomodoros'] < 1 ||
          draft['estimatedPomodoros'] > 12) {
        update(() => error = 'Enter a title and 1–12 cycles.');
        return false;
      }
      for (final item in subs) {
        item['title'] = title(item).trim();
        if (item['title'].isEmpty) {
          update(() => error = 'Name the empty checklist step or remove it.');
          return false;
        }
      }
      saved = true;
      if (step.trim().isNotEmpty)
        subs.add({'id': uid(), 'title': step.trim(), 'completed': false});
      if (task != null)
        draft['completedPomodoros'] = task['completedPomodoros'];
      draft['title'] = draft['title'].trim();
      draft['dependsOn'] = deps;
      draft['subtasks'] = subs;
      if (task == null) {
        db.tasks.insert(0, draft);
        filter = priority = '';
      } else {
        task.addAll(draft);
      }
      if (!db.inSession && db.task == null && db.available(draft))
        db.active = draft['id'];
      if (db.task != null && db.blocked(db.task!)) db.nextTask();
      db.changed();
      return true;
    }

    sheet(task == null ? 'Add task' : 'Task details', (c, update) {
      final idx = db.tasks.indexOf(task ?? {});
      void move(int delta) {
        db.tasks.removeAt(idx);
        db.tasks.insert(idx + delta, task!);
        db.changed();
        update(() {});
      }

      return Form(
        key: fields,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            field(
              'Task name',
              (v) => draft['title'] = v,
              initial: draft['title'],
              autofocus: task == null,
            ),
            if (task != null && !task['completed']) ...[
              row(
                'Focus on task',
                Icons.play_arrow_outlined,
                !selectable()
                    ? null
                    : () {
                        if (save(update)) {
                          Navigator.pop(c);
                          playTask(task);
                        }
                      },
              ),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: !selectable()
                          ? null
                          : () {
                              if (save(update)) {
                                db.pick(task['id']);
                                Navigator.pop(c);
                              }
                            },
                      child: t(db.task == task ? 'Selected' : 'Select task'),
                    ),
                  ),
                  icon(
                    Icons.arrow_upward,
                    idx > 0 ? () => move(-1) : null,
                    'Move up',
                  ),
                  icon(
                    Icons.arrow_downward,
                    idx < db.tasks.length - 1 ? () => move(1) : null,
                    'Move down',
                  ),
                ],
              ),
            ],
            select(
              'Project',
              draft['projectId'],
              writableProjects(task?['projectId']),
              (v) => update(() => draft['projectId'] = v),
            ),
            Row(
              children: [
                Expanded(
                  child: field(
                    'Est. cycles',
                    (v) => draft['estimatedPomodoros'] = int.tryParse(v) ?? 0,
                    initial: "${draft['estimatedPomodoros']}",
                    number: true,
                  ),
                ),
                gap(10),
                Expanded(
                  child: select(
                    'Priority',
                    draft['priority'],
                    priorities,
                    (v) => draft['priority'] = v,
                  ),
                ),
              ],
            ),
            deadlineRow(c, update, draft),
            if (choices.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: t('Depends on · ${deps.length}'),
                children: [
                  for (final x in choices)
                    CheckboxListTile(
                      title: t(title(x)),
                      value: deps.contains(x['id']),
                      onChanged: (v) => update(() {
                        if (v == true) {
                          deps.add(x['id']);
                        } else {
                          deps.remove(x['id']);
                        }
                      }),
                    ),
                ],
              ),
            field(
              'Tags, comma separated',
              (v) => draft['tags'] = v
                  .split(',')
                  .map((a) => a.trim())
                  .where((a) => a.isNotEmpty)
                  .toSet()
                  .toList(),
              initial: (draft['tags'] ?? []).join(', '),
            ),
            NotePad(draft),
            for (final s in subs)
              Row(
                key: ObjectKey(s),
                children: [
                  Checkbox(
                    value: s['completed'],
                    onChanged: (v) => update(() => s['completed'] = v),
                  ),
                  Expanded(
                    child: field(
                      'Step',
                      (v) => s['title'] = v,
                      initial: title(s),
                    ),
                  ),
                  icon(
                    Icons.close,
                    () => update(() => subs.remove(s)),
                    'Delete step',
                  ),
                ],
              ),
            Row(
              children: [
                Expanded(
                  child: KeyedSubtree(
                    key: ValueKey(stepKey),
                    child: field('Checklist step', (v) => step = v),
                  ),
                ),
                icon(Icons.add, () {
                  if (step.trim().isNotEmpty)
                    update(() {
                      subs.add({
                        'id': uid(),
                        'title': step.trim(),
                        'completed': false,
                      });
                      stepKey++;
                      step = '';
                    });
                }, 'Add step'),
              ],
            ),
            if (error != '') t(error, color: accent, lines: null),
            gap(10),
            pill(task == null ? 'Add task' : 'Save changes', () {
              if (save(update)) Navigator.pop(c);
            }),
            if (task != null)
              row('Delete task', Icons.delete_outline, () async {
                if (!await confirm(
                  'Delete task?',
                  '${title(task)} will be removed from dependencies. Saved sessions will stay in history.',
                ))
                  return;
                db.removeTask(task);
                if (c.mounted) Navigator.pop(c);
              }, color: accent),
          ],
        ),
      );
    });
  }

  Widget projects() {
    final now = DateTime.now(),
        first = day(offset(now, 1 - now.weekday)),
        last = day(now);
    final totals = <String, int>{};
    for (final s in db.sessions) {
      final String key = s['dateKey'];
      if (!work(s) || key.compareTo(first) < 0 || key.compareTo(last) > 0)
        continue;
      final String id = s['projectId'];
      totals[id] = (totals[id] ?? 0) + (s['durationMinutes'] as int);
    }
    return book([
      top('Projects', [icon(Icons.add, () => projectEditor(), 'New project')]),
      for (final p in db.projects)
        panel(
          Column(
            children: [
              row(
                p['name'],
                Icons.folder_outlined,
                () => projectEditor(p),
                color: projectColor(p['id']),
                detail: p['archived']
                    ? 'Archived'
                    : '${mins(totals[p['id']] ?? 0)} / ${mins(p['weeklyTargetMinutes'])} this week',
              ),
              for (final x in db.tasks.where((x) => x['projectId'] == p['id']))
                taskRow(x, false),
              if (!p['archived'])
                row('Add task', Icons.add, () => editTask(null, p['id'])),
            ],
          ),
        ),
      gap(18),
      inset(pill('New project', () => projectEditor(), symbol: Icons.add)),
    ]);
  }

  void projectEditor([D? project]) {
    String error = '';
    bool saved = false;
    final p = <String, dynamic>{
      'id': uid(),
      'name': '',
      'weeklyTargetMinutes': 300,
      'color': '#0D9488',
      'createdAt': iso(),
      'archived': false,
      ...?project,
    };
    sheet(
      'Project',
      (c, update) => Column(
        children: [
          field('Name', (v) => p['name'] = v, initial: p['name']),
          field(
            'Weekly target in minutes',
            (v) => p['weeklyTargetMinutes'] = int.tryParse(v) ?? 0,
            initial: "${p['weeklyTargetMinutes']}",
            number: true,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final hex in [
                '0D9488',
                'CE470C',
                '2563EB',
                'D97706',
                'E11D48',
                '4F46E5',
              ])
                IconButton(
                  onPressed: () => update(() => p['color'] = '#$hex'),
                  icon: Icon(
                    p['color'] == '#$hex' ? Icons.check_circle : Icons.circle,
                    color: Color(int.parse('ff$hex', radix: 16)),
                  ),
                ),
            ],
          ),
          if (project != null)
            row(
              'Archive',
              Icons.archive_outlined,
              null,
              end: Switch(
                value: p['archived'],
                onChanged: (v) => update(() => p['archived'] = v),
              ),
            ),
          if (error.isNotEmpty) t(error, color: accent, lines: null),
          gap(12),
          pill('Save project', () {
            if (saved) return;
            final String name = p['name'].trim();
            if (name.isEmpty ||
                projectNames.entries.any(
                  (e) =>
                      e.key != p['id'] &&
                      e.value.trim().toLowerCase() == name.toLowerCase(),
                )) {
              update(() => error = 'Use a unique project name.');
              return;
            }
            if (p['weeklyTargetMinutes'] < 1 ||
                p['weeklyTargetMinutes'] > 10080) {
              update(() => error = 'Choose 1 to 10080 minutes per week.');
              return;
            }
            saved = true;
            p['name'] = name;
            if (project == null) {
              db.projects.add(p);
            } else {
              project.addAll(p);
            }
            db.changed();
            Navigator.pop(c);
          }),
          if (project != null && project['id'] != 'general')
            row('Delete project', Icons.delete_outline, () async {
              final id = project['id'];
              final tasks = db.tasks.where((e) => e['projectId'] == id).length;
              final sessions = db.sessions
                  .where((e) => work(e) && e['projectId'] == id)
                  .length;
              if (!await confirm(
                'Delete project?',
                '${project['name']} will be deleted. Tasks ($tasks) and sessions ($sessions) will move to General.',
              ))
                return;
              if (filter == id) filter = '';
              if (calFilter == id) calFilter = '';
              if (statsProject == id) statsProject = '';
              bar = null;
              db.removeProject(project);
              if (c.mounted) Navigator.pop(c);
            }, color: accent),
        ],
      ),
    );
  }
}

// Retain v3's plain Markdown in JSON, including unrecognized markup.
class NotePad extends StatefulWidget {
  final D draft;
  const NotePad(this.draft, {super.key});
  @override
  State<NotePad> createState() => _NotePadState();
}

class _NotePadState extends State<NotePad> {
  late final editor = TextEditingController(text: widget.draft['notes'] ?? '')
    ..addListener(change);
  late bool preview = editor.text.isNotEmpty;
  void change() {
    if (widget.draft['notes'] == editor.text) return;
    widget.draft['notes'] = editor.text;
    widget.draft['noteUpdatedAt'] = iso();
  }

  @override
  void dispose() {
    editor.dispose();
    super.dispose();
  }

  void mark(String token) {
    final text = editor.text, range = editor.selection;
    final a = range.isValid ? range.start : text.length,
        b = range.isValid ? range.end : text.length;
    final end = token.endsWith(' ') ? '' : token;
    editor.value = TextEditingValue(
      text: text.replaceRange(a, b, token + text.substring(a, b) + end),
      selection: TextSelection(
        baseOffset: a + token.length,
        extentOffset: b + token.length,
      ),
    );
  }

  Widget renderLine(String line) {
    final heading = line.startsWith('### ');
    final body = heading
        ? line.substring(4)
        : line.replaceFirst(RegExp('^- '), '• ');
    final code = String.fromCharCode(96);
    final re = RegExp(r'\*\*[^*]+\*\*|\*[^*]+\*|`[^`]+`');
    final spans = <TextSpan>[];
    int start = 0;
    for (final m in re.allMatches(body)) {
      final part = m.group(0)!,
          bold = part.startsWith('**'),
          mono = part.startsWith(code);
      final n = bold ? 2 : 1;
      spans.add(TextSpan(text: body.substring(start, m.start)));
      spans.add(
        TextSpan(
          text: part.substring(n, part.length - n),
          style: TextStyle(
            fontWeight: bold ? FontWeight.w800 : null,
            fontFamily: mono ? 'monospace' : null,
            fontStyle: !mono && !bold ? FontStyle.italic : null,
          ),
        ),
      );
      start = m.end;
    }
    spans.add(TextSpan(text: body.substring(start)));
    return Text.rich(
      TextSpan(children: spans),
      style: TextStyle(
        fontSize: heading ? 20 : 16,
        fontWeight: heading ? FontWeight.w700 : null,
        height: 1.5,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Text('Notes'),
          IconButton(
            tooltip: 'Clear notes',
            onPressed: () => setState(() {
              editor.clear();
              preview = false;
            }),
            icon: const Icon(Icons.clear),
          ),
          const Spacer(),
          TextButton(
            onPressed: () => setState(() => preview = !preview),
            child: Text(preview ? 'Edit' : 'Preview'),
          ),
        ],
      ),
      if (preview) ...[
        for (final l in editor.text.split('\n')) renderLine(l),
      ] else ...[
        Wrap(
          children: [
            for (final (token, sym) in [
              ('**', Icons.format_bold),
              ('*', Icons.format_italic),
              ('`', Icons.code),
              ('### ', Icons.title),
              ('- ', Icons.format_list_bulleted),
            ])
              IconButton(onPressed: () => mark(token), icon: Icon(sym)),
          ],
        ),
        TextField(
          controller: editor,
          minLines: 3,
          maxLines: 9,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Write notes…',
          ),
        ),
      ],
    ],
  );
}
