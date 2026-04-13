import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _api = ApiService();
  DashboardKpi? _kpi;
  List<Project> _projects = [];
  List<Bug> _bugs = [];
  List<AppTask> _myTasks = [];
  List<Story> _myStories = [];
  List<Map<String, dynamic>> _projectProgress = [];
  List<Map<String, dynamic>> _employeePerf = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = context.read<AuthProvider>().user;
    try {
      final futures = <Future>[
        _api.get('/dashboard/kpis'),
        _api.get('/projects'),
        _api.get('/bugs'),
        _api.get('/dashboard/project-progress').catchError((_) => <dynamic>[]),
        _api.get('/dashboard/employee-performance').catchError((_) => <dynamic>[]),
      ];
      if (user != null && (user.isDeveloper || user.isQA)) {
        futures.add(_api.get('/tasks?assigneeId=${user.id}').catchError((_) => <dynamic>[]));
        futures.add(_api.get('/stories').catchError((_) => <dynamic>[]));
      }

      final results = await Future.wait(futures);

      if (!mounted) return;
      setState(() {
        if (results[0] != null) _kpi = DashboardKpi.fromJson(results[0] as Map<String, dynamic>);
        if (results[1] != null) {
          final r1 = results[1];
          _projects = r1 is List
              ? r1.map((e) => Project.fromJson(e as Map<String, dynamic>)).toList()
              : [];
        }
        if (results[2] != null) {
          final r2 = results[2];
          _bugs = r2 is List
              ? r2.map((e) => Bug.fromJson(e as Map<String, dynamic>)).toList()
              : [];
        }
        if (results[3] is List) {
          _projectProgress = (results[3] as List).map((e) => e as Map<String, dynamic>).toList();
        }
        if (results[4] is List) {
          _employeePerf = (results[4] as List).map((e) => e as Map<String, dynamic>).toList();
        }
        if (results.length > 5 && results[5] is List) {
          _myTasks = (results[5] as List).map((e) => AppTask.fromJson(e as Map<String, dynamic>)).toList();
        }
        if (results.length > 6 && results[6] is List) {
          _myStories = (results[6] as List).map((e) => Story.fromJson(e as Map<String, dynamic>)).toList();
        }
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final greeting = _getGreeting();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : _err != null
              ? Center(child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 48),
                    const SizedBox(height: 12),
                    Text(_err!, style: GoogleFonts.openSans(color: AppColors.danger, fontSize: 13)),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () { setState(() { _loading = true; _err = null; }); _load(); },
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Retry'),
                    ),
                  ],
                ))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.gold,
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(child: _welcomeHeader(user, greeting)),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate(_buildDashboardContent(user)),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  List<Widget> _buildDashboardContent(User? user) {
    if (user == null) return [];

    if (user.isAdmin) return _adminDashboard();
    if (user.isProductOwner) return _poDashboard();
    if (user.isDeveloper) return _devDashboard(user);
    if (user.isQA) return _qaDashboard(user);
    return _devDashboard(user);
  }

  List<Widget> _adminDashboard() {
    return [
      if (_kpi != null) _kpiCards(),
      const SizedBox(height: 24),
      _statsRow(),
      const SizedBox(height: 24),
      _twoColumnSection(),
      const SizedBox(height: 24),
      if (_employeePerf.isNotEmpty) _teamPerformanceSection(),
    ];
  }

  List<Widget> _poDashboard() {
    final kpi = _kpi;
    return [
      if (kpi != null) ...[
        _sectionTitle('Agile Overview'),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 2.0,
          children: [
            _buildKpiCard(_KpiItem('Active Sprints', kpi.activeSprints, Icons.flash_on_rounded, AppColors.gold, 0, '')),
            _buildKpiCard(_KpiItem('Stories', kpi.totalStories, Icons.menu_book_rounded, const Color(0xFF8B5CF6), kpi.completedStories, 'done')),
            _buildKpiCard(_KpiItem('Open Bugs', kpi.openBugs, Icons.bug_report_rounded, AppColors.danger, 0, '')),
            _buildKpiCard(_KpiItem('Projects', kpi.totalProjects, Icons.folder_rounded, const Color(0xFF3B82F6), kpi.activeProjects, 'active')),
          ],
        ),
      ],
      const SizedBox(height: 24),
      _statsRow(),
      const SizedBox(height: 24),
      _twoColumnSection(),
      const SizedBox(height: 24),
      if (_employeePerf.isNotEmpty) _teamPerformanceSection(),
    ];
  }

  List<Widget> _devDashboard(User user) {
    final assigned = _myTasks.length;
    final completed = _myTasks.where((t) => t.status == 'done').length;
    final inProgress = _myTasks.where((t) => t.status == 'in_progress').length;
    final pending = _myTasks.where((t) => t.status == 'todo').length;

    return [
      _sectionTitle('My Work Summary'),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 2.0,
        children: [
          _buildKpiCard(_KpiItem('Assigned Tasks', assigned, Icons.assignment_rounded, const Color(0xFF3B82F6), 0, '')),
          _buildKpiCard(_KpiItem('Completed', completed, Icons.check_circle_rounded, AppColors.success, 0, '')),
          _buildKpiCard(_KpiItem('In Progress', inProgress, Icons.pending_rounded, AppColors.gold, 0, '')),
          _buildKpiCard(_KpiItem('To Do', pending, Icons.radio_button_unchecked, AppColors.textSecondary, 0, '')),
        ],
      ),
      const SizedBox(height: 24),
      if (assigned > 0) ...[
        _progressCard('My Task Completion', assigned > 0 ? completed / assigned : 0.0, AppColors.success, '$completed/$assigned'),
        const SizedBox(height: 24),
      ],
      _sectionTitle('My Recent Tasks'),
      const SizedBox(height: 12),
      if (_myTasks.isEmpty)
        _emptyState('No tasks assigned to you yet', Icons.assignment_rounded)
      else
        ..._myTasks.take(8).map((t) => _myTaskRow(t)),
    ];
  }

  List<Widget> _qaDashboard(User user) {
    final myBugs = _bugs.where((b) => b.reportedById == user.id).toList();
    final testingStories = _myStories.where((s) => s.status == 'testing').toList();
    final storiesWithBugs = _myStories.where((s) => s.hasBugs).toList();

    return [
      _sectionTitle('QA Overview'),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 2.0,
        children: [
          _buildKpiCard(_KpiItem('In Testing', testingStories.length, Icons.science_rounded, AppColors.statusTesting, 0, '')),
          _buildKpiCard(_KpiItem('Bugs Reported', myBugs.length, Icons.bug_report_rounded, AppColors.danger, myBugs.where((b) => b.status == 'open').length, 'open')),
          _buildKpiCard(_KpiItem('Stories w/ Bugs', storiesWithBugs.length, Icons.warning_rounded, AppColors.warning, 0, '')),
          _buildKpiCard(_KpiItem('Total Bugs', _bugs.length, Icons.pest_control_rounded, const Color(0xFFEA580C), 0, '')),
        ],
      ),
      const SizedBox(height: 24),
      _sectionTitle('Stories Awaiting Testing'),
      const SizedBox(height: 12),
      if (testingStories.isEmpty)
        _emptyState('No stories in testing', Icons.check_circle_outline_rounded)
      else
        ...testingStories.take(8).map((s) => _testingStoryRow(s)),
      const SizedBox(height: 24),
      _sectionTitle('My Recent Bug Reports'),
      const SizedBox(height: 12),
      if (myBugs.isEmpty)
        _emptyState('No bugs reported yet', Icons.check_circle_outline_rounded)
      else
        ...myBugs.take(6).map((b) => _bugRow(b)),
    ];
  }

  Widget _myTaskRow(AppTask t) {
    final statusColor = StatusColors.forStatus(t.status);
    final isDone = t.status == 'done';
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
          Container(
            width: 20, height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDone ? AppColors.success : Colors.transparent,
              border: Border.all(color: isDone ? AppColors.success : AppColors.border, width: 2),
            ),
            child: isDone ? const Icon(Icons.check, size: 10, color: Colors.white) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              t.title,
              style: GoogleFonts.openSans(
                fontSize: 13, fontWeight: FontWeight.w600,
                decoration: isDone ? TextDecoration.lineThrough : null,
                color: isDone ? AppColors.textMuted : AppColors.textPrimary,
              ),
            ),
          ),
          if (t.dueDate != null) ...[
            Icon(Icons.calendar_today_rounded, size: 10, color: AppColors.textMuted),
            const SizedBox(width: 4),
            Text(t.dueDate!.split('T').first, style: GoogleFonts.openSans(fontSize: 10, color: AppColors.textMuted)),
            const SizedBox(width: 8),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(5)),
            child: Text(StatusColors.labelForStatus(t.status), style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: statusColor)),
          ),
        ],
      ),
    );
  }

  Widget _testingStoryRow(Story s) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: s.hasBugs ? AppColors.danger.withOpacity(0.3) : AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 8, height: 40,
            decoration: BoxDecoration(color: AppColors.statusTesting, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title, style: GoogleFonts.openSans(fontSize: 13, fontWeight: FontWeight.w600)),
                if (s.description != null)
                  Text(s.description!, style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (s.storyPoints != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: AppColors.gold.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
              child: Text('${s.storyPoints} pts', style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.gold)),
            ),
            const SizedBox(width: 6),
          ],
          if (s.hasBugs) ...[
            const Icon(Icons.bug_report_rounded, size: 14, color: AppColors.danger),
            const SizedBox(width: 4),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(color: AppColors.statusTesting.withOpacity(0.1), borderRadius: BorderRadius.circular(5)),
            child: Text('TESTING', style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.statusTesting)),
          ),
        ],
      ),
    );
  }

  Widget _bugRow(Bug b) {
    final sevColor = b.severity == 'critical' ? AppColors.danger
        : b.severity == 'high' ? AppColors.warning
        : b.severity == 'medium' ? AppColors.info
        : AppColors.textSecondary;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
      child: Row(
        children: [
          Icon(Icons.bug_report_rounded, size: 18, color: sevColor),
          const SizedBox(width: 10),
          Expanded(child: Text(b.title, style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: sevColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
            child: Text(b.severity.toUpperCase(), style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: sevColor)),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(title, style: GoogleFonts.playfairDisplay(fontSize: 18, fontWeight: FontWeight.w700));
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Widget _welcomeHeader(User? user, String greeting) {
    String subtitle = 'Here\'s your workspace overview';
    if (user != null) {
      if (user.isAdmin) subtitle = 'Full system overview and team management';
      else if (user.isProductOwner) subtitle = 'Agile planning and delivery tracking';
      else if (user.isDeveloper) subtitle = 'Your assigned work and progress';
      else if (user.isQA) subtitle = 'Testing queue and bug reports';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A1A1A), Color(0xFF2A2520)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting, ${user?.name.split(' ').first ?? 'User'}',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: GoogleFonts.openSans(fontSize: 13, color: Colors.white54)),
              ],
            ),
          ),
          if (user != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                user.roleDisplay,
                style: GoogleFonts.openSans(color: AppColors.gold, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1),
              ),
            ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.gold.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.calendar_today_rounded, color: AppColors.gold, size: 14),
                const SizedBox(width: 8),
                Text(
                  _formatDate(DateTime.now()),
                  style: GoogleFonts.openSans(color: AppColors.gold, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  Widget _kpiCards() {
    final kpi = _kpi!;
    final items = [
      _KpiItem('Projects', kpi.totalProjects, Icons.folder_rounded, const Color(0xFF3B82F6), kpi.activeProjects, 'active'),
      _KpiItem('Stories', kpi.totalStories, Icons.menu_book_rounded, const Color(0xFF8B5CF6), kpi.completedStories, 'completed'),
      _KpiItem('Tasks', kpi.totalTasks, Icons.check_box_rounded, const Color(0xFF10B981), kpi.completedTasks, 'completed'),
      _KpiItem('Sprints', kpi.activeSprints, Icons.flash_on_rounded, AppColors.gold, 0, 'active'),
      _KpiItem('Bugs', kpi.openBugs, Icons.bug_report_rounded, const Color(0xFFEF4444), 0, 'open'),
      _KpiItem('Team', kpi.totalUsers, Icons.people_rounded, const Color(0xFF06B6D4), 0, 'members'),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 2.4,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) => _buildKpiCard(items[i]),
    );
  }

  Widget _buildKpiCard(_KpiItem item) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [item.color.withOpacity(0.15), item.color.withOpacity(0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.icon, color: item.color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.value.toString(),
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          if (item.subValue > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: item.color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${item.subValue} ${item.subLabel}',
                style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w600, color: item.color),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statsRow() {
    final kpi = _kpi!;
    final storyPct = kpi.totalStories > 0 ? (kpi.completedStories / kpi.totalStories) : 0.0;
    final taskPct = kpi.totalTasks > 0 ? (kpi.completedTasks / kpi.totalTasks) : 0.0;

    return Row(
      children: [
        Expanded(child: _progressCard('Story Completion', storyPct, const Color(0xFF8B5CF6), '${kpi.completedStories}/${kpi.totalStories}')),
        const SizedBox(width: 14),
        Expanded(child: _progressCard('Task Completion', taskPct, const Color(0xFF10B981), '${kpi.completedTasks}/${kpi.totalTasks}')),
        const SizedBox(width: 14),
        Expanded(child: _progressCard('Bug Resolution', 1.0, const Color(0xFFEF4444), '${kpi.openBugs} open')),
      ],
    );
  }

  Widget _progressCard(String title, double pct, Color color, String detail) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              ),
              Text(detail, style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              backgroundColor: color.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${(pct * 100).toStringAsFixed(0)}%',
            style: GoogleFonts.openSans(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _twoColumnSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: _projectProgressSection()),
        const SizedBox(width: 14),
        Expanded(flex: 2, child: _recentBugsSection()),
      ],
    );
  }

  Widget _projectProgressSection() {
    return _cardWrapper(
      title: 'Project Progress',
      icon: Icons.trending_up_rounded,
      child: _projectProgress.isEmpty && _projects.isEmpty
          ? _emptyState('No projects yet', Icons.folder_open_rounded)
          : Column(
              children: (_projectProgress.isNotEmpty ? _projectProgress : _projects.map((p) => <String, dynamic>{
                'name': p.name, 'status': p.status, 'totalStories': 0, 'completedStories': 0, 'progress': 0,
              }).toList())
              .take(6)
              .map((p) => _projectRow(p))
              .toList(),
            ),
    );
  }

  Widget _projectRow(Map<String, dynamic> p) {
    final progress = (p['progress'] as num?)?.toDouble() ?? 0;
    final statusColor = (p['status'] ?? '') == 'active' ? AppColors.success
        : (p['status'] ?? '') == 'completed' ? AppColors.info
        : AppColors.textSecondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.folder_rounded, color: AppColors.gold, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p['name'] ?? '',
                        style: GoogleFonts.openSans(fontSize: 13, fontWeight: FontWeight.w600),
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
                        ((p['status'] ?? '') as String).toUpperCase(),
                        style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: statusColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: progress / 100,
                          backgroundColor: AppColors.border,
                          valueColor: AlwaysStoppedAnimation(
                            progress >= 80 ? AppColors.success : progress >= 40 ? AppColors.gold : AppColors.info,
                          ),
                          minHeight: 5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${progress.toStringAsFixed(0)}%',
                      style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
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

  Widget _recentBugsSection() {
    return _cardWrapper(
      title: 'Open Bugs',
      icon: Icons.bug_report_rounded,
      titleColor: AppColors.danger,
      child: _bugs.isEmpty
          ? _emptyState('No bugs found', Icons.check_circle_outline_rounded)
          : Column(
              children: _bugs.take(6).map((b) {
                final sevColor = b.severity == 'critical' ? AppColors.danger
                    : b.severity == 'high' ? AppColors.warning
                    : b.severity == 'medium' ? AppColors.info
                    : AppColors.textSecondary;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: sevColor, shape: BoxShape.circle)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(b.title, style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: sevColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                        child: Text(b.severity.toUpperCase(), style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w700, color: sevColor)),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _teamPerformanceSection() {
    return _cardWrapper(
      title: 'Team Performance',
      icon: Icons.groups_rounded,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text('Member', style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
                Expanded(flex: 2, child: Text('Role', style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
                SizedBox(width: 70, child: Text('Assigned', textAlign: TextAlign.center, style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
                SizedBox(width: 70, child: Text('Done', textAlign: TextAlign.center, style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
                SizedBox(width: 80, child: Text('Progress', textAlign: TextAlign.center, style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
              ],
            ),
          ),
          ..._employeePerf.map((emp) {
            final assigned = (emp['assignedTasks'] as num?)?.toInt() ?? 0;
            final completed = (emp['completedTasks'] as num?)?.toInt() ?? 0;
            final pct = assigned > 0 ? (completed / assigned) : 0.0;
            final role = ((emp['jobPosition'] ?? '') as String).replaceAll('_', ' ');
            final avatarColor = _parseColor(emp['avatarColor'] as String?);

            return Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0x0D000000)))),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: avatarColor,
                          child: Text(
                            (emp['fullName'] ?? 'U').toString().substring(0, 1).toUpperCase(),
                            style: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            emp['fullName'] ?? emp['username'] ?? '',
                            style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.gold.withOpacity(0.08), borderRadius: BorderRadius.circular(4)),
                      child: Text(
                        role.toUpperCase(),
                        style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w600, color: AppColors.gold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 70,
                    child: Text(assigned.toString(), textAlign: TextAlign.center, style: GoogleFonts.openSans(fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  SizedBox(
                    width: 70,
                    child: Text(completed.toString(), textAlign: TextAlign.center, style: GoogleFonts.openSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.success)),
                  ),
                  SizedBox(
                    width: 80,
                    child: Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: pct.clamp(0.0, 1.0),
                              backgroundColor: AppColors.border,
                              valueColor: AlwaysStoppedAnimation(pct >= 0.7 ? AppColors.success : pct >= 0.4 ? AppColors.gold : AppColors.info),
                              minHeight: 5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text('${(pct * 100).toStringAsFixed(0)}%', style: GoogleFonts.openSans(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return AppColors.gold;
    try {
      return Color(int.parse('0xFF${hex.replaceAll('#', '')}'));
    } catch (_) {
      return AppColors.gold;
    }
  }

  Widget _cardWrapper({required String title, required IconData icon, required Widget child, Color? titleColor}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withOpacity(0.5)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: titleColor ?? AppColors.gold),
              const SizedBox(width: 8),
              Text(title, style: GoogleFonts.openSans(fontSize: 14, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _emptyState(String msg, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: AppColors.textMuted.withOpacity(0.3)),
            const SizedBox(height: 8),
            Text(msg, style: GoogleFonts.openSans(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _KpiItem {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final int subValue;
  final String subLabel;
  _KpiItem(this.label, this.value, this.icon, this.color, this.subValue, this.subLabel);
}
