import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/vendor_providers.dart';

class VendorLoginScreen extends ConsumerStatefulWidget {
  const VendorLoginScreen({super.key});

  @override
  ConsumerState<VendorLoginScreen> createState() => _VendorLoginScreenState();
}

class _VendorLoginScreenState extends ConsumerState<VendorLoginScreen> {
  final _emailCtrl = TextEditingController(text: 'vendor@elior.com');
  final _pwdCtrl = TextEditingController(text: 'Vendor@123');
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await ref.read(vendorAuthProvider.notifier).login(_emailCtrl.text.trim(), _pwdCtrl.text);
  }

  Future<void> _forgotPassword() async {
    final ctrl = TextEditingController(text: _emailCtrl.text);
    final msg = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Vendor Password Reset'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Vendor Email')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final res = await ref.read(vendorAuthProvider.notifier).forgotPassword(ctrl.text.trim());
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

  Future<void> _configServer() async {
    final ctrl = TextEditingController(text: ref.read(vendorBaseUrlProvider));
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend Server URL'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'API Base URL')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (updated != null && updated.isNotEmpty) {
      ref.read(vendorBaseUrlProvider.notifier).state = updated;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(vendorAuthProvider);
    return Scaffold(
      backgroundColor: VendorTheme.navy,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 20, 20),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF4F46E5)]),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: VendorTheme.indigo.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6)),
                      ],
                    ),
                    child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ELIOR PLATOS',
                            style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5)),
                        Text('Vendor Kitchen & Order Portal',
                            style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  IconButton(onPressed: _configServer, icon: const Icon(Icons.tune_rounded, color: Colors.white70)),
                ],
              ),
            ),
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
                          const Text('Kitchen Sign In', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: VendorTheme.navy)),
                          const SizedBox(height: 4),
                          const Text(
                            'Manage incoming orders, live prep queue, and daily stock.',
                            style: TextStyle(fontSize: 13.5, color: VendorTheme.muted),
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
                              child: Text(auth.error!, style: const TextStyle(color: VendorTheme.danger, fontSize: 13)),
                            ),
                            const SizedBox(height: 14),
                          ],
                          TextField(
                            controller: _emailCtrl,
                            decoration: const InputDecoration(labelText: 'Vendor Email or ID', prefixIcon: Icon(Icons.store_outlined)),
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
                            child: TextButton(onPressed: _forgotPassword, child: const Text('Forgot Password?')),
                          ),
                          const SizedBox(height: 6),
                          ElevatedButton(
                            onPressed: auth.loading ? null : _submit,
                            child: auth.loading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Text('Sign In to Kitchen'),
                          ),
                          const SizedBox(height: 24),
                          const Row(
                            children: [
                              Expanded(child: Divider()),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 10),
                                child: Text('DEMO KITCHENS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: VendorTheme.muted)),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _VendorDemoTile(
                                  title: 'Spice Route',
                                  sub: 'VEN001 • CAF001',
                                  onTap: () {
                                    _emailCtrl.text = 'vendor@elior.com';
                                    _pwdCtrl.text = 'Vendor@123';
                                    _submit();
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _VendorDemoTile(
                                  title: 'Green Bowl',
                                  sub: 'VEN002 • CAF001',
                                  onTap: () {
                                    _emailCtrl.text = 'vendor2@elior.com';
                                    _pwdCtrl.text = 'Vendor@123';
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

class _VendorDemoTile extends StatelessWidget {
  final String title;
  final String sub;
  final VoidCallback onTap;
  const _VendorDemoTile({required this.title, required this.sub, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: VendorTheme.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: VendorTheme.border),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 16,
              backgroundColor: VendorTheme.indigoLight,
              child: Icon(Icons.restaurant, color: VendorTheme.indigo, size: 16),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(sub, style: const TextStyle(fontSize: 10.5, color: VendorTheme.muted), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
