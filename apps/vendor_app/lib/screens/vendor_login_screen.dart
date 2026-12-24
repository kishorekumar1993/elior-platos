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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(color: VendorTheme.indigo, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.storefront, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ELIOR PLATOS', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: VendorTheme.navy)),
                            Text('Vendor Kitchen & Order Portal', style: TextStyle(fontSize: 12.5, color: VendorTheme.muted)),
                          ],
                        ),
                      ),
                      IconButton(onPressed: _configServer, icon: const Icon(Icons.settings_ethernet, color: VendorTheme.muted)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (auth.error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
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
                        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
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
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Sign In to Kitchen'),
                  ),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text('DEMO VENDOR ACCOUNTS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: VendorTheme.muted)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            _emailCtrl.text = 'vendor@elior.com';
                            _pwdCtrl.text = 'Vendor@123';
                            _submit();
                          },
                          child: const Text('Spice Route (VEN001)', style: TextStyle(fontSize: 11.5)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            _emailCtrl.text = 'vendor2@elior.com';
                            _pwdCtrl.text = 'Vendor@123';
                            _submit();
                          },
                          child: const Text('Green Bowl (VEN002)', style: TextStyle(fontSize: 11.5)),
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
    );
  }
}
