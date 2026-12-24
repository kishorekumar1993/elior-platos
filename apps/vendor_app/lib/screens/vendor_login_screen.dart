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
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF312E81)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFF97316), Color(0xFFEA580C)]),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: VendorTheme.accent.withValues(alpha: 0.4),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.soup_kitchen_rounded, color: Colors.white, size: 26),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ELIOR PLATOS',
                                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.6),
                              ),
                              Text(
                                'Vendor Kitchen Operations',
                                style: TextStyle(fontSize: 12.5, color: Color(0xFFC7D2FE), fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _configServer,
                          tooltip: 'Server Settings',
                          icon: const Icon(Icons.tune_rounded, color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Kitchen highlights strip
                    Row(
                      children: [
                        _FeaturePill(icon: Icons.bolt_rounded, label: 'Live Orders'),
                        const SizedBox(width: 8),
                        _FeaturePill(icon: Icons.inventory_2_outlined, label: 'Stock Control'),
                        const SizedBox(width: 8),
                        _FeaturePill(icon: Icons.qr_code_2_rounded, label: 'OTP Pickup'),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Elevated Sign In Card
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Kitchen Sign In',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: VendorTheme.navy),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Access your live order queue, menu dishes & daily revenue.',
                            style: TextStyle(fontSize: 13, color: VendorTheme.muted),
                          ),
                          const SizedBox(height: 18),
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
                            decoration: const InputDecoration(
                              labelText: 'Vendor Email or ID',
                              prefixIcon: Icon(Icons.storefront_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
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
                          const SizedBox(height: 4),
                          ElevatedButton.icon(
                            onPressed: auth.loading ? null : _submit,
                            icon: auth.loading
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Icon(Icons.login_rounded, size: 19),
                            label: Text(auth.loading ? 'Connecting...' : 'Open Kitchen Dashboard'),
                          ),
                          const SizedBox(height: 20),
                          const Row(
                            children: [
                              Expanded(child: Divider()),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'QUICK DEMO KITCHENS',
                                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: VendorTheme.muted, letterSpacing: 0.6),
                                ),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _VendorDemoTile(
                            title: 'Spice Route Kitchen',
                            sub: 'VEN001 • North & South Indian • CAF001',
                            icon: Icons.rice_bowl_rounded,
                            color: VendorTheme.accent,
                            onTap: () {
                              _emailCtrl.text = 'vendor@elior.com';
                              _pwdCtrl.text = 'Vendor@123';
                              _submit();
                            },
                          ),
                          const SizedBox(height: 8),
                          _VendorDemoTile(
                            title: 'Green Bowl & Co.',
                            sub: 'VEN002 • Healthy Bowls & Salads • CAF001',
                            icon: Icons.eco_rounded,
                            color: VendorTheme.teal,
                            onTap: () {
                              _emailCtrl.text = 'vendor2@elior.com';
                              _pwdCtrl.text = 'Vendor@123';
                              _submit();
                            },
                          ),
                          const SizedBox(height: 8),
                          _VendorDemoTile(
                            title: 'Brew & Bite Café',
                            sub: 'VEN003 • Beverages & Bakery • CAF002',
                            icon: Icons.coffee_rounded,
                            color: VendorTheme.indigo,
                            onTap: () {
                              _emailCtrl.text = 'vendor3@elior.com';
                              _pwdCtrl.text = 'Vendor@123';
                              _submit();
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeaturePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFFFDBA74), size: 14),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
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
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _VendorDemoTile({
    required this.title,
    required this.sub,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: VendorTheme.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: VendorTheme.border),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: VendorTheme.navy)),
                  Text(sub, style: const TextStyle(fontSize: 11, color: VendorTheme.muted), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: VendorTheme.muted),
          ],
        ),
      ),
    );
  }
}
