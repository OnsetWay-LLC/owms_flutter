import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class StoriesScreen extends StatefulWidget {
  const StoriesScreen({super.key});

  @override
  State<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  final _api = ApiService();
  List<Story> _stories = [];
  List<Project> _projects = [];
  List<Sprint> _sprints = [];
  List<Epic> _epics = [];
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
          ? '/stories?projectId=$_selectedProjectId'
          : '/stories?projectId=$_selectedProjectId&status=$_filterStatus';
      final results = await Future.wait([
        _api.get(url),
        _api.get('/sprints?projectId=$_selectedProjectId'),
        _api.get('/epics?projectId=$_selectedProjectId'),
      ]);
      if (!mounted) return;
      setState(() {
        _stories = results[0] is List
            ? (results[0] as List).map((e) => Story.fromJson(e as Map<String, dynamic>)).toList()
            : [];
        _sprints = results[1] is List
            ? (results[1] as List).map((e) => Sprint.fromJson(e as Map<String, dynamic>)).toList()
            : [];
        _epics = results[2] is List
            ? (results[2] as List).map((e) => Epic.fromJson(e as Map<String, dynamic>)).toList()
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
          _header(),
          _filterBar(),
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
          Text('Stories', style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700)),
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
          Text('${_stories.length} stories', style: GoogleFonts.openSans(color: AppColors.textSecondary, fontSize: 12)),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('New Story'),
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
          for (final s in ['all', 'todo', 'in_progress', 'testing', 'done'])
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
    if (_stories.isEmpty) {
      return Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.menu_book_rounded, size: 48, color: AppColors.textMuted.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text('No stories found', style: GoogleFonts.openSans(color: AppColors.textMuted)),
        ],
      ));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _stories.length,
      itemBuilder: (_, i) => _storyRow(_stories[i]),
    );
  }

  Widget _storyRow(Story s) {
    final statusColor = StatusColors.forStatus(s.status);
    final statusLabel = StatusColors.labelForStatus(s.status);
    final priorityColor = s.priority == 'critical' ? AppColors.danger
        : s.priority == 'high' ? AppColors.warning
        : s.priority == 'medium' ? AppColors.info
        : AppColors.textSecondary;

    final sprint = s.sprintId != null ? _sprints.where((sp) => sp.id == s.sprintId).firstOrNull : null;
    final epic = s.epicId != null ? _epics.where((ep) => ep.id == s.epicId).firstOrNull : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: s.hasBugs ? AppColors.danger.withOpacity(0.3) : AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6, height: 40,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.title, style: GoogleFonts.openSans(fontWeight: FontWeight.w600, fontSize: 13)),
                    if (s.description != null && s.description!.isNotEmpty)
                      Text(s.description!, style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textMuted),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (s.storyPoints != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${s.storyPoints} pts',
                    style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.gold),
                  ),
                ),
              const SizedBox(width: 8),
              if (s.priority != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: priorityColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    s.priority!.toUpperCase(),
                    style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: priorityColor),
                  ),
                ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor),
                ),
              ),
              if (s.hasBugs) ...[
                const SizedBox(width: 8),
                const Icon(Icons.bug_report_rounded, size: 16, color: AppColors.danger),
              ],
            ],
          ),
          if (sprint != null || epic != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const SizedBox(width: 20),
                if (epic != null) ...[
                  Icon(Icons.layers_rounded, size: 12, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(epic.title, style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted)),
                  const SizedBox(width: 12),
                ],
                if (sprint != null) ...[
                  Icon(Icons.flash_on_rounded, size: 12, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(sprint.name, style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted)),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    if (_selectedProjectId == null) return;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final pointsCtrl = TextEditingController();
    String priority = 'medium';
    int? epicId;
    int? sprintId;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('New Story', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Story Title', prefixIcon: Icon(Icons.menu_book_rounded, size: 18)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description', prefixIcon: Icon(Icons.notes_rounded, size: 18)),
                  maxLines: 3,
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
                    SizedBox(
                      width: 100,
                      child: TextField(
                        controller: pointsCtrl,
                        decoration: const InputDecoration(labelText: 'Points', prefixIcon: Icon(Icons.star_rounded, size: 18)),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_epics.isNotEmpty)
                  DropdownButtonFormField<int?>(
                    value: epicId,
                    decoration: const InputDecoration(labelText: 'Epic (optional)', prefixIcon: Icon(Icons.layers_rounded, size: 18)),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('No Epic')),
                      ..._epics.map((e) => DropdownMenuItem<int?>(value: e.id, child: Text(e.title, style: GoogleFonts.openSans(fontSize: 13)))),
                    ],
                    onChanged: (v) => setS(() => epicId = v),
                  ),
                if (_epics.isNotEmpty) const SizedBox(height: 12),
                if (_sprints.isNotEmpty)
                  DropdownButtonFormField<int?>(
                    value: sprintId,
                    decoration: const InputDecoration(labelText: 'Sprint (optional)', prefixIcon: Icon(Icons.flash_on_rounded, size: 18)),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Backlog')),
                      ..._sprints.where((s) => s.status != 'completed').map((s) =>
                        DropdownMenuItem<int?>(value: s.id, child: Text(s.name, style: GoogleFonts.openSans(fontSize: 13)))),
                    ],
                    onChanged: (v) => setS(() => sprintId = v),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Create Story'),
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                try {
                  await _api.post('/stories', {
                    'title': titleCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'projectId': _selectedProjectId,
                    'status': 'todo',
                    'priority': priority,
                    'storyPoints': int.tryParse(pointsCtrl.text) ?? 0,
                    if (epicId != null) 'epicId': epicId,
                    if (sprintId != null) 'sprintId': sprintId,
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
