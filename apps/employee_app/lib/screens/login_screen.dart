import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/app_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _idCtrl = TextEditingController(text: 'employee@elior.com');
  final _pwdCtrl = TextEditingController(text: 'Employee@123');
  bool _obscure = true;

  @override
  void dispose() {
    _idCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await ref.read(authProvider.notifier).login(_idCtrl.text.trim(), _pwdCtrl.text);
  }

  Future<void> _showForgotPassword() async {
    final ctrl = TextEditingController(text: _idCtrl.text);
    final msg = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Password'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Email or Employee ID')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final res = await ref.read(authProvider.notifier).forgotPassword(ctrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx, res);
            },
            child: const Text('Send Reset'),
          ),
        ],
      ),
    );
    if (msg != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _showServerConfig() async {
    final ctrl = TextEditingController(text: ref.read(baseUrlProvider));
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend Server URL'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'API Base URL', hintText: 'http://10.0.2.2:4000'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (updated != null && updated.isNotEmpty) {
      ref.read(baseUrlProvider.notifier).state = updated;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: PlatosTheme.navy,
      body: SafeArea(
        child: Column(
          children: [
            // Hero Top Section
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 20, 20),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFF97316), Color(0xFFEA580C)]),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: PlatosTheme.accent.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6)),
                      ],
                    ),
                    child: const Icon(Icons.restaurant_menu_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ELIOR PLATOS',
                          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5),
                        ),
                        Text(
                          'Employee Cafeteria Ordering',
                          style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Backend Server URL',
                    onPressed: _showServerConfig,
                    icon: const Icon(Icons.tune_rounded, color: Colors.white70),
                  ),
                ],
              ),
            ),

            // Elevated White Sheet
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('Welcome Back', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: PlatosTheme.navy)),
                          const SizedBox(height: 4),
                          const Text(
                            'Order fresh meals from your office cafeteria & skip the queue.',
                            style: TextStyle(fontSize: 13.5, color: PlatosTheme.muted),
                          ),
                          const SizedBox(height: 22),
                          if (auth.error != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFFECACA)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline, color: PlatosTheme.danger, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(auth.error!, style: const TextStyle(color: PlatosTheme.danger, fontSize: 13))),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          TextField(
                            controller: _idCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Corporate Email or Employee ID',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _pwdCtrl,
                            obscureText: _obscure,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _obscure = !_obscure),
                                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(onPressed: _showForgotPassword, child: const Text('Forgot Password?')),
                          ),
                          const SizedBox(height: 6),
                          ElevatedButton(
                            onPressed: auth.isLoading ? null : _submit,
                            child: auth.isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Text('Sign In'),
                          ),
                          const SizedBox(height: 24),
                          const Row(
                            children: [
                              Expanded(child: Divider()),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'QUICK DEMO ACCESS',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: PlatosTheme.muted),
                                ),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _DemoAccountTile(
                                  name: 'Aarav',
                                  sub: 'EMP1001 • Block A',
                                  onTap: () {
                                    _idCtrl.text = 'EMP1001';
                                    _pwdCtrl.text = 'Employee@123';
                                    _submit();
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _DemoAccountTile(
                                  name: 'Meera',
                                  sub: 'EMP1002 • Block B',
                                  onTap: () {
                                    _idCtrl.text = 'meera@elior.com';
                                    _pwdCtrl.text = 'Employee@123';
                                    _submit();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DemoAccountTile extends StatelessWidget {
  final String name;
  final String sub;
  final VoidCallback onTap;
  const _DemoAccountTile({required this.name, required this.sub, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: PlatosTheme.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: PlatosTheme.border),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: PlatosTheme.accentLight,
              child: Text(name[0], style: const TextStyle(color: PlatosTheme.accent, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(sub, style: const TextStyle(fontSize: 10.5, color: PlatosTheme.muted), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
