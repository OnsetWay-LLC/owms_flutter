import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  final _api = ApiService();
  List<Map<String, dynamic>> _files = [];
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
          _loadFiles();
        } else {
          _loading = false;
        }
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  Future<void> _loadFiles() async {
    if (_selectedProjectId == null) return;
    setState(() => _loading = true);
    try {
      final data = await _api.get('/files?projectId=$_selectedProjectId');
      if (!mounted) return;
      setState(() {
        _files = data is List
            ? data.cast<Map<String, dynamic>>()
            : [];
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  IconData _iconForType(String? mimeType) {
    if (mimeType == null) return Icons.insert_drive_file_rounded;
    if (mimeType.startsWith('image/')) return Icons.image_rounded;
    if (mimeType.startsWith('video/')) return Icons.videocam_rounded;
    if (mimeType.contains('pdf')) return Icons.picture_as_pdf_rounded;
    if (mimeType.contains('word') || mimeType.contains('document')) return Icons.description_rounded;
    if (mimeType.contains('sheet') || mimeType.contains('excel')) return Icons.table_chart_rounded;
    if (mimeType.contains('zip') || mimeType.contains('archive')) return Icons.archive_rounded;
    return Icons.insert_drive_file_rounded;
  }

  Color _colorForType(String? mimeType) {
    if (mimeType == null) return AppColors.textSecondary;
    if (mimeType.startsWith('image/')) return AppColors.statusProgress;
    if (mimeType.startsWith('video/')) return AppColors.statusTesting;
    if (mimeType.contains('pdf')) return AppColors.danger;
    if (mimeType.contains('word') || mimeType.contains('document')) return AppColors.info;
    if (mimeType.contains('sheet') || mimeType.contains('excel')) return AppColors.success;
    return AppColors.gold;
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
          Text('Files', style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(width: 20),
          if (_projects.isNotEmpty)
            DropdownButton<int>(
              value: _selectedProjectId,
              items: _projects.map((p) => DropdownMenuItem(
                value: p.id, child: Text(p.name, style: GoogleFonts.openSans(fontSize: 13)))).toList(),
              onChanged: (v) {
                if (v != null) { setState(() => _selectedProjectId = v); _loadFiles(); }
              },
              underline: Container(height: 1, color: AppColors.border),
            ),
          const Spacer(),
          Text(
            '${_files.length} files',
            style: GoogleFonts.openSans(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(width: 12),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadFiles),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    if (_err != null) return Center(child: Text(_err!, style: GoogleFonts.openSans(color: AppColors.danger)));
    if (_files.isEmpty) {
      return Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.folder_open_rounded, size: 52, color: AppColors.textMuted.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text('No files uploaded', style: GoogleFonts.openSans(color: AppColors.textMuted)),
          const SizedBox(height: 6),
          Text('Files can be uploaded via the web interface',
            style: GoogleFonts.openSans(color: AppColors.textMuted, fontSize: 11)),
        ],
      ));
    }

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final cols = constraints.maxWidth > 900 ? 4 : constraints.maxWidth > 600 ? 3 : 2;
        return GridView.builder(
          padding: const EdgeInsets.all(24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.2,
          ),
          itemCount: _files.length,
          itemBuilder: (_, i) => _fileCard(_files[i]),
        );
      },
    );
  }

  Widget _fileCard(Map<String, dynamic> f) {
    final mime = f['mimeType'] as String?;
    final color = _colorForType(mime);
    final icon = _iconForType(mime);
    final name = f['originalName'] ?? f['fileName'] ?? 'Unnamed';
    final size = f['fileSize'];
    final sizeStr = size != null ? _formatSize(size as int) : '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          if (sizeStr.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(sizeStr, style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted)),
          ],
        ],
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
