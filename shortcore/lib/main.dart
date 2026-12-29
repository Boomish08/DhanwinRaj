import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/shortcore_widgets.dart';
import 'data/repositories/report_repository.dart';
import 'features/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ShortcoreBootstrap());
}

class ShortcoreBootstrap extends StatefulWidget {
  const ShortcoreBootstrap({super.key});

  @override
  State<ShortcoreBootstrap> createState() => _ShortcoreBootstrapState();
}

class _ShortcoreBootstrapState extends State<ShortcoreBootstrap> {
  late Future<({ReportRepository repository, SharedPreferences preferences})>
  _startup = _initialize();

  Future<({ReportRepository repository, SharedPreferences preferences})>
  _initialize() async {
    final repository = await ReportRepository.open();
    final preferences = await SharedPreferences.getInstance();
    return (repository: repository, preferences: preferences);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Shortcore',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: FutureBuilder(
      future: _startup,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _StartupError(
            message: snapshot.error.toString(),
            onRetry: () => setState(() {
              _startup = _initialize();
            }),
          );
        }
        if (!snapshot.hasData) return const _StartupSplash();
        final setup = snapshot.data!;
        return AppShell(
          repository: setup.repository,
          preferences: setup.preferences,
        );
      },
    ),
  );
}

class _StartupSplash extends StatelessWidget {
  const _StartupSplash();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [AppColors.navy, Color(0xFF087B74)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [_SplashBrand()]),
    ),
  );
}

class _SplashBrand extends StatelessWidget {
  const _SplashBrand();

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.82, end: 1),
    duration: const Duration(milliseconds: 850),
    curve: Curves.easeOutBack,
    builder: (context, scale, child) => Transform.scale(
      scale: scale,
      child: Opacity(opacity: scale.clamp(0, 1), child: child),
    ),
    child: Column(
      children: [
        const ShortcoreLogo(size: 82, light: true),
        const SizedBox(height: 18),
        Text(
          'Shortcore',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 27,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          'Every detail, on record.',
          style: const TextStyle(color: Color(0xBFFFFFFF), fontSize: 13),
        ),
      ],
    ),
  );
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.red,
              size: 42,
            ),
            const SizedBox(height: 14),
            const Text(
              'Shortcore could not open local storage.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    ),
  );
}
