import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';

class KanbanScreen extends StatefulWidget {
  const KanbanScreen({super.key});

  @override
  State<KanbanScreen> createState() => _KanbanScreenState();
}

const _columns = ['todo', 'in_progress', 'testing', 'done'];

class _KanbanScreenState extends State<KanbanScreen> {
  final _api = ApiService();
  Map<String, List<Story>> _board = {};
  List<Project> _projects = [];
  List<Sprint> _sprints = [];
  int? _selectedProjectId;
  int? _activeSprintId;
  String? _activeSprintName;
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
          _loadSprintsAndBoard();
        } else {
          _loading = false;
        }
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  Future<void> _loadSprintsAndBoard() async {
    if (_selectedProjectId == null) return;
    setState(() => _loading = true);
    try {
      final sprintsData = await _api.get('/sprints?projectId=$_selectedProjectId');
      _sprints = sprintsData is List
          ? sprintsData.map((e) => Sprint.fromJson(e as Map<String, dynamic>)).toList()
          : <Sprint>[];

      final activeSprint = _sprints.where((s) => s.status == 'active').toList();
      if (activeSprint.isNotEmpty) {
        _activeSprintId = activeSprint.first.id;
        _activeSprintName = activeSprint.first.name;
      } else {
        _activeSprintId = null;
        _activeSprintName = null;
      }

      await _loadBoard();
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  Future<void> _loadBoard() async {
    try {
      List<Story> stories;
      if (_activeSprintId != null) {
        final data = await _api.get('/stories?sprintId=$_activeSprintId');
        stories = data is List
            ? data.map((e) => Story.fromJson(e as Map<String, dynamic>)).toList()
            : <Story>[];
      } else {
        stories = [];
      }

      final board = <String, List<Story>>{};
      for (final col in _columns) board[col] = [];
      for (final s in stories) {
        final col = _columns.contains(s.status) ? s.status : 'todo';
        board[col]!.add(s);
      }
      if (!mounted) return;
      setState(() { _board = board; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  Future<void> _moveStory(Story story, String newStatus) async {
    try {
      await _api.patch('/stories/${story.id}', {'status': newStatus});
      _loadBoard();
    } catch (_) {}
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
    int totalStories = 0;
    _board.forEach((_, v) => totalStories += v.length);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text('Kanban Board', style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700)),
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
                hint: Text('Select Project', style: GoogleFonts.openSans(fontSize: 13)),
                items: _projects.map((p) => DropdownMenuItem(
                  value: p.id,
                  child: Text(p.name, style: GoogleFonts.openSans(fontSize: 13)),
                )).toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _selectedProjectId = v);
                    _loadSprintsAndBoard();
                  }
                },
                underline: const SizedBox.shrink(),
                isDense: true,
              ),
            ),
          if (_activeSprintName != null) ...[
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.success.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(_activeSprintName!, style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.success)),
                ],
              ),
            ),
          ],
          const Spacer(),
          if (!_loading)
            Text('$totalStories stories', style: GoogleFonts.openSans(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(width: 12),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadSprintsAndBoard,
          ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    if (_err != null) return Center(child: Text(_err!, style: GoogleFonts.openSans(color: AppColors.danger)));
    if (_selectedProjectId == null) {
      return Center(child: Text('Select a project to view its Kanban board.',
          style: GoogleFonts.openSans(color: AppColors.textMuted)));
    }
    if (_activeSprintId == null) {
      return Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flash_off_rounded, size: 48, color: AppColors.textMuted.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text('No active sprint', style: GoogleFonts.openSans(color: AppColors.textMuted, fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Start a sprint from the Sprints page to see stories here', style: GoogleFonts.openSans(color: AppColors.textMuted, fontSize: 12)),
        ],
      ));
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _columns.map((col) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: _buildColumn(col, _board[col] ?? []),
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildColumn(String status, List<Story> stories) {
    final color = StatusColors.forStatus(status);
    final label = StatusColors.labelForStatus(status);

    return DragTarget<Story>(
      onAcceptWithDetails: (details) => _moveStory(details.data, status),
      builder: (context, candidateData, rejectedData) {
        final isHovered = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: isHovered ? color.withOpacity(0.06) : const Color(0xFFF0EBE0),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isHovered ? color : AppColors.border,
              width: isHovered ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(11),
                    topRight: Radius.circular(11),
                  ),
                ),
                child: Row(
                  children: [
                    Container(width: 10, height: 10,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text(label, style: GoogleFonts.openSans(
                        fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.textPrimary)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('${stories.length}',
                          style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: stories.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text('Drop stories here',
                            style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textMuted)),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(8),
                        children: stories.map((s) => _storyCard(s, color)).toList(),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _storyCard(Story s, Color colColor) {
    return Draggable<Story>(
      data: s,
      feedback: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 200,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.gold.withOpacity(0.4)),
          ),
          child: Text(s.title, style: GoogleFonts.openSans(fontSize: 12)),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.4,
        child: _storyCardContent(s, colColor),
      ),
      child: GestureDetector(
        onTap: () => _showStoryDetail(s),
        child: _storyCardContent(s, colColor),
      ),
    );
  }

  Widget _storyCardContent(Story s, Color colColor) {
    final priorityColor = s.priority == 'critical' ? AppColors.danger
        : s.priority == 'high' ? AppColors.warning
        : s.priority == 'medium' ? AppColors.info
        : AppColors.textSecondary;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: s.hasBugs ? AppColors.danger.withOpacity(0.3) : AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (s.hasBugs)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(Icons.bug_report_rounded, size: 12, color: AppColors.danger),
                  const SizedBox(width: 4),
                  Text('HAS BUGS', style: GoogleFonts.openSans(fontSize: 8, fontWeight: FontWeight.w800, color: AppColors.danger, letterSpacing: 0.5)),
                ],
              ),
            ),
          Text(
            s.title,
            style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          if (s.description != null && s.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(s.description!, style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted),
                maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (s.storyPoints != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${s.storyPoints} pts',
                    style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.gold),
                  ),
                ),
              if (s.priority != null) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: priorityColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    s.priority!.toUpperCase(),
                    style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: priorityColor),
                  ),
                ),
              ],
              const Spacer(),
              Icon(Icons.open_in_new_rounded, size: 12, color: AppColors.textMuted),
            ],
          ),
        ],
      ),
    );
  }

  void _showStoryDetail(Story s) {
    final user = context.read<AuthProvider>().user!;
    final isQA = user.isQA;
    final isDev = user.isDeveloper;
    final canMoveForward = isDev || user.isAdmin || user.isProductOwner;
    final canReportBug = isQA || user.isAdmin;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 520,
          constraints: const BoxConstraints(maxHeight: 600),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                  decoration: BoxDecoration(
                    color: StatusColors.forStatus(s.status).withOpacity(0.08),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: StatusColors.forStatus(s.status).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(StatusColors.labelForStatus(s.status).toUpperCase(),
                          style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: StatusColors.forStatus(s.status))),
                      ),
                      const Spacer(),
                      if (s.hasBugs)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.bug_report_rounded, size: 12, color: AppColors.danger),
                              const SizedBox(width: 4),
                              Text('BUG LINKED', style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.danger)),
                            ],
                          ),
                        ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => Navigator.pop(ctx),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.title, style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      if (s.description != null && s.description!.isNotEmpty) ...[
                        Text(s.description!, style: GoogleFonts.openSans(fontSize: 13, color: AppColors.textSecondary, height: 1.5)),
                        const SizedBox(height: 16),
                      ],
                      Row(
                        children: [
                          if (s.storyPoints != null) _detailChip(Icons.star_rounded, '${s.storyPoints} Points', AppColors.gold),
                          if (s.priority != null) ...[
                            const SizedBox(width: 8),
                            _detailChip(
                              Icons.flag_rounded,
                              s.priority!.toUpperCase(),
                              s.priority == 'critical' ? AppColors.danger : s.priority == 'high' ? AppColors.warning : AppColors.info,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 16),
                      Text('ACTIONS', style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textMuted, letterSpacing: 1.5)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (s.status == 'todo' && (canMoveForward || isDev))
                            _actionButton('Start Work', Icons.play_arrow_rounded, AppColors.statusProgress, () {
                              Navigator.pop(ctx);
                              _moveStory(s, 'in_progress');
                            }),
                          if (s.status == 'in_progress' && (canMoveForward || isDev))
                            _actionButton('Send to Testing', Icons.science_rounded, AppColors.statusTesting, () {
                              Navigator.pop(ctx);
                              _moveStory(s, 'testing');
                            }),
                          if (s.status == 'testing' && (isQA || user.isAdmin || user.isProductOwner))
                            _actionButton('Approve to Done', Icons.check_circle_rounded, AppColors.success, () {
                              Navigator.pop(ctx);
                              _moveStory(s, 'done');
                            }),
                          if (s.status == 'testing' && canReportBug)
                            _actionButton('Report Bug', Icons.bug_report_rounded, AppColors.danger, () {
                              Navigator.pop(ctx);
                              _showReportBugDialog(s);
                            }),
                          if (s.status == 'done' && (user.isAdmin || user.isProductOwner))
                            _actionButton('Reopen', Icons.replay_rounded, AppColors.textSecondary, () {
                              Navigator.pop(ctx);
                              _moveStory(s, 'todo');
                            }),
                        ],
                      ),
                      if (isDev && (s.status == 'in_progress' || s.status == 'todo')) ...[
                        const SizedBox(height: 20),
                        const Divider(),
                        const SizedBox(height: 12),
                        Text('ATTACHMENTS', style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textMuted, letterSpacing: 1.5)),
                        const SizedBox(height: 12),
                        _actionButton('Add GitHub Link', Icons.code_rounded, const Color(0xFF333333), () {
                          Navigator.pop(ctx);
                          _showGitHubLinkDialog(s);
                        }),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  Widget _actionButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showReportBugDialog(Story s) {
    final user = context.read<AuthProvider>().user!;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String severity = 'medium';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.bug_report_rounded, color: AppColors.danger, size: 22),
              const SizedBox(width: 8),
              Expanded(child: Text('Report Bug on "${s.title}"', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, fontSize: 16))),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.danger.withOpacity(0.1)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 14, color: AppColors.danger),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'This story will be returned to To Do with a bug label.',
                          style: GoogleFonts.openSans(fontSize: 11, color: AppColors.danger),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Bug Title', prefixIcon: Icon(Icons.title_rounded, size: 18)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Steps to Reproduce', prefixIcon: Icon(Icons.list_rounded, size: 18)),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: severity,
                  decoration: const InputDecoration(labelText: 'Severity', prefixIcon: Icon(Icons.warning_rounded, size: 18)),
                  items: ['low', 'medium', 'high', 'critical'].map((sv) =>
                    DropdownMenuItem(value: sv, child: Text(sv.toUpperCase(), style: GoogleFonts.openSans(fontSize: 13)))).toList(),
                  onChanged: (v) { if (v != null) setS(() => severity = v); },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton.icon(
              icon: const Icon(Icons.bug_report_rounded, size: 16),
              label: const Text('Report Bug'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                try {
                  await _api.post('/bugs', {
                    'title': titleCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'severity': severity,
                    'storyId': s.id,
                    'projectId': s.projectId,
                    'reportedById': user.id,
                    'status': 'open',
                  });
                  await _api.patch('/stories/${s.id}', {'status': 'todo'});
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    _loadBoard();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Bug reported. Story returned to To Do.'), backgroundColor: AppColors.danger),
                    );
                  }
                } catch (e) {
                  if (ctx.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showGitHubLinkDialog(Story s) {
    final linkCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add GitHub Link', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700, fontSize: 18)),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: linkCtrl,
            decoration: const InputDecoration(
              labelText: 'GitHub PR / Branch URL',
              hintText: 'https://github.com/org/repo/pull/123',
              prefixIcon: Icon(Icons.code_rounded, size: 18),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton.icon(
            icon: const Icon(Icons.link_rounded, size: 16),
            label: const Text('Save Link'),
            onPressed: () async {
              if (linkCtrl.text.trim().isEmpty) return;
              try {
                await _api.patch('/stories/${s.id}', {'githubUrl': linkCtrl.text.trim()});
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('GitHub link saved'), backgroundColor: AppColors.success),
                  );
                }
              } catch (e) {
                if (ctx.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
          ),
        ],
      ),
    );
  }
}
