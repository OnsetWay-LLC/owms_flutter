import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class EpicsScreen extends StatefulWidget {
  const EpicsScreen({super.key});

  @override
  State<EpicsScreen> createState() => _EpicsScreenState();
}

class _EpicsScreenState extends State<EpicsScreen> {
  final _api = ApiService();
  List<Epic> _epics = [];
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
          _loadEpics();
        } else {
          _loading = false;
        }
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  Future<void> _loadEpics() async {
    if (_selectedProjectId == null) return;
    setState(() => _loading = true);
    try {
      final data = await _api.get('/epics?projectId=$_selectedProjectId');
      if (!mounted) return;
      setState(() {
        _epics = data is List
            ? data.map((e) => Epic.fromJson(e as Map<String, dynamic>)).toList()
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
          Text('Epics', style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(width: 20),
          if (_projects.isNotEmpty)
            DropdownButton<int>(
              value: _selectedProjectId,
              items: _projects.map((p) => DropdownMenuItem(
                value: p.id, child: Text(p.name, style: GoogleFonts.openSans(fontSize: 13)))).toList(),
              onChanged: (v) {
                if (v != null) { setState(() => _selectedProjectId = v); _loadEpics(); }
              },
              underline: Container(height: 1, color: AppColors.border),
            ),
          const Spacer(),
          ElevatedButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('New Epic'),
            onPressed: () => _showCreateDialog(context),
          ),
          const SizedBox(width: 8),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadEpics),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    if (_err != null) return Center(child: Text(_err!, style: GoogleFonts.openSans(color: AppColors.danger)));
    if (_epics.isEmpty) {
      return Center(child: Text('No epics yet', style: GoogleFonts.openSans(color: AppColors.textMuted)));
    }

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final cols = constraints.maxWidth > 800 ? 3 : constraints.maxWidth > 500 ? 2 : 1;
        return GridView.builder(
          padding: const EdgeInsets.all(24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 1.8,
          ),
          itemCount: _epics.length,
          itemBuilder: (_, i) => _epicCard(_epics[i]),
        );
      },
    );
  }

  Widget _epicCard(Epic e) {
    final epicColor = e.color != null
        ? Color(int.tryParse('0xFF${e.color!.replaceAll('#', '')}') ?? 0xFFD4AF37)
        : AppColors.gold;
    final statusColor = e.status == 'done' ? AppColors.success
        : e.status == 'in_progress' ? AppColors.statusProgress
        : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          top: BorderSide(color: epicColor, width: 3),
          left: BorderSide(color: AppColors.border),
          right: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10, height: 10,
                decoration: BoxDecoration(color: epicColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  e.title,
                  style: GoogleFonts.openSans(fontWeight: FontWeight.w700, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  e.status.toUpperCase(),
                  style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: statusColor),
                ),
              ),
            ],
          ),
          if (e.description != null && e.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              e.description!,
              style: GoogleFonts.openSans(fontSize: 12, color: AppColors.textSecondary),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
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
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('New Epic', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Epic Title')),
            const SizedBox(height: 12),
            TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              try {
                await _api.post('/epics', {
                  'title': titleCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'projectId': _selectedProjectId,
                  'status': 'open',
                });
                if (context.mounted) { Navigator.pop(context); _loadEpics(); }
              } catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}
