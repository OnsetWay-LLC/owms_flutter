import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _api = ApiService();
  List<AppTask> _tasks = [];
  List<Project> _projects = [];
  List<User> _users = [];
  int? _selectedProjectId;
  bool _loading = true;
  String? _err;
  String _filterStatus = 'all';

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
          _loadAll();
        } else {
          _loading = false;
        }
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  Future<void> _loadAll() async {
    if (_selectedProjectId == null) return;
    setState(() => _loading = true);
    try {
      final url = _filterStatus == 'all'
          ? '/tasks?projectId=$_selectedProjectId'
          : '/tasks?projectId=$_selectedProjectId&status=$_filterStatus';
      final results = await Future.wait([
        _api.get(url),
        _api.get('/users').catchError((_) => <dynamic>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _tasks = results[0] is List
            ? (results[0] as List).map((e) => AppTask.fromJson(e as Map<String, dynamic>)).toList()
            : [];
        _users = results[1] is List
            ? (results[1] as List).map((e) => User.fromJson(e as Map<String, dynamic>)).toList()
            : [];
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          _header(context),
          _filterBar(),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text('Tasks', style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700)),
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
                  if (v != null) { setState(() => _selectedProjectId = v); _loadAll(); }
                },
                underline: const SizedBox.shrink(),
                isDense: true,
              ),
            ),
          const Spacer(),
          Text('${_tasks.length} tasks', style: GoogleFonts.openSans(color: AppColors.textSecondary, fontSize: 12)),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('New Task'),
            onPressed: () => _showCreateDialog(context),
          ),
          const SizedBox(width: 8),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAll),
        ],
      ),
    );
  }

  Widget _filterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          for (final s in ['all', 'todo', 'in_progress', 'done'])
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(s == 'all' ? 'All' : StatusColors.labelForStatus(s),
                    style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w600)),
                selected: _filterStatus == s,
                selectedColor: AppColors.gold.withOpacity(0.15),
                onSelected: (_) {
                  setState(() => _filterStatus = s);
                  _loadAll();
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    if (_err != null) return Center(child: Text(_err!, style: GoogleFonts.openSans(color: AppColors.danger)));
    if (_tasks.isEmpty) {
      return Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_box_outlined, size: 48, color: AppColors.textMuted.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text('No tasks found', style: GoogleFonts.openSans(color: AppColors.textMuted)),
        ],
      ));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _tasks.length,
      itemBuilder: (_, i) => _taskRow(_tasks[i]),
    );
  }

  Widget _taskRow(AppTask t) {
    final statusColor = StatusColors.forStatus(t.status);
    final isDone = t.status == 'done';

    bool isOverdue = false;
    if (!isDone && t.endDate != null) {
      try {
        final due = DateTime.parse(t.endDate!.split('T').first);
        isOverdue = due.isBefore(DateTime.now());
      } catch (_) {}
    }

    final assignee = t.assigneeId != null
        ? _users.where((u) => u.id == t.assigneeId).firstOrNull
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isOverdue ? AppColors.danger.withOpacity(0.3) : AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4)],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () async {
              final newStatus = isDone ? 'todo' : 'done';
              try {
                await _api.patch('/tasks/${t.id}', {'status': newStatus});
                _loadAll();
              } catch (_) {}
            },
            child: Container(
              width: 22, height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone ? AppColors.success : Colors.transparent,
                border: Border.all(color: isDone ? AppColors.success : AppColors.border, width: 2),
              ),
              child: isDone ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.title,
                  style: GoogleFonts.openSans(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                    color: isDone ? AppColors.textMuted : AppColors.textPrimary,
                  ),
                ),
                Row(
                  children: [
                    if (t.dueDate != null) ...[
                      Icon(
                        isOverdue ? Icons.warning_rounded : Icons.calendar_today_rounded,
                        size: 10,
                        color: isOverdue ? AppColors.danger : AppColors.textMuted,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        t.dueDate!.split('T').first,
                        style: GoogleFonts.openSans(
                          fontSize: 11,
                          color: isOverdue ? AppColors.danger : AppColors.textMuted,
                          fontWeight: isOverdue ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                    if (assignee != null) ...[
                      const SizedBox(width: 10),
                      Container(
                        width: 18, height: 18,
                        decoration: BoxDecoration(
                          color: AppColors.gold.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Center(
                          child: Text(
                            assignee.name.isNotEmpty ? assignee.name[0].toUpperCase() : '?',
                            style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.gold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(assignee.name, style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (t.priority != null) ...[
            _priorityChip(t.priority!),
            const SizedBox(width: 8),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              StatusColors.labelForStatus(t.status),
              style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _priorityChip(String priority) {
    final color = priority == 'critical' ? AppColors.danger
        : priority == 'high' ? AppColors.warning
        : priority == 'medium' ? AppColors.info
        : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(priority.toUpperCase(),
          style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
    );
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    if (_selectedProjectId == null) return;
    final user = context.read<AuthProvider>().user!;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String priority = 'medium';
    int? assigneeId = user.id;
    DateTime? dueDate;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('New Task', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Task Title', prefixIcon: Icon(Icons.check_box_rounded, size: 18)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description (optional)', prefixIcon: Icon(Icons.notes_rounded, size: 18)),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: priority,
                        decoration: const InputDecoration(labelText: 'Priority', prefixIcon: Icon(Icons.flag_rounded, size: 18)),
                        items: ['low', 'medium', 'high', 'critical'].map((p) =>
                          DropdownMenuItem(value: p, child: Text(p.toUpperCase(), style: GoogleFonts.openSans(fontSize: 13)))).toList(),
                        onChanged: (v) { if (v != null) setS(() => priority = v); },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: dueDate ?? DateTime.now().add(const Duration(days: 7)),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) setS(() => dueDate = picked);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Due Date', prefixIcon: Icon(Icons.calendar_today, size: 16)),
                          child: Text(
                            dueDate != null ? dueDate!.toIso8601String().split('T').first : 'Select...',
                            style: GoogleFonts.openSans(fontSize: 13, color: dueDate != null ? AppColors.textPrimary : AppColors.textMuted),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_users.isNotEmpty)
                  DropdownButtonFormField<int?>(
                    value: assigneeId,
                    decoration: const InputDecoration(labelText: 'Assignee', prefixIcon: Icon(Icons.person_rounded, size: 18)),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Unassigned')),
                      ..._users.map((u) => DropdownMenuItem<int?>(
                        value: u.id,
                        child: Text('${u.name} (${u.jobPosition})', style: GoogleFonts.openSans(fontSize: 13)),
                      )),
                    ],
                    onChanged: (v) => setS(() => assigneeId = v),
                    isExpanded: true,
                  ),
              ],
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
                    'assigneeId': assigneeId,
                    'status': 'todo',
                    'priority': priority,
                    if (dueDate != null) 'endDate': dueDate!.toIso8601String().split('T').first,
                  });
                  if (context.mounted) { Navigator.pop(context); _loadAll(); }
                } catch (e) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
