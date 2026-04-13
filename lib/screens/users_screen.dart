import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _api = ApiService();
  List<User> _users = [];
  bool _loading = true;
  String? _err;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _api.get('/users');
      if (!mounted) return;
      setState(() {
        _users = data is List
            ? data.map((e) => User.fromJson(e as Map<String, dynamic>)).toList()
            : [];
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _err = e.toString(); _loading = false; });
    }
  }

  List<User> get _filtered {
    if (_search.isEmpty) return _users;
    final q = _search.toLowerCase();
    return _users.where((u) =>
      u.name.toLowerCase().contains(q) ||
      u.username.toLowerCase().contains(q) ||
      u.email.toLowerCase().contains(q) ||
      u.jobPosition.toLowerCase().contains(q)).toList();
  }

  bool get _isAdmin {
    final user = context.read<AuthProvider>().user;
    return user?.isAdmin ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          _header(context),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text('Team Members', style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('${_users.length}',
              style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gold)),
          ),
          const Spacer(),
          SizedBox(
            width: 220,
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search members...',
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          if (_isAdmin) ...[
            const SizedBox(width: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.person_add_rounded, size: 16),
              label: const Text('Add User'),
              onPressed: () => _showUserDialog(context, null),
            ),
          ],
          const SizedBox(width: 8),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    if (_err != null) return Center(child: Text(_err!, style: GoogleFonts.openSans(color: AppColors.danger)));
    final filtered = _filtered;
    if (filtered.isEmpty) {
      return Center(child: Text('No users found', style: GoogleFonts.openSans(color: AppColors.textMuted)));
    }

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final cols = constraints.maxWidth > 900 ? 3 : constraints.maxWidth > 600 ? 2 : 1;
        return GridView.builder(
          padding: const EdgeInsets.all(24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 2.0,
          ),
          itemCount: filtered.length,
          itemBuilder: (_, i) => _userCard(filtered[i]),
        );
      },
    );
  }

  Widget _userCard(User u) {
    final roleColor = u.isAdmin ? AppColors.danger
        : u.isProductOwner ? AppColors.gold
        : u.isDeveloper ? AppColors.statusProgress
        : AppColors.success;
    final admin = _isAdmin;
    final currentUser = context.read<AuthProvider>().user;
    final isSelf = currentUser?.id == u.id;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
              color: roleColor.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                u.name.isNotEmpty ? u.name[0].toUpperCase() : '?',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 18, fontWeight: FontWeight.w700, color: roleColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(u.name, style: GoogleFonts.openSans(fontWeight: FontWeight.w700, fontSize: 13),
                  overflow: TextOverflow.ellipsis),
                Text('@${u.username}', style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textMuted)),
                Text(u.email, style: GoogleFonts.openSans(fontSize: 11, color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: roleColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        u.jobPosition.replaceAll('_', ' ').toUpperCase(),
                        style: GoogleFonts.openSans(fontSize: 9, fontWeight: FontWeight.w800, color: roleColor),
                      ),
                    ),
                    if (u.phone != null && u.phone!.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.phone_rounded, size: 10, color: AppColors.textMuted),
                      const SizedBox(width: 2),
                      Text(u.phone!, style: GoogleFonts.openSans(fontSize: 9, color: AppColors.textMuted)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (admin) ...[
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  onPressed: () => _showUserDialog(context, u),
                  tooltip: 'Edit',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  color: AppColors.info,
                ),
                if (!isSelf)
                  IconButton(
                    icon: const Icon(Icons.delete_rounded, size: 16),
                    onPressed: () => _confirmDelete(u),
                    tooltip: 'Delete',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    color: AppColors.danger,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmDelete(User u) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete User', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700)),
        content: RichText(
          text: TextSpan(
            style: GoogleFonts.openSans(fontSize: 13, color: AppColors.textPrimary),
            children: [
              const TextSpan(text: 'Are you sure you want to delete '),
              TextSpan(text: u.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              const TextSpan(text: '? This action cannot be undone.'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await _api.delete('/users/${u.id}');
        _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${u.name} deleted.'), backgroundColor: AppColors.danger),
          );
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _showUserDialog(BuildContext context, User? existing) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final usernameCtrl = TextEditingController(text: existing?.username ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final passCtrl = TextEditingController();
    String jobPosition = existing?.jobPosition ?? 'developer';
    final isEdit = existing != null;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(isEdit ? 'Edit Employee' : 'Add Employee',
            style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_rounded, size: 18))),
                  const SizedBox(height: 10),
                  TextField(controller: usernameCtrl, decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.alternate_email_rounded, size: 18)),
                    enabled: !isEdit),
                  const SizedBox(height: 10),
                  TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_rounded, size: 18))),
                  const SizedBox(height: 10),
                  TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone', prefixIcon: Icon(Icons.phone_rounded, size: 18))),
                  const SizedBox(height: 10),
                  TextField(controller: passCtrl, obscureText: true,
                    decoration: InputDecoration(
                      labelText: isEdit ? 'New Password (leave blank to keep)' : 'Password',
                      prefixIcon: const Icon(Icons.lock_rounded, size: 18),
                    )),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: jobPosition,
                    decoration: const InputDecoration(labelText: 'Job Position', prefixIcon: Icon(Icons.badge_rounded, size: 18)),
                    items: [
                      'admin', 'product_owner', 'frontend', 'backend', 'developer', 'qa',
                    ].map((r) => DropdownMenuItem(value: r,
                      child: Text(r.replaceAll('_', ' ').toUpperCase(), style: GoogleFonts.openSans(fontSize: 13)))).toList(),
                    onChanged: (v) { if (v != null) setS(() => jobPosition = v); },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                if (!isEdit && usernameCtrl.text.trim().isEmpty) return;
                try {
                  final body = <String, dynamic>{
                    'name': nameCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'jobPosition': jobPosition,
                  };
                  if (!isEdit) {
                    body['username'] = usernameCtrl.text.trim();
                  }
                  if (passCtrl.text.isNotEmpty) {
                    body['password'] = passCtrl.text;
                  }

                  if (isEdit) {
                    await _api.patch('/users/${existing.id}', body);
                  } else {
                    await _api.post('/users', body);
                  }
                  if (context.mounted) { Navigator.pop(context); _load(); }
                } catch (e) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: Text(isEdit ? 'Save Changes' : 'Create'),
            ),
          ],
        ),
      ),
    );
  }
}
