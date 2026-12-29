import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/shortcore_widgets.dart';
import '../data/models/short_report.dart';
import '../data/repositories/report_repository.dart';
import '../state/app_state.dart';
import 'dashboard/dashboard_screen.dart';
import 'evidence/evidence_screen.dart';
import 'onboarding/onboarding_screen.dart';
import 'reports/report_detail_screen.dart';
import 'reports/report_form_screen.dart';
import 'reports/reports_screen.dart';
import 'settings/settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.repository,
    required this.preferences,
  });

  final ReportRepository repository;
  final SharedPreferences preferences;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final AppState _state = AppState(
    repository: widget.repository,
    preferences: widget.preferences,
  );
  bool _splashFinished = false;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_state.load());
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _splashFinished = true);
    });
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    await widget.preferences.setBool('onboarding_complete', true);
    if (mounted) setState(() {});
  }

  void _createReport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ReportFormScreen(state: _state)),
    );
  }

  void _openReport(ShortReport report) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportDetailScreen(state: _state, report: report),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_splashFinished) return const _AnimatedSplash();
    if (!(widget.preferences.getBool('onboarding_complete') ?? false)) {
      return OnboardingScreen(onFinished: _finishOnboarding);
    }
    final screens = [
      DashboardScreen(
        state: _state,
        onCreate: _createReport,
        onViewReports: () => setState(() => _tab = 1),
        onOpenReport: _openReport,
      ),
      ReportsScreen(state: _state, onOpenReport: _openReport),
      EvidenceScreen(state: _state),
      SettingsScreen(state: _state),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _tab, children: screens),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(14, 5, 14, 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.navy.withValues(alpha: 0.07),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: NavigationBar(
            height: 67,
            selectedIndex: _tab,
            backgroundColor: Colors.white,
            indicatorColor: const Color(0xFFE6F7F4),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (index) => setState(() => _tab = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.description_outlined),
                selectedIcon: Icon(Icons.description_rounded),
                label: 'Reports',
              ),
              NavigationDestination(
                icon: Icon(Icons.photo_library_outlined),
                selectedIcon: Icon(Icons.photo_library_rounded),
                label: 'Evidence',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedSplash extends StatelessWidget {
  const _AnimatedSplash();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      curve: Curves.easeInOutCubic,
      builder: (context, value, child) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color.lerp(AppColors.navy, AppColors.teal, value * 0.32)!,
              Color.lerp(
                const Color(0xFF087B74),
                AppColors.navy,
                value * 0.24,
              )!,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, (1 - value) * 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ShortcoreLogo(size: 84, light: true),
                  const SizedBox(height: 18),
                  Text(
                    'Shortcore',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Every detail, on record.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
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
