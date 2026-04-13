import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/sync_provider.dart';
import '../theme/app_theme.dart';
import 'notification_panel.dart';
import '../screens/dashboard_screen.dart';
import '../screens/projects_screen.dart';
import '../screens/kanban_screen.dart';
import '../screens/sprints_screen.dart';
import '../screens/epics_screen.dart';
import '../screens/stories_screen.dart';
import '../screens/backlog_screen.dart';
import '../screens/tasks_screen.dart';
import '../screens/bugs_screen.dart';
import '../screens/files_screen.dart';
import '../screens/users_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/server_setup_screen.dart';
import '../screens/calendar_screen.dart';
import '../screens/notifications_screen.dart';

enum NavRoute {
  dashboard,
  projects,
  sprints,
  epics,
  stories,
  backlog,
  kanban,
  tasks,
  bugs,
  calendar,
  files,
  users,
  notifications,
  settings,
}

class NavItem {
  final NavRoute route;
  final IconData icon;
  final String label;
  final List<String> roles;

  const NavItem({
    required this.route,
    required this.icon,
    required this.label,
    required this.roles,
  });
}

const _allRoles = ['admin', 'product_owner', 'frontend', 'backend', 'developer', 'qa', 'frontend_developer', 'backend_developer'];
const _manage = ['admin', 'product_owner'];
const _dev = ['admin', 'frontend', 'backend', 'developer', 'frontend_developer', 'backend_developer'];

const _navItems = <NavItem>[
  NavItem(route: NavRoute.dashboard, icon: Icons.dashboard_rounded, label: 'Dashboard', roles: _allRoles),
  NavItem(route: NavRoute.projects, icon: Icons.folder_rounded, label: 'Projects', roles: _allRoles),
  NavItem(route: NavRoute.sprints, icon: Icons.flash_on_rounded, label: 'Sprints', roles: _manage),
  NavItem(route: NavRoute.epics, icon: Icons.layers_rounded, label: 'Epics', roles: _manage),
  NavItem(route: NavRoute.stories, icon: Icons.menu_book_rounded, label: 'Stories', roles: _manage),
  NavItem(route: NavRoute.backlog, icon: Icons.list_alt_rounded, label: 'Backlog', roles: _manage),
  NavItem(route: NavRoute.kanban, icon: Icons.view_kanban_rounded, label: 'Kanban', roles: _allRoles),
  NavItem(route: NavRoute.tasks, icon: Icons.check_box_rounded, label: 'Tasks', roles: _allRoles),
  NavItem(route: NavRoute.bugs, icon: Icons.bug_report_rounded, label: 'Bugs', roles: _allRoles),
  NavItem(route: NavRoute.calendar, icon: Icons.calendar_month_rounded, label: 'Calendar', roles: _allRoles),
  NavItem(route: NavRoute.files, icon: Icons.attach_file_rounded, label: 'Files', roles: _allRoles),
  NavItem(route: NavRoute.users, icon: Icons.people_rounded, label: 'Users', roles: ['admin']),
];

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  NavRoute _current = NavRoute.dashboard;
  bool _collapsed = false;
  bool _showNotifications = false;

  Widget _body() {
    switch (_current) {
      case NavRoute.dashboard: return const DashboardScreen();
      case NavRoute.projects: return const ProjectsScreen();
      case NavRoute.sprints: return const SprintsScreen();
      case NavRoute.epics: return const EpicsScreen();
      case NavRoute.stories: return const StoriesScreen();
      case NavRoute.backlog: return const BacklogScreen();
      case NavRoute.kanban: return const KanbanScreen();
      case NavRoute.tasks: return const TasksScreen();
      case NavRoute.bugs: return const BugsScreen();
      case NavRoute.calendar: return const CalendarScreen();
      case NavRoute.files: return const FilesScreen();
      case NavRoute.users: return const UsersScreen();
      case NavRoute.notifications: return NotificationsScreen(
        onNavigate: (entityType) => _navigateToEntity(entityType),
      );
      case NavRoute.settings: return const SettingsScreen();
    }
  }

  void _navigateToEntity(String? entityType) {
    if (entityType == null) return;
    NavRoute? target;
    switch (entityType.toLowerCase()) {
      case 'story':
        target = NavRoute.stories;
        break;
      case 'task':
        target = NavRoute.tasks;
        break;
      case 'bug':
        target = NavRoute.bugs;
        break;
      case 'sprint':
        target = NavRoute.sprints;
        break;
      case 'project':
        target = NavRoute.projects;
        break;
      case 'epic':
        target = NavRoute.epics;
        break;
    }
    if (target != null) {
      setState(() {
        _current = target!;
        _showNotifications = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        if (user.isAdmin || user.isProductOwner) {
          setState(() => _current = NavRoute.dashboard);
        } else {
          setState(() => _current = NavRoute.kanban);
        }
      }
      context.read<NotificationProvider>().startPolling();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;
    final pos = user.jobPosition;

    final visible = _navItems.where((i) => i.roles.contains(pos)).toList();

    return Scaffold(
      body: Stack(
        children: [
          Row(
            children: [
              _Sidebar(
                collapsed: _collapsed,
                user: user,
                items: visible,
                current: _current,
                onSelect: (r) => setState(() => _current = r),
                onSettings: () => setState(() => _current = NavRoute.settings),
                onLogout: () {
                  context.read<NotificationProvider>().stopPolling();
                  auth.logout();
                },
                onToggle: () => setState(() => _collapsed = !_collapsed),
              ),
              Expanded(
                child: Column(
                  children: [
                    _TopBar(
                      user: user,
                      currentRoute: _current,
                      onNotificationTap: () {
                        setState(() => _showNotifications = !_showNotifications);
                        if (_showNotifications) {
                          context.read<NotificationProvider>().fetchNotifications();
                        }
                      },
                    ),
                    const _SyncStatusBar(),
                    Expanded(child: _body()),
                  ],
                ),
              ),
            ],
          ),
          if (_showNotifications)
            Positioned.fill(
              child: NotificationPanel(
                onClose: () => setState(() => _showNotifications = false),
                onTapNotification: (n) => _navigateToEntity(n.entityType),
              ),
            ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final dynamic user;
  final NavRoute currentRoute;
  final VoidCallback onNotificationTap;

  const _TopBar({
    required this.user,
    required this.currentRoute,
    required this.onNotificationTap,
  });

  String _routeTitle(NavRoute route) {
    switch (route) {
      case NavRoute.dashboard: return 'Dashboard';
      case NavRoute.projects: return 'Projects';
      case NavRoute.sprints: return 'Sprints';
      case NavRoute.epics: return 'Epics';
      case NavRoute.stories: return 'Stories';
      case NavRoute.backlog: return 'Backlog';
      case NavRoute.kanban: return 'Kanban Board';
      case NavRoute.tasks: return 'Tasks';
      case NavRoute.bugs: return 'Bugs';
      case NavRoute.calendar: return 'Calendar';
      case NavRoute.files: return 'Files';
      case NavRoute.users: return 'Users';
      case NavRoute.notifications: return 'Notifications';
      case NavRoute.settings: return 'Settings';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.border.withOpacity(0.5)),
        ),
      ),
      child: Row(
        children: [
          Text(
            _routeTitle(currentRoute),
            style: GoogleFonts.playfairDisplay(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          NotificationBell(onTap: onNotificationTap),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_rounded, size: 14, color: AppColors.gold),
                ),
                const SizedBox(width: 8),
                Text(
                  user.name,
                  style: GoogleFonts.openSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SyncStatusBar extends StatelessWidget {
  const _SyncStatusBar();

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncProvider>();

    if (sync.isOnline && sync.pendingCount == 0 && !sync.isSyncing) {
      return const SizedBox.shrink();
    }

    final Color bgColor;
    final Color textColor;
    final IconData icon;
    final String text;

    if (sync.isSyncing) {
      bgColor   = const Color(0xFF1976D2);
      textColor = Colors.white;
      icon      = Icons.sync_rounded;
      text      = 'Syncing... (${sync.pendingCount} operations)';
    } else if (sync.isOffline) {
      bgColor   = const Color(0xFFF57C00);
      textColor = Colors.white;
      icon      = Icons.cloud_off_rounded;
      text      = sync.pendingCount > 0
          ? 'Offline - ${sync.pendingCount} pending operations'
          : 'Offline - using local data';
    } else {
      bgColor   = const Color(0xFF388E3C);
      textColor = Colors.white;
      icon      = Icons.cloud_upload_rounded;
      text      = '${sync.pendingCount} operations pending sync';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(color: bgColor),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 16),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w500)),
          const Spacer(),
          if (sync.isOnline && sync.pendingCount > 0 && !sync.isSyncing)
            TextButton.icon(
              onPressed: () => sync.syncNow(),
              icon: const Icon(Icons.sync, size: 14, color: Colors.white),
              label: const Text('Sync Now', style: TextStyle(color: Colors.white, fontSize: 11)),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                minimumSize: Size.zero,
              ),
            ),
          if (sync.lastSyncMessage != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                sync.lastSyncMessage!,
                style: TextStyle(color: textColor.withOpacity(0.8), fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final bool collapsed;
  final dynamic user;
  final List<NavItem> items;
  final NavRoute current;
  final ValueChanged<NavRoute> onSelect;
  final VoidCallback onSettings;
  final VoidCallback onLogout;
  final VoidCallback onToggle;

  const _Sidebar({
    required this.collapsed,
    required this.user,
    required this.items,
    required this.current,
    required this.onSelect,
    required this.onSettings,
    required this.onLogout,
    required this.onToggle,
  });

  void _openServerSetup(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ServerSetupScreen(isChanging: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = collapsed ? 60.0 : 240.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: width,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.sidebarDark, Color(0xFF1A1A1A), AppColors.sidebarDeep],
          ),
          border: Border(right: BorderSide(color: Color(0x1AFFFFFF))),
        ),
        child: Column(
          children: [
            _logo(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                children: [
                  if (!collapsed) _sectionLabel('OVERVIEW'),
                  ..._buildGroup(context, items.where((i) => [NavRoute.dashboard, NavRoute.projects].contains(i.route)).toList()),
                  if (!collapsed && items.any((i) => [NavRoute.sprints, NavRoute.epics, NavRoute.stories, NavRoute.backlog].contains(i.route))) ...[
                    const SizedBox(height: 8),
                    _sectionLabel('PLAN'),
                  ],
                  ..._buildGroup(context, items.where((i) => [NavRoute.sprints, NavRoute.epics, NavRoute.stories, NavRoute.backlog].contains(i.route)).toList()),
                  if (!collapsed) ...[
                    const SizedBox(height: 8),
                    _sectionLabel('TRACK'),
                  ],
                  ..._buildGroup(context, items.where((i) => [NavRoute.kanban, NavRoute.tasks, NavRoute.bugs, NavRoute.calendar].contains(i.route)).toList()),
                  if (!collapsed) ...[
                    const SizedBox(height: 8),
                    _sectionLabel('RESOURCES'),
                  ],
                  ..._buildGroup(context, items.where((i) => [NavRoute.files, NavRoute.users].contains(i.route)).toList()),
                ],
              ),
            ),
            _bottomActions(context),
          ],
        ),
      ),
    );
  }

  Widget _logo(BuildContext context) {
    return Container(
      height: 58,
      padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0x14FFFFFF))),
      ),
      child: Row(
        mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.gold.withOpacity(0.3)),
            ),
            child: const Icon(Icons.hexagon_rounded, color: AppColors.gold, size: 20),
          ),
          if (!collapsed) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'Onset',
                          style: GoogleFonts.openSans(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            letterSpacing: 0.5,
                          ),
                        ),
                        TextSpan(
                          text: 'Way',
                          style: GoogleFonts.openSans(
                            color: AppColors.gold,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    user.workspaceLabel.toUpperCase(),
                    style: GoogleFonts.openSans(
                      color: const Color(0x55FFFFFF),
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: onToggle,
              child: const Icon(Icons.chevron_left_rounded, color: Color(0x44FFFFFF), size: 18),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 8, 4),
        child: Text(
          label,
          style: GoogleFonts.openSans(
            color: AppColors.gold.withOpacity(0.4),
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.5,
          ),
        ),
      );

  List<Widget> _buildGroup(BuildContext context, List<NavItem> group) {
    return group.map((item) => _NavTile(
          item: item,
          selected: current == item.route,
          collapsed: collapsed,
          onTap: () => onSelect(item.route),
        )).toList();
  }

  Widget _bottomActions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0x14FFFFFF))),
      ),
      child: Column(
        children: [
          _NavTile(
            item: const NavItem(route: NavRoute.settings, icon: Icons.settings_rounded, label: 'Settings', roles: _allRoles),
            selected: current == NavRoute.settings,
            collapsed: collapsed,
            onTap: onSettings,
          ),
          const SizedBox(height: 2),
          if (collapsed)
            IconButton(
              icon: const Icon(Icons.dns_rounded, color: Color(0x80FFFFFF), size: 18),
              onPressed: () => _openServerSetup(context),
              tooltip: 'Connection Settings',
            )
          else
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                icon: const Icon(Icons.dns_rounded, size: 16),
                label: Text(
                  'Connection Settings',
                  style: GoogleFonts.openSans(fontSize: 12),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0x80FFFFFF),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: () => _openServerSetup(context),
              ),
            ),
          const SizedBox(height: 2),
          if (collapsed)
            IconButton(
              icon: const Icon(Icons.logout_rounded, color: Color(0x80FFFFFF), size: 18),
              onPressed: onLogout,
              tooltip: 'Logout',
            )
          else
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                icon: const Icon(Icons.logout_rounded, size: 16),
                label: Text(
                  'Logout',
                  style: GoogleFonts.openSans(fontSize: 13),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0x80FFFFFF),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                onPressed: onLogout,
              ),
            ),
          if (!collapsed)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.gold.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.person_rounded, color: AppColors.gold, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: GoogleFonts.openSans(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          user.roleDisplay,
                          style: GoogleFonts.openSans(
                            color: const Color(0x55FFFFFF),
                            fontSize: 9,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _NavTile extends StatefulWidget {
  final NavItem item;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  const _NavTile({
    required this.item,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.collapsed ? widget.item.label : '',
      preferBelow: false,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.symmetric(vertical: 1),
            padding: EdgeInsets.symmetric(
              horizontal: widget.collapsed ? 0 : 12,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: widget.selected
                  ? AppColors.gold.withOpacity(0.12)
                  : _hovered
                      ? Colors.white.withOpacity(0.05)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: widget.selected
                  ? Border.all(color: AppColors.gold.withOpacity(0.2))
                  : null,
            ),
            child: Row(
              mainAxisAlignment:
                  widget.collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
              children: [
                Icon(
                  widget.item.icon,
                  size: 18,
                  color: widget.selected ? AppColors.gold : _hovered ? Colors.white : const Color(0x80FFFFFF),
                ),
                if (!widget.collapsed) ...[
                  const SizedBox(width: 10),
                  Text(
                    widget.item.label,
                    style: GoogleFonts.openSans(
                      color: widget.selected ? AppColors.gold : _hovered ? Colors.white : const Color(0xCCFFFFFF),
                      fontSize: 13,
                      fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
