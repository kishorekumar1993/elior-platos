import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/router.dart';
import '../core/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: EliorEmployeeApp()));
}

class EliorEmployeeApp extends ConsumerWidget {
  const EliorEmployeeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'ELIOR PLATOS Employee',
      debugShowCheckedModeBanner: false,
      theme: PlatosTheme.light,
      routerConfig: router,
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth <= 540) {
              return child ?? const SizedBox.shrink();
            }
            return Container(
              color: const Color(0xFFE2E8F0),
              child: Center(
                child: Container(
                  width: 460,
                  height: constraints.maxHeight,
                  decoration: BoxDecoration(
                    color: PlatosTheme.bg,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 32,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: child,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
