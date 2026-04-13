import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _submitting = true; _error = null; });

    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_userCtrl.text.trim(), _passCtrl.text);
    if (!ok && mounted) {
      setState(() {
        _error = auth.error ?? 'Invalid username or password.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.of(context).size.width < 700;

    if (isNarrow) {
      return Scaffold(
        backgroundColor: AppColors.sidebarDark,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.hexagon_rounded, color: AppColors.gold, size: 48),
                  const SizedBox(height: 16),
                  _titleRow(),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: _form(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.sidebarDark,
      body: Row(
        children: [
          Expanded(child: _hero()),
          Expanded(
            child: Container(
              color: AppColors.surface,
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 400),
                  padding: const EdgeInsets.all(48),
                  child: _form(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _titleRow() {
    return RichText(
      text: TextSpan(children: [
        TextSpan(
          text: 'Onset',
          style: GoogleFonts.playfairDisplay(
            color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700,
          ),
        ),
        TextSpan(
          text: 'Way',
          style: GoogleFonts.playfairDisplay(
            color: AppColors.gold, fontSize: 32, fontWeight: FontWeight.w700,
          ),
        ),
      ]),
    );
  }

  Widget _hero() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A1A), Color(0xFF161616), Color(0xFF111111)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.gold.withOpacity(0.3), width: 1.5),
              ),
              child: const Icon(Icons.hexagon_rounded, color: AppColors.gold, size: 44),
            ),
            const SizedBox(height: 20),
            _titleRow(),
            const SizedBox(height: 6),
            Text(
              'MANAGEMENT SYSTEM',
              style: GoogleFonts.openSans(
                color: AppColors.gold.withOpacity(0.5),
                fontSize: 10,
                letterSpacing: 4,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 48),
            for (final f in [
              (Icons.view_kanban_rounded, 'Kanban Boards'),
              (Icons.bug_report_rounded, 'Bug Tracking'),
              (Icons.flash_on_rounded, 'Sprint Planning'),
              (Icons.people_rounded, 'Role-Based Access'),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(f.$1, color: AppColors.gold, size: 16),
                    const SizedBox(width: 10),
                    Text(
                      f.$2,
                      style: GoogleFonts.openSans(
                        color: const Color(0xCCFFFFFF), fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _form() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Welcome back',
            style: GoogleFonts.playfairDisplay(
              fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sign in to your workspace',
            style: GoogleFonts.openSans(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 32),
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.danger.withOpacity(0.2)),
              ),
              child: Text(_error!, style: GoogleFonts.openSans(color: AppColors.danger, fontSize: 13)),
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _userCtrl,
            decoration: const InputDecoration(
              labelText: 'Username',
              prefixIcon: Icon(Icons.person_outline, size: 18),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your username' : null,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _passCtrl,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline, size: 18),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, size: 18),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      'Sign In',
                      style: GoogleFonts.openSans(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
