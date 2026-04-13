import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';

class BugsScreen extends StatefulWidget {
  const BugsScreen({super.key});

  @override
  State<BugsScreen> createState() => _BugsScreenState();
}

class _BugsScreenState extends State<BugsScreen> {
  final _api = ApiService();
  List<Bug> _bugs = [];
  List<Project> _projects = [];
  List<Story> _stories = [];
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
          ? '/bugs?projectId=$_selectedProjectId'
          : '/bugs?projectId=$_selectedProjectId&status=$_filterStatus';
      final results = await Future.wait([
        _api.get(url),
        _api.get('/stories?projectId=$_selectedProjectId'),
      ]);
      if (!mounted) return;
      setState(() {
        _bugs = results[0] is List
            ? (results[0] as List).map((e) => Bug.fromJson(e as Map<String, dynamic>)).toList()
            : [];
        _stories = results[1] is List
            ? (results[1] as List).map((e) => Story.fromJson(e as Map<String, dynamic>)).toList()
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
    final user = context.read<AuthProvider>().user!;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text('Bugs', style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700)),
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
          Text('${_bugs.length} bugs', style: GoogleFonts.openSans(color: AppColors.textSecondary, fontSize: 12)),
          const SizedBox(width: 12),
          if (user.isQA || user.isAdmin)
            ElevatedButton.icon(
              icon: const Icon(Icons.bug_report_rounded, size: 16),
              label: const Text('Report Bug'),
              onPressed: () => _showCreateDialog(context, user),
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
          for (final s in ['all', 'open', 'in_progress', 'resolved', 'closed'])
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
          const Spacer(),
          _severityLegend('critical', AppColors.danger),
          const SizedBox(width: 8),
          _severityLegend('high', const Color(0xFFEA580C)),
          const SizedBox(width: 8),
          _severityLegend('medium', AppColors.warning),
          const SizedBox(width: 8),
          _severityLegend('low', AppColors.textSecondary),
        ],
      ),
    );
  }

  Widget _severityLegend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label.toUpperCase(), style: GoogleFonts.openSans(fontSize: 9, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    if (_err != null) return Center(child: Text(_err!, style: GoogleFonts.openSans(color: AppColors.danger)));
    if (_bugs.isEmpty) {
      return Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, size: 48, color: AppColors.success.withOpacity(0.4)),
          const SizedBox(height: 12),
          Text('No bugs found', style: GoogleFonts.openSans(color: AppColors.textMuted)),
          const SizedBox(height: 4),
          Text('Clean code!', style: GoogleFonts.openSans(color: AppColors.textMuted, fontSize: 11)),
        ],
      ));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _bugs.length,
      itemBuilder: (_, i) => _bugCard(_bugs[i]),
    );
  }

  Widget _bugCard(Bug b) {
    final sevColor = b.severity == 'critical' ? AppColors.danger
        : b.severity == 'high' ? const Color(0xFFEA580C)
        : b.severity == 'medium' ? AppColors.warning
        : AppColors.textSecondary;
    final statusColor = StatusColors.forStatus(b.status);

    final linkedStory = b.storyId != null
        ? _stories.where((s) => s.id == b.storyId).firstOrNull
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.severity == 'critical' ? AppColors.danger.withOpacity(0.3) : AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 4)],
      ),
      child: Column(
        children: [
          if (b.severity == 'critical')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.08),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(9),
                  topRight: Radius.circular(9),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_rounded, size: 12, color: AppColors.danger),
                  const SizedBox(width: 4),
                  Text('CRITICAL', style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.danger, letterSpacing: 1)),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: sevColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.bug_report_rounded, color: sevColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.title, style: GoogleFonts.openSans(fontWeight: FontWeight.w600, fontSize: 13)),
                      if (b.description != null && b.description!.isNotEmpty)
                        Text(b.description!, style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textMuted),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      Row(
                        children: [
                          if (b.createdAt != null) ...[
                            Icon(Icons.access_time, size: 10, color: AppColors.textMuted),
                            const SizedBox(width: 3),
                            Text(b.createdAt!.split('T').first,
                              style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted)),
                          ],
                          if (linkedStory != null) ...[
                            const SizedBox(width: 10),
                            Icon(Icons.link_rounded, size: 12, color: AppColors.info),
                            const SizedBox(width: 3),
                            Text(linkedStory.title,
                              style: GoogleFonts.openSans(fontSize: 10, color: AppColors.info, fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: sevColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(b.severity.toUpperCase(),
                        style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w800, color: sevColor)),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(StatusColors.labelForStatus(b.status),
                        style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: statusColor)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context, User user) async {
    if (_selectedProjectId == null) return;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String severity = 'medium';
    int? storyId;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.bug_report_rounded, color: AppColors.danger, size: 22),
              const SizedBox(width: 8),
              Text('Report Bug', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700)),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Bug Title',
                    hintText: 'Describe the issue briefly',
                    prefixIcon: Icon(Icons.title_rounded, size: 18),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Steps to reproduce, expected vs actual behavior...',
                    prefixIcon: Icon(Icons.notes_rounded, size: 18),
                  ),
                  maxLines: 4,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: severity,
                  decoration: const InputDecoration(
                    labelText: 'Severity',
                    prefixIcon: Icon(Icons.warning_rounded, size: 18),
                  ),
                  items: ['low', 'medium', 'high', 'critical'].map((s) {
                    final c = s == 'critical' ? AppColors.danger
                        : s == 'high' ? const Color(0xFFEA580C)
                        : s == 'medium' ? AppColors.warning
                        : AppColors.textSecondary;
                    return DropdownMenuItem(
                      value: s,
                      child: Row(
                        children: [
                          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
                          const SizedBox(width: 8),
                          Text(s.toUpperCase(), style: GoogleFonts.openSans(fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (v) { if (v != null) setS(() => severity = v); },
                ),
                const SizedBox(height: 12),
                if (_stories.isNotEmpty)
                  DropdownButtonFormField<int?>(
                    value: storyId,
                    decoration: const InputDecoration(
                      labelText: 'Linked Story (optional)',
                      prefixIcon: Icon(Icons.link_rounded, size: 18),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('No linked story')),
                      ..._stories.map((s) => DropdownMenuItem<int?>(
                        value: s.id,
                        child: Text(s.title, style: GoogleFonts.openSans(fontSize: 13), overflow: TextOverflow.ellipsis),
                      )),
                    ],
                    onChanged: (v) => setS(() => storyId = v),
                    isExpanded: true,
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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
                    'projectId': _selectedProjectId,
                    'severity': severity,
                    'status': 'open',
                    'reportedById': user.id,
                    if (storyId != null) 'storyId': storyId,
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
