import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class BacklogScreen extends StatefulWidget {
  const BacklogScreen({super.key});

  @override
  State<BacklogScreen> createState() => _BacklogScreenState();
}

class _BacklogScreenState extends State<BacklogScreen> {
  final _api = ApiService();
  List<Story> _stories = [];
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
        _api.get('/stories?projectId=$_selectedProjectId&sprintId=null'),
        _api.get('/sprints?projectId=$_selectedProjectId'),
      ]);
      if (!mounted) return;
      final storiesData = results[0];
      final sprintsData = results[1];
      setState(() {
        _stories = storiesData is List
            ? storiesData.map((e) => Story.fromJson(e as Map<String, dynamic>)).toList()
            : [];
        _sprints = sprintsData is List
            ? sprintsData.map((e) => Sprint.fromJson(e as Map<String, dynamic>)).toList()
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
          Text('Backlog', style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(width: 20),
          if (_projects.isNotEmpty)
            DropdownButton<int>(
              value: _selectedProjectId,
              items: _projects.map((p) => DropdownMenuItem(
                value: p.id, child: Text(p.name, style: GoogleFonts.openSans(fontSize: 13)))).toList(),
              onChanged: (v) {
                if (v != null) { setState(() => _selectedProjectId = v); _loadData(); }
              },
              underline: Container(height: 1, color: AppColors.border),
            ),
          const Spacer(),
          Text(
            '${_stories.length} unassigned stories',
            style: GoogleFonts.openSans(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(width: 12),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadData),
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
          Icon(Icons.inbox_rounded, size: 48, color: AppColors.textMuted.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text('Backlog is empty', style: GoogleFonts.openSans(color: AppColors.textMuted)),
        ],
      ));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _stories.length,
      itemBuilder: (_, i) => _backlogItem(_stories[i]),
    );
  }

  Widget _backlogItem(Story s) {
    final priorityColor = s.priority == 'critical' ? AppColors.danger
        : s.priority == 'high' ? AppColors.warning
        : s.priority == 'medium' ? AppColors.info
        : AppColors.textSecondary;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.drag_indicator_rounded, color: AppColors.textMuted, size: 18),
          const SizedBox(width: 10),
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
          if (s.storyPoints != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.1),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text('${s.storyPoints}', style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.gold)),
            ),
            const SizedBox(width: 6),
          ],
          if (s.priority != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: priorityColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                s.priority!.toUpperCase(),
                style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: priorityColor),
              ),
            ),
            const SizedBox(width: 6),
          ],
          if (_sprints.isNotEmpty)
            PopupMenuButton<int>(
              tooltip: 'Add to sprint',
              icon: const Icon(Icons.flash_on_rounded, size: 16, color: AppColors.textSecondary),
              itemBuilder: (_) => _sprints.where((sp) => sp.status != 'completed').map((sp) =>
                PopupMenuItem(
                  value: sp.id,
                  child: Text(sp.name, style: GoogleFonts.openSans(fontSize: 13)),
                ),
              ).toList(),
              onSelected: (sprintId) async {
                try {
                  await _api.patch('/stories/${s.id}', {'sprintId': sprintId});
                  _loadData();
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
            ),
        ],
      ),
    );
  }
}
