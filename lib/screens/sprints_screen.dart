import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class SprintsScreen extends StatefulWidget {
  const SprintsScreen({super.key});

  @override
  State<SprintsScreen> createState() => _SprintsScreenState();
}

class _SprintsScreenState extends State<SprintsScreen> {
  final _api = ApiService();
  List<Sprint> _sprints = [];
  List<Project> _projects = [];
  int? _selectedProjectId;
  bool _loading = true;
  String? _err;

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
          _loadSprints();
        } else {
          _loading = false;
        }
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  Future<void> _loadSprints() async {
    if (_selectedProjectId == null) return;
    setState(() => _loading = true);
    try {
      final data = await _api.get('/sprints?projectId=$_selectedProjectId');
      if (!mounted) return;
      setState(() {
        _sprints = data is List
            ? data.map((e) => Sprint.fromJson(e as Map<String, dynamic>)).toList()
            : [];
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  Future<void> _updateStatus(Sprint s, String newStatus) async {
    if (newStatus == 'completed') {
      _confirmCompleteSprint(s);
      return;
    }
    try {
      final body = <String, dynamic>{'status': newStatus};
      if (newStatus == 'active') {
        body['startDate'] = DateTime.now().toIso8601String().split('T').first;
      }
      await _api.patch('/sprints/${s.id}', body);
      _loadSprints();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _confirmCompleteSprint(Sprint s) async {
    List<Story> unfinished = [];
    try {
      final data = await _api.get('/stories?sprintId=${s.id}');
      if (data is List) {
        final all = data.map((e) => Story.fromJson(e as Map<String, dynamic>)).toList();
        unfinished = all.where((st) => st.status != 'done').toList();
      }
    } catch (_) {}

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppColors.info, size: 22),
            const SizedBox(width: 8),
            Text('Complete Sprint', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, fontSize: 18)),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Are you sure you want to complete "${s.name}"?',
                style: GoogleFonts.openSans(fontSize: 13)),
              if (unfinished.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.warning.withOpacity(0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.warning_rounded, size: 16, color: AppColors.warning),
                          const SizedBox(width: 6),
                          Text('${unfinished.length} unfinished stories will return to Backlog:',
                            style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.warning)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...unfinished.take(5).map((st) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Container(width: 6, height: 6, decoration: BoxDecoration(
                              color: StatusColors.forStatus(st.status), shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Expanded(child: Text(st.title, style: GoogleFonts.openSans(fontSize: 11),
                              overflow: TextOverflow.ellipsis)),
                            Text(StatusColors.labelForStatus(st.status),
                              style: GoogleFonts.openSans(fontSize: 9, color: StatusColors.forStatus(st.status), fontWeight: FontWeight.w600)),
                          ],
                        ),
                      )),
                      if (unfinished.length > 5)
                        Text('...and ${unfinished.length - 5} more',
                          style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ] else ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, size: 16, color: AppColors.success),
                      const SizedBox(width: 8),
                      Text('All stories are completed!',
                        style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.success)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton.icon(
            icon: const Icon(Icons.check_circle_rounded, size: 16),
            label: const Text('Complete Sprint'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.info, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        for (final st in unfinished) {
          await _api.patch('/stories/${st.id}', {'sprintId': null, 'status': 'todo'});
        }
        await _api.patch('/sprints/${s.id}', {
          'status': 'completed',
          'endDate': DateTime.now().toIso8601String().split('T').first,
        });
        _loadSprints();
        if (mounted) {
          final msg = unfinished.isEmpty
              ? 'Sprint completed successfully!'
              : 'Sprint completed. ${unfinished.length} stories returned to backlog.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), backgroundColor: AppColors.success),
          );
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          _header(),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text('Sprints', style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700)),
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
                  value: p.id,
                  child: Text(p.name, style: GoogleFonts.openSans(fontSize: 13)),
                )).toList(),
                onChanged: (v) {
                  if (v != null) { setState(() => _selectedProjectId = v); _loadSprints(); }
                },
                underline: const SizedBox.shrink(),
                isDense: true,
              ),
            ),
          const Spacer(),
          ElevatedButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('New Sprint'),
            onPressed: () => _showCreateDialog(context),
          ),
          const SizedBox(width: 8),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadSprints),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    if (_err != null) return Center(child: Text(_err!, style: GoogleFonts.openSans(color: AppColors.danger)));
    if (_sprints.isEmpty) {
      return Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flash_off_rounded, size: 48, color: AppColors.textMuted.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text('No sprints yet', style: GoogleFonts.openSans(color: AppColors.textMuted)),
          const SizedBox(height: 4),
          Text('Create a sprint to start planning', style: GoogleFonts.openSans(color: AppColors.textMuted, fontSize: 11)),
        ],
      ));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _sprints.length,
      itemBuilder: (_, i) => _sprintCard(_sprints[i]),
    );
  }

  Widget _sprintCard(Sprint s) {
    final statusColor = s.status == 'active' ? AppColors.success
        : s.status == 'completed' ? AppColors.info
        : AppColors.textSecondary;
    final isPlanned = s.status == 'planned';
    final isActive = s.status == 'active';

    int? daysLeft;
    if (isActive && s.endDate != null) {
      try {
        final end = DateTime.parse(s.endDate!.split('T').first);
        daysLeft = end.difference(DateTime.now()).inDays;
      } catch (_) {}
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isActive ? AppColors.success.withOpacity(0.3) : AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          if (isActive)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.08),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(11),
                  topRight: Radius.circular(11),
                ),
              ),
              child: Row(
                children: [
                  Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text('ACTIVE SPRINT', style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.success, letterSpacing: 1)),
                  const Spacer(),
                  if (daysLeft != null)
                    Text(
                      daysLeft > 0 ? '$daysLeft days remaining' : daysLeft == 0 ? 'Ends today' : '${-daysLeft} days overdue',
                      style: GoogleFonts.openSans(
                        fontSize: 10, fontWeight: FontWeight.w600,
                        color: daysLeft < 0 ? AppColors.danger : daysLeft <= 2 ? AppColors.warning : AppColors.success,
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.flash_on_rounded, color: statusColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name, style: GoogleFonts.openSans(fontWeight: FontWeight.w600, fontSize: 14)),
                      if (s.goal != null && s.goal!.isNotEmpty)
                        Text(s.goal!, style: GoogleFonts.openSans(fontSize: 12, color: AppColors.textSecondary),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (s.startDate != null || s.endDate != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.date_range_rounded, size: 12, color: AppColors.textMuted),
                              const SizedBox(width: 4),
                              Text(
                                '${s.startDate?.split('T').first ?? '?'} - ${s.endDate?.split('T').first ?? '?'}',
                                style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (isPlanned)
                  ElevatedButton.icon(
                    onPressed: () => _updateStatus(s, 'active'),
                    icon: const Icon(Icons.play_arrow_rounded, size: 16),
                    label: const Text('Start'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      textStyle: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                if (isActive) ...[
                  OutlinedButton.icon(
                    onPressed: () => _updateStatus(s, 'completed'),
                    icon: const Icon(Icons.check_circle_rounded, size: 16),
                    label: const Text('Complete'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.info,
                      side: const BorderSide(color: AppColors.info),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      textStyle: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                if (!isPlanned && !isActive)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      s.status.toUpperCase(),
                      style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    if (_selectedProjectId == null) return;
    final nameCtrl = TextEditingController();
    final goalCtrl = TextEditingController();
    DateTime startDate = DateTime.now();
    DateTime endDate = DateTime.now().add(const Duration(days: 14));

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('New Sprint', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Sprint Name', prefixIcon: Icon(Icons.flash_on_rounded, size: 18))),
                const SizedBox(height: 12),
                TextField(controller: goalCtrl, decoration: const InputDecoration(labelText: 'Sprint Goal', prefixIcon: Icon(Icons.flag_rounded, size: 18)), maxLines: 2),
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
                          decoration: const InputDecoration(labelText: 'End Date', prefixIcon: Icon(Icons.calendar_today, size: 16)),
                          child: Text(endDate.toIso8601String().split('T').first, style: GoogleFonts.openSans(fontSize: 13)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 14, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Text(
                      'Duration: ${endDate.difference(startDate).inDays} days',
                      style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Create Sprint'),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                try {
                  await _api.post('/sprints', {
                    'name': nameCtrl.text.trim(),
                    'goal': goalCtrl.text.trim(),
                    'projectId': _selectedProjectId,
                    'status': 'planned',
                    'startDate': startDate.toIso8601String().split('T').first,
                    'endDate': endDate.toIso8601String().split('T').first,
                  });
                  if (context.mounted) { Navigator.pop(context); _loadSprints(); }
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
