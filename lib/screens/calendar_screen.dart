import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _api = ApiService();
  List<AppTask> _tasks = [];
  List<Sprint> _sprints = [];
  List<Project> _projects = [];
  int? _selectedProjectId;
  bool _loading = true;
  String? _err;
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _today = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    try {
      final data = await _api.get('/projects');
      final projects = data is List
          ? data.map((e) => Project.fromJson(e as Map<String, dynamic>)).toList()
          : <Project>[];
      if (!mounted) return;
      setState(() {
        _projects = projects;
        if (projects.isNotEmpty) {
          _selectedProjectId = projects.first.id;
          _loadData();
        } else {
          _loading = false;
        }
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  Future<void> _loadData() async {
    if (_selectedProjectId == null) return;
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _api.get('/tasks?projectId=$_selectedProjectId'),
        _api.get('/sprints?projectId=$_selectedProjectId'),
      ]);
      if (!mounted) return;
      setState(() {
        _tasks = results[0] is List
            ? (results[0] as List).map((e) => AppTask.fromJson(e as Map<String, dynamic>)).toList()
            : [];
        _sprints = results[1] is List
            ? (results[1] as List).map((e) => Sprint.fromJson(e as Map<String, dynamic>)).toList()
            : [];
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  DateTime? _parseDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return null;
    try {
      return DateTime.parse(dateStr.split('T').first);
    } catch (_) {
      return null;
    }
  }

  List<_CalendarEvent> _eventsForDay(DateTime day) {
    final events = <_CalendarEvent>[];
    for (final t in _tasks) {
      final due = _parseDate(t.endDate);
      if (due != null && due.year == day.year && due.month == day.month && due.day == day.day) {
        final color = t.status == 'done' || t.status == 'completed' ? AppColors.success
            : t.status == 'submitted' ? AppColors.info
            : t.priority == 'critical' ? AppColors.danger
            : t.priority == 'high' ? AppColors.warning
            : AppColors.info;
        events.add(_CalendarEvent(t.title, color, 'task', t.status == 'done' || t.status == 'completed', taskId: t.id));
      }
      final start = _parseDate(t.startDate);
      if (start != null && start.year == day.year && start.month == day.month && start.day == day.day && (due == null || due != start)) {
        events.add(_CalendarEvent('Start: ${t.title}', AppColors.statusProgress, 'task_start', false, taskId: t.id));
      }
    }
    for (final s in _sprints) {
      final sEnd = _parseDate(s.endDate);
      if (sEnd != null && sEnd.year == day.year && sEnd.month == day.month && sEnd.day == day.day) {
        events.add(_CalendarEvent('Sprint: ${s.name}', AppColors.gold, 'sprint', s.status == 'completed'));
      }
      final sStart = _parseDate(s.startDate);
      if (sStart != null && sStart.year == day.year && sStart.month == day.month && sStart.day == day.day) {
        events.add(_CalendarEvent('Sprint Start: ${s.name}', AppColors.gold, 'sprint_start', false));
      }
    }
    return events;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().user!;
    final canCreate = user.isAdmin || user.isProductOwner;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          _header(canCreate),
          if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator(color: AppColors.gold)))
          else if (_err != null)
            Expanded(child: Center(child: Text(_err!, style: GoogleFonts.openSans(color: AppColors.danger))))
          else
            Expanded(child: _calendarBody()),
        ],
      ),
    );
  }

  Widget _header(bool canCreate) {
    final months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text('Calendar', style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(width: 20),
          if (_projects.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: DropdownButton<int>(
                value: _selectedProjectId,
                items: _projects.map((p) => DropdownMenuItem(
                  value: p.id, child: Text(p.name, style: GoogleFonts.openSans(fontSize: 13)))).toList(),
                onChanged: (v) {
                  if (v != null) { setState(() => _selectedProjectId = v); _loadData(); }
                },
                underline: const SizedBox.shrink(),
                isDense: true,
              ),
            ),
          const Spacer(),
          if (canCreate)
            ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('New Task'),
              onPressed: () => _showCreateTaskDialog(),
            ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                  onPressed: () => setState(() {
                    _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
                  }),
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                ),
                Text(
                  '${months[_currentMonth.month - 1]} ${_currentMonth.year}',
                  style: GoogleFonts.openSans(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                  onPressed: () => setState(() {
                    _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
                  }),
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => setState(() {
              _currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
            }),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.gold,
              side: const BorderSide(color: AppColors.gold),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: Text('Today', style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadData),
        ],
      ),
    );
  }

  Widget _calendarBody() {
    final firstDay = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final lastDay = DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
    final startWeekday = firstDay.weekday % 7;
    final totalCells = startWeekday + lastDay.day;
    final rows = ((totalCells + 6) / 7).ceil();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'].map((d) =>
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(d, textAlign: TextAlign.center,
                    style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                ),
              ),
            ).toList(),
          ),
          const Divider(height: 1),
          Expanded(
            child: Column(
              children: List.generate(rows, (row) {
                return Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.generate(7, (col) {
                      final cellIndex = row * 7 + col;
                      final dayNum = cellIndex - startWeekday + 1;
                      if (dayNum < 1 || dayNum > lastDay.day) {
                        return Expanded(child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border.withOpacity(0.3)),
                            color: const Color(0xFFF5F0E5),
                          ),
                        ));
                      }
                      final day = DateTime(_currentMonth.year, _currentMonth.month, dayNum);
                      final isToday = day.year == _today.year && day.month == _today.month && day.day == _today.day;
                      final events = _eventsForDay(day);
                      final isWeekend = col == 0 || col == 6;

                      return Expanded(
                        child: GestureDetector(
                          onTap: events.isNotEmpty ? () => _showDayTasks(day, events) : null,
                          child: Container(
                            decoration: BoxDecoration(
                              color: isToday ? AppColors.gold.withOpacity(0.06) : isWeekend ? const Color(0xFFFAF5EA) : Colors.white,
                              border: Border.all(
                                color: isToday ? AppColors.gold.withOpacity(0.4) : AppColors.border.withOpacity(0.3),
                                width: isToday ? 1.5 : 0.5,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Container(
                                    width: 24, height: 24,
                                    alignment: Alignment.center,
                                    decoration: isToday ? BoxDecoration(
                                      color: AppColors.gold,
                                      borderRadius: BorderRadius.circular(12),
                                    ) : null,
                                    child: Text(
                                      '$dayNum',
                                      style: GoogleFonts.openSans(
                                        fontSize: 11,
                                        fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                                        color: isToday ? Colors.white : isWeekend ? AppColors.textMuted : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                                ...events.take(3).map((ev) => Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: ev.color.withOpacity(ev.isDone ? 0.08 : 0.15),
                                      borderRadius: BorderRadius.circular(3),
                                      border: Border(left: BorderSide(color: ev.color, width: 2)),
                                    ),
                                    child: Text(
                                      ev.title,
                                      style: GoogleFonts.openSans(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                        color: ev.isDone ? AppColors.textMuted : ev.color,
                                        decoration: ev.isDone ? TextDecoration.lineThrough : null,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )),
                                if (events.length > 3)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: Text('+${events.length - 3} more',
                                      style: GoogleFonts.openSans(fontSize: 8, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendItem(AppColors.info, 'Task Due'),
              const SizedBox(width: 16),
              _legendItem(AppColors.success, 'Completed'),
              const SizedBox(width: 16),
              _legendItem(AppColors.danger, 'Critical'),
              const SizedBox(width: 16),
              _legendItem(AppColors.gold, 'Sprint'),
              const SizedBox(width: 16),
              _legendItem(AppColors.statusProgress, 'Start Date'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(2),
          border: Border(left: BorderSide(color: color, width: 2)),
        )),
        const SizedBox(width: 4),
        Text(label, style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textSecondary)),
      ],
    );
  }

  void _showDayTasks(DateTime day, List<_CalendarEvent> events) {
    final taskEvents = events.where((e) => e.taskId != null).toList();
    if (taskEvents.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '${day.toIso8601String().split('T').first} Tasks',
          style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: taskEvents.map((ev) {
              final task = _tasks.firstWhere((t) => t.id == ev.taskId, orElse: () => _tasks.first);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ev.color.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ev.color.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Container(width: 4, height: 36, decoration: BoxDecoration(color: ev.color, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(task.title, style: GoogleFonts.openSans(fontSize: 13, fontWeight: FontWeight.w600)),
                          if (task.description != null && task.description!.isNotEmpty)
                            Text(task.description!, style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textMuted), maxLines: 2, overflow: TextOverflow.ellipsis),
                          Text('Status: ${task.status}', style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showSubmitDialog(task);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        textStyle: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Submit'),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _showCreateTaskDialog() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime startDate = DateTime.now();
    DateTime endDate = DateTime.now().add(const Duration(days: 7));
    String priority = 'medium';
    List<User> allUsers = [];
    List<int> selectedAssigneeIds = [];

    try {
      final data = await _api.get('/users');
      if (data is List) {
        allUsers = data.map((e) => User.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('New Calendar Task', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Task Title', prefixIcon: Icon(Icons.task_alt_rounded, size: 18)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Description', prefixIcon: Icon(Icons.notes_rounded, size: 18)),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: priority,
                    decoration: const InputDecoration(labelText: 'Priority', prefixIcon: Icon(Icons.flag_rounded, size: 18)),
                    items: ['low', 'medium', 'high', 'critical'].map((p) =>
                      DropdownMenuItem(value: p, child: Text(p.toUpperCase(), style: GoogleFonts.openSans(fontSize: 13)))).toList(),
                    onChanged: (v) { if (v != null) setS(() => priority = v); },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(context: ctx, initialDate: startDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
                            if (picked != null) setS(() => startDate = picked);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: 'Start Date', prefixIcon: Icon(Icons.calendar_today, size: 16)),
                            child: Text(startDate.toIso8601String().split('T').first, style: GoogleFonts.openSans(fontSize: 13)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(context: ctx, initialDate: endDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
                            if (picked != null) setS(() => endDate = picked);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: 'Due Date', prefixIcon: Icon(Icons.calendar_today, size: 16)),
                            child: Text(endDate.toIso8601String().split('T').first, style: GoogleFonts.openSans(fontSize: 13)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Assign To', style: GoogleFonts.openSans(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  if (allUsers.isEmpty)
                    Text('No users found', style: GoogleFonts.openSans(fontSize: 12, color: AppColors.textMuted))
                  else
                    Container(
                      constraints: const BoxConstraints(maxHeight: 160),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: allUsers.length,
                        itemBuilder: (_, i) {
                          final u = allUsers[i];
                          final selected = selectedAssigneeIds.contains(u.id);
                          return CheckboxListTile(
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: AppColors.gold,
                            value: selected,
                            onChanged: (v) {
                              setS(() {
                                if (v == true) { selectedAssigneeIds.add(u.id); }
                                else { selectedAssigneeIds.remove(u.id); }
                              });
                            },
                            title: Text(u.name, style: GoogleFonts.openSans(fontSize: 13)),
                            subtitle: Text(u.jobPosition.replaceAll('_', ' '), style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted)),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Create Task'),
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                try {
                  await _api.post('/tasks', {
                    'title': titleCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'projectId': _selectedProjectId,
                    'priority': priority,
                    'startDate': startDate.toIso8601String().split('T').first,
                    'endDate': endDate.toIso8601String().split('T').first,
                    'assigneeIds': selectedAssigneeIds,
                  });
                  if (context.mounted) {
                    Navigator.pop(context);
                    _loadData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Task created successfully'), backgroundColor: AppColors.success),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSubmitDialog(AppTask task) async {
    String submitType = 'text';
    final contentCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.upload_rounded, color: AppColors.gold, size: 22),
              const SizedBox(width: 8),
              Expanded(child: Text('Submit: ${task.title}', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, fontSize: 16))),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Submission Type', style: GoogleFonts.openSans(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _submitTypeChip('text', 'Text', Icons.text_fields_rounded, submitType, (v) => setS(() => submitType = v)),
                    const SizedBox(width: 8),
                    _submitTypeChip('link', 'Link', Icons.link_rounded, submitType, (v) => setS(() => submitType = v)),
                    const SizedBox(width: 8),
                    _submitTypeChip('file', 'File Path', Icons.attach_file_rounded, submitType, (v) => setS(() => submitType = v)),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: contentCtrl,
                  decoration: InputDecoration(
                    labelText: submitType == 'text' ? 'Your response (paragraph)'
                        : submitType == 'link' ? 'URL (https://...)'
                        : 'File path or name',
                    prefixIcon: Icon(
                      submitType == 'text' ? Icons.text_fields_rounded
                          : submitType == 'link' ? Icons.link_rounded
                          : Icons.attach_file_rounded,
                      size: 18,
                    ),
                    hintText: submitType == 'text' ? 'Write your submission here...'
                        : submitType == 'link' ? 'https://drive.google.com/...'
                        : 'document.pdf',
                  ),
                  maxLines: submitType == 'text' ? 5 : 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton.icon(
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Submit'),
              onPressed: () async {
                if (contentCtrl.text.trim().isEmpty) return;
                try {
                  await _api.post('/tasks/${task.id}/submit', {
                    'type': submitType,
                    'content': contentCtrl.text.trim(),
                    if (submitType == 'file') 'fileName': contentCtrl.text.trim(),
                  });
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    _loadData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Task submitted successfully'), backgroundColor: AppColors.success),
                    );
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _submitTypeChip(String value, String label, IconData icon, String current, Function(String) onTap) {
    final selected = current == value;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.gold.withOpacity(0.12) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? AppColors.gold : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: selected ? AppColors.gold : AppColors.textMuted),
            const SizedBox(width: 6),
            Text(label, style: GoogleFonts.openSans(fontSize: 12, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? AppColors.gold : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _CalendarEvent {
  final String title;
  final Color color;
  final String type;
  final bool isDone;
  final int? taskId;
  _CalendarEvent(this.title, this.color, this.type, this.isDone, {this.taskId});
}
