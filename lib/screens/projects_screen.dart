import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final _api = ApiService();
  List<Project> _projects = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await _api.get('/projects');
      if (!mounted) return;
      setState(() {
        _projects = data is List
            ? data.map((e) => Project.fromJson(e as Map<String, dynamic>)).toList()
            : (data as Map)['data'] != null
                ? (data['data'] as List).map((e) => Project.fromJson(e as Map<String, dynamic>)).toList()
                : [];
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().user!;
    final canCreate = user.isAdmin || user.isProductOwner;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(canCreate),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _header(bool canCreate) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text(
            'Projects',
            style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${_projects.length}',
              style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gold),
            ),
          ),
          const Spacer(),
          if (canCreate)
            ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('New Project'),
              onPressed: () => _showCreateDialog(context),
            ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () { setState(() => _loading = true); _load(); },
          ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    if (_err != null) return Center(child: Text(_err!, style: GoogleFonts.openSans(color: AppColors.danger)));
    if (_projects.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_off_rounded, size: 48, color: AppColors.textMuted.withOpacity(0.4)),
            const SizedBox(height: 12),
            Text('No projects yet', style: GoogleFonts.openSans(color: AppColors.textMuted, fontSize: 15)),
            const SizedBox(height: 4),
            Text('Create your first project to get started', style: GoogleFonts.openSans(color: AppColors.textMuted, fontSize: 11)),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final cols = constraints.maxWidth > 900 ? 3 : constraints.maxWidth > 600 ? 2 : 1;
        return GridView.builder(
          padding: const EdgeInsets.all(24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.5,
          ),
          itemCount: _projects.length,
          itemBuilder: (_, i) => _projectCard(_projects[i]),
        );
      },
    );
  }

  Widget _projectCard(Project p) {
    final statusColor = p.status == 'active' ? AppColors.success
        : p.status == 'completed' ? AppColors.info
        : AppColors.textSecondary;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.sidebarDark, const Color(0xFF2A2A2A)],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(11),
                topRight: Radius.circular(11),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34, height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.folder_rounded, color: AppColors.gold, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    p.name,
                    style: GoogleFonts.openSans(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    p.status.toUpperCase(),
                    style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: statusColor),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.description != null && p.description!.isNotEmpty)
                    Text(
                      p.description!,
                      style: GoogleFonts.openSans(fontSize: 12, color: AppColors.textSecondary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const Spacer(),
                  if (p.startDate != null || p.endDate != null)
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 11, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          '${p.startDate?.split('T').first ?? '?'} - ${p.endDate?.split('T').first ?? '?'}',
                          style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final repoCtrl = TextEditingController();
    DateTime? startDate = DateTime.now();
    DateTime? endDate;
    List<User> allUsers = [];
    List<int> selectedMemberIds = [];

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
          title: Text('New Project', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Project Name', prefixIcon: Icon(Icons.folder_rounded, size: 18)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Description', prefixIcon: Icon(Icons.notes_rounded, size: 18)),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: repoCtrl,
                    decoration: const InputDecoration(
                      labelText: 'GitHub Repository URL (optional)',
                      hintText: 'https://github.com/org/repo',
                      prefixIcon: Icon(Icons.code_rounded, size: 18),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(context: ctx, initialDate: startDate ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2030));
                            if (picked != null) setS(() => startDate = picked);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: 'Start Date', prefixIcon: Icon(Icons.calendar_today, size: 16)),
                            child: Text(
                              startDate != null ? startDate!.toIso8601String().split('T').first : 'Select...',
                              style: GoogleFonts.openSans(fontSize: 13),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(context: ctx, initialDate: endDate ?? DateTime.now().add(const Duration(days: 90)), firstDate: DateTime(2020), lastDate: DateTime(2030));
                            if (picked != null) setS(() => endDate = picked);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: 'End Date', prefixIcon: Icon(Icons.calendar_today, size: 16)),
                            child: Text(
                              endDate != null ? endDate!.toIso8601String().split('T').first : 'Select...',
                              style: GoogleFonts.openSans(fontSize: 13, color: endDate != null ? AppColors.textPrimary : AppColors.textMuted),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Team Members', style: GoogleFonts.openSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  ),
                  const SizedBox(height: 8),
                  if (allUsers.isEmpty)
                    Text('No users found', style: GoogleFonts.openSans(fontSize: 12, color: AppColors.textMuted))
                  else
                    Container(
                      constraints: const BoxConstraints(maxHeight: 180),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: allUsers.length,
                        itemBuilder: (_, i) {
                          final u = allUsers[i];
                          final selected = selectedMemberIds.contains(u.id);
                          return CheckboxListTile(
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: AppColors.gold,
                            value: selected,
                            onChanged: (v) {
                              setS(() {
                                if (v == true) {
                                  selectedMemberIds.add(u.id);
                                } else {
                                  selectedMemberIds.remove(u.id);
                                }
                              });
                            },
                            title: Text(u.name, style: GoogleFonts.openSans(fontSize: 13)),
                            subtitle: Text(u.jobPosition.replaceAll('_', ' '), style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted)),
                          );
                        },
                      ),
                    ),
                  if (selectedMemberIds.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: selectedMemberIds.map((id) {
                          final u = allUsers.firstWhere((u) => u.id == id);
                          return Chip(
                            label: Text(u.name, style: GoogleFonts.openSans(fontSize: 11)),
                            deleteIcon: const Icon(Icons.close, size: 14),
                            onDeleted: () => setS(() => selectedMemberIds.remove(id)),
                            backgroundColor: AppColors.gold.withOpacity(0.1),
                            side: BorderSide.none,
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Create Project'),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                try {
                  await _api.post('/projects', {
                    'name': nameCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'status': 'active',
                    if (repoCtrl.text.trim().isNotEmpty) 'githubUrl': repoCtrl.text.trim(),
                    if (startDate != null) 'startDate': startDate!.toIso8601String().split('T').first,
                    if (endDate != null) 'endDate': endDate!.toIso8601String().split('T').first,
                    if (selectedMemberIds.isNotEmpty) 'memberIds': selectedMemberIds,
                  });
                  if (context.mounted) {
                    Navigator.pop(context);
                    setState(() => _loading = true);
                    _load();
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.toString())),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
