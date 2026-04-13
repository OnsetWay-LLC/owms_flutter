import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import '../config/app_config.dart';
import '../services/backend_launcher.dart';
import '../theme/app_theme.dart';

class ServerSetupScreen extends StatefulWidget {
  final bool isChanging;
  const ServerSetupScreen({super.key, this.isChanging = false});

  @override
  State<ServerSetupScreen> createState() => _ServerSetupScreenState();
}

class _ServerSetupScreenState extends State<ServerSetupScreen> with SingleTickerProviderStateMixin {
  final _urlCtrl      = TextEditingController(text: 'http://');
  final _pathCtrl     = TextEditingController();
  final _sqlHostCtrl  = TextEditingController(text: r'localhost\SQLEXPRESS');
  final _sqlPortCtrl  = TextEditingController(text: '1433');
  final _sqlUserCtrl  = TextEditingController(text: 'sa');
  final _sqlPassCtrl  = TextEditingController();
  final _sqlDbCtrl    = TextEditingController(text: 'oms');

  bool _isMaster   = false;
  bool _testing    = false;
  bool _launching  = false;
  bool _winAuth    = false;
  bool _showPass   = false;
  bool _showSqlPass = false;
  bool? _success;
  String _statusMsg = '';

  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadCurrent();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _urlCtrl.dispose();
    _pathCtrl.dispose();
    _sqlHostCtrl.dispose();
    _sqlPortCtrl.dispose();
    _sqlUserCtrl.dispose();
    _sqlPassCtrl.dispose();
    _sqlDbCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCurrent() async {
    final saved = await AppConfig.getServerUrl();
    _urlCtrl.text = saved;
    if (!kIsWeb) {
      _isMaster = await BackendLauncher.isMasterDevice();
      final path = await BackendLauncher.getBackendPath();
      if (path != null) _pathCtrl.text = path;
    }
    final sqlCfg = await AppConfig.getSqlConfig();
    _sqlHostCtrl.text = sqlCfg['host'] ?? r'localhost\SQLEXPRESS';
    _sqlPortCtrl.text = sqlCfg['port'] ?? '1433';
    _sqlUserCtrl.text = sqlCfg['user'] ?? 'sa';
    _sqlPassCtrl.text = sqlCfg['password'] ?? '';
    _sqlDbCtrl.text   = sqlCfg['database'] ?? 'oms';
    _winAuth = sqlCfg['trusted'] == 'true';
    if (mounted) setState(() {});
  }

  Future<void> _saveSqlConfig() async {
    await AppConfig.setSqlConfig(
      host: _sqlHostCtrl.text.trim(),
      port: _sqlPortCtrl.text.trim(),
      user: _sqlUserCtrl.text.trim(),
      password: _sqlPassCtrl.text,
      database: _sqlDbCtrl.text.trim(),
      trusted: _winAuth,
    );
  }

  Future<void> _launchAndTest() async {
    if (_isMaster && _pathCtrl.text.trim().isEmpty) {
      setState(() {
        _success = false;
        _statusMsg = 'حدد مسار مجلد الـ Backend أولاً';
      });
      return;
    }

    if (_isMaster) {
      await _saveSqlConfig();

      setState(() {
        _launching = true; _testing = false; _success = null;
        _statusMsg = 'جاري كتابة إعدادات SQL Server وتشغيل السيرفر...';
      });

      final cleanPath = _pathCtrl.text.trim().replaceAll('"', '').replaceAll("'", '');
      _pathCtrl.text = cleanPath;
      await BackendLauncher.setBackendPath(cleanPath);
      final launcher = BackendLauncher();

      if (!launcher.isRunning) {
        final started = await launcher.startBackend();
        if (!mounted) return;
        if (!started) {
          final lastLog = launcher.logs.isNotEmpty ? launcher.logs.last : '';
          setState(() {
            _launching = false;
            _success = false;
            _statusMsg = 'فشل تشغيل السيرفر.\n$lastLog\n\nتأكد من:\n1. تشغيل npm install في مجلد المشروع\n2. تشغيل node setup.mjs لإنشاء الجداول\n3. صحة إعدادات SQL Server';
          });
          return;
        }
      }
      setState(() { _launching = false; });
    }

    await _test();
  }

  Future<void> _test() async {
    final url = _isMaster
        ? 'http://localhost:8080'
        : _urlCtrl.text.trim().replaceAll(RegExp(r'/$'), '');
    if (url.isEmpty) return;

    setState(() { _testing = true; _success = null; _statusMsg = 'جاري اختبار الاتصال...'; });

    try {
      final res = await http
          .get(Uri.parse('$url/api/health'))
          .timeout(const Duration(seconds: 8));

      setState(() {
        _success = res.statusCode == 200;
        _statusMsg = _success!
            ? 'الاتصال ناجح! السيرفر يعمل على $url'
            : 'السيرفر رد بخطأ (${res.statusCode})';
        _testing = false;
      });
    } catch (e) {
      setState(() {
        _success   = false;
        _statusMsg = _isMaster
            ? 'السيرفر لم يستجب. تأكد من:\n1. تشغيل npm install\n2. صحة إعدادات SQL Server\n3. تشغيل node setup.mjs أولاً'
            : 'تعذّر الاتصال. تحقق من الـ IP والـ PORT وأن السيرفر يعمل.';
        _testing   = false;
      });
    }
  }

  Future<void> _save() async {
    final url = _isMaster
        ? 'http://localhost:8080'
        : _urlCtrl.text.trim().replaceAll(RegExp(r'/$'), '');
    if (url.isEmpty) return;

    await AppConfig.setServerUrl(url);

    if (!kIsWeb) {
      await BackendLauncher.setMasterDevice(_isMaster);
      if (_isMaster) {
        if (_pathCtrl.text.isNotEmpty) {
          await BackendLauncher.setBackendPath(_pathCtrl.text.trim());
        }
        await _saveSqlConfig();
      }
    }

    if (!mounted) return;
    if (widget.isChanging) {
      Navigator.of(context).pop(true);
    } else {
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sidebarDark,
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 580,
            margin: const EdgeInsets.symmetric(vertical: 32),
            decoration: BoxDecoration(
              color: const Color(0xFF1C2333),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.gold.withOpacity(0.3)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 0, 32, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDeviceToggle(),
                      const SizedBox(height: 20),
                      if (_isMaster) ...[
                        _buildMasterTabs(),
                      ] else ...[
                        _buildClientSection(),
                      ],
                      const SizedBox(height: 16),
                      if (_statusMsg.isNotEmpty) _buildStatusMsg(),
                      _buildButtons(),
                      if (widget.isChanging) ...[
                        const SizedBox(height: 12),
                        Center(
                          child: TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            child: Text('إلغاء', style: GoogleFonts.openSans(color: Colors.white38)),
                          ),
                        ),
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

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.gold.withOpacity(0.12), Colors.transparent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.gold, Color(0xFFB8962E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: AppColors.gold.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: const Icon(Icons.dns_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('OnsetWay OMS', style: GoogleFonts.playfairDisplay(
                color: AppColors.gold, fontSize: 20,
                fontWeight: FontWeight.bold, letterSpacing: 1,
              )),
              const SizedBox(height: 2),
              Text('إعداد الاتصال بالسيرفر وقاعدة البيانات', style: GoogleFonts.openSans(
                color: Colors.white54, fontSize: 11,
              )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceToggle() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sidebarDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('نوع هذا الجهاز', style: GoogleFonts.openSans(
            color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600,
          )),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _modeCard(
                icon: Icons.computer_rounded,
                label: 'جهاز Master',
                subtitle: 'يشغّل السيرفر + الداتابيس',
                selected: _isMaster,
                onTap: () => setState(() => _isMaster = true),
              )),
              const SizedBox(width: 12),
              Expanded(child: _modeCard(
                icon: Icons.devices_rounded,
                label: 'جهاز Client',
                subtitle: 'يتصل بجهاز الـ Master',
                selected: !_isMaster,
                onTap: () => setState(() => _isMaster = false),
              )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMasterTabs() {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.sidebarDark,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            children: [
              TabBar(
                controller: _tabCtrl,
                indicatorColor: AppColors.gold,
                indicatorWeight: 2,
                labelColor: AppColors.gold,
                unselectedLabelColor: Colors.white38,
                labelStyle: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600),
                unselectedLabelStyle: GoogleFonts.openSans(fontSize: 12),
                dividerColor: Colors.white12,
                tabs: const [
                  Tab(icon: Icon(Icons.storage_rounded, size: 16), text: 'SQL Server'),
                  Tab(icon: Icon(Icons.folder_rounded, size: 16), text: 'Backend Path'),
                ],
              ),
              _TabContent(tabCtrl: _tabCtrl, sqlTab: _buildSqlServerTab(), pathTab: _buildBackendPathTab()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSqlServerTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _inputField(
                label: 'Server / Host',
                controller: _sqlHostCtrl,
                hint: r'localhost\SQLEXPRESS',
                icon: Icons.dns_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 1,
              child: _inputField(
                label: 'Port',
                controller: _sqlPortCtrl,
                hint: '1433',
                icon: Icons.tag_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _inputField(
          label: 'Database Name',
          controller: _sqlDbCtrl,
          hint: 'oms',
          icon: Icons.dataset_rounded,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF151D2C),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text('طريقة المصادقة:', style: GoogleFonts.openSans(
                    color: Colors.white60, fontSize: 11, fontWeight: FontWeight.w600,
                  )),
                  const Spacer(),
                  _authToggle('SQL Auth', !_winAuth, () => setState(() => _winAuth = false)),
                  const SizedBox(width: 8),
                  _authToggle('Windows Auth', _winAuth, () => setState(() => _winAuth = true)),
                ],
              ),
              if (!_winAuth) ...[
                const SizedBox(height: 12),
                _inputField(
                  label: 'Username',
                  controller: _sqlUserCtrl,
                  hint: 'sa',
                  icon: Icons.person_rounded,
                ),
                const SizedBox(height: 10),
                _inputField(
                  label: 'Password',
                  controller: _sqlPassCtrl,
                  hint: '••••••••',
                  icon: Icons.lock_rounded,
                  obscure: !_showSqlPass,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showSqlPass ? Icons.visibility_off : Icons.visibility,
                      color: Colors.white24, size: 16,
                    ),
                    onPressed: () => setState(() => _showSqlPass = !_showSqlPass),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.withOpacity(0.6), size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'سيتم استخدام بيانات الدخول الحالية لـ Windows',
                      style: GoogleFonts.openSans(color: Colors.white38, fontSize: 10),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _authToggle(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.gold.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: selected ? AppColors.gold.withOpacity(0.5) : Colors.white12),
        ),
        child: Text(label, style: GoogleFonts.openSans(
          fontSize: 10, fontWeight: FontWeight.w600,
          color: selected ? AppColors.gold : Colors.white30,
        )),
      ),
    );
  }

  Widget _buildBackendPathTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _inputField(
          label: 'مسار مجلد الـ Backend',
          controller: _pathCtrl,
          hint: r'C:\oms-backend-sqlserver',
          icon: Icons.folder_open,
          mono: true,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue.withOpacity(0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'قبل أول استخدام، افتح CMD وشغّل:',
                style: GoogleFonts.openSans(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1117),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'cd C:\\oms-backend-sqlserver\nnpm install\nnode setup.mjs\nnpm run build',
                  style: GoogleFonts.sourceCodePro(color: Colors.white54, fontSize: 10, height: 1.6),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'بعدها التطبيق يكتب ملف .env تلقائياً من الإعدادات يلي فوق ويشغّل السيرفر',
                style: GoogleFonts.openSans(color: Colors.white38, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildClientSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _inputField(
          label: 'عنوان السيرفر (IP + Port)',
          controller: _urlCtrl,
          hint: 'http://192.168.1.5:8080',
          icon: Icons.link,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.gold.withOpacity(0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.gold.withOpacity(0.15)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: AppColors.gold.withOpacity(0.5), size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'لمعرفة IP جهاز السيرفر:\n'
                  'افتح CMD واكتب: ipconfig\n'
                  'ابحث عن "IPv4 Address"',
                  style: GoogleFonts.openSans(color: const Color(0x80FFFFFF), fontSize: 10, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _inputField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    bool mono = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.openSans(
          color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w600,
        )),
        const SizedBox(height: 5),
        SizedBox(
          height: 38,
          child: TextField(
            controller: controller,
            obscureText: obscure,
            style: TextStyle(
              color: Colors.white,
              fontFamily: mono ? 'monospace' : null,
              fontSize: 12,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 12),
              filled: true,
              fillColor: const Color(0xFF0D1117),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(7),
                borderSide: const BorderSide(color: Colors.white10),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(7),
                borderSide: const BorderSide(color: Colors.white10),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(7),
                borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
              ),
              prefixIcon: Icon(icon, color: Colors.white24, size: 15),
              prefixIconConstraints: const BoxConstraints(minWidth: 34),
              suffixIcon: suffixIcon,
              suffixIconConstraints: const BoxConstraints(minWidth: 34),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusMsg() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _success == true
            ? Colors.green.withOpacity(0.08)
            : _success == false
                ? Colors.red.withOpacity(0.08)
                : Colors.blue.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _success == true
              ? Colors.green.withOpacity(0.3)
              : _success == false
                  ? Colors.red.withOpacity(0.3)
                  : Colors.blue.withOpacity(0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _success == true ? Icons.check_circle_rounded
                : _success == false ? Icons.error_rounded
                : Icons.info_rounded,
            size: 16,
            color: _success == true ? Colors.greenAccent
                : _success == false ? Colors.redAccent
                : Colors.lightBlueAccent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _statusMsg,
              style: GoogleFonts.openSans(
                color: _success == true ? Colors.greenAccent
                    : _success == false ? Colors.redAccent
                    : Colors.lightBlueAccent,
                fontSize: 11, height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: (_testing || _launching) ? null : _launchAndTest,
            icon: (_testing || _launching)
                ? const SizedBox(
                    width: 14, height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold),
                  )
                : Icon(_isMaster ? Icons.rocket_launch : Icons.wifi_tethering, size: 16),
            label: Text(
              _launching ? 'جاري التشغيل...'
                  : _testing ? 'جاري الاختبار...'
                  : _isMaster ? 'تشغيل واختبار' : 'اختبار الاتصال',
              style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.gold,
              side: const BorderSide(color: AppColors.gold),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _success == true ? _save : null,
            icon: const Icon(Icons.check_circle, size: 16),
            label: Text(
              widget.isChanging ? 'حفظ التغيير' : 'ابدأ الاستخدام',
              style: GoogleFonts.openSans(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.white12,
              disabledForegroundColor: Colors.white24,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _modeCard({
    required IconData icon,
    required String label,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.gold.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.gold : Colors.white12,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? AppColors.gold : Colors.white30, size: 28),
            const SizedBox(height: 8),
            Text(label, style: GoogleFonts.openSans(
              color: selected ? AppColors.gold : Colors.white54,
              fontSize: 12, fontWeight: FontWeight.w600,
            )),
            const SizedBox(height: 4),
            Text(subtitle, style: GoogleFonts.openSans(
              color: selected ? Colors.white60 : Colors.white24,
              fontSize: 9,
            ), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _TabContent extends StatefulWidget {
  final TabController tabCtrl;
  final Widget sqlTab;
  final Widget pathTab;
  const _TabContent({required this.tabCtrl, required this.sqlTab, required this.pathTab});

  @override
  State<_TabContent> createState() => _TabContentState();
}

class _TabContentState extends State<_TabContent> {
  @override
  void initState() {
    super.initState();
    widget.tabCtrl.addListener(_onTab);
  }

  @override
  void dispose() {
    widget.tabCtrl.removeListener(_onTab);
    super.dispose();
  }

  void _onTab() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: widget.tabCtrl.index == 0
            ? widget.sqlTab
            : widget.pathTab,
      ),
    );
  }
}
