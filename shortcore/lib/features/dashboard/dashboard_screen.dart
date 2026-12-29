import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/shortcore_widgets.dart';
import '../../data/models/short_report.dart';
import '../../state/app_state.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.state,
    required this.onCreate,
    required this.onViewReports,
    required this.onOpenReport,
  });

  final AppState state;
  final VoidCallback onCreate;
  final VoidCallback onViewReports;
  final ValueChanged<ShortReport> onOpenReport;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state,
    builder: (context, _) {
      final reports = state.reports;
      final drafts = reports
          .where((report) => report.status == ReportStatus.draft)
          .length;
      final completed = reports.length - drafts;
      final evidenceCount = reports.fold<int>(
        0,
        (count, report) => count + report.evidencePaths.length,
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ShortcoreLogo(size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SHORTCORE',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.7,
                          fontWeight: FontWeight.w800,
                          color: AppColors.teal,
                        ),
                      ),
                      Text(
                        'Your retail records',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Create report',
                  onPressed: onCreate,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.navy,
                  ),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _StatsHero(
              total: reports.length,
              drafts: drafts,
              completed: completed,
              evidence: evidenceCount,
            ),
            const SizedBox(height: 26),
            const SectionHeading('Quick actions'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.add_circle_outline_rounded,
                    color: AppColors.teal,
                    title: 'Create report',
                    subtitle: 'Record a purchase',
                    onTap: onCreate,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.folder_open_rounded,
                    color: AppColors.orange,
                    title: 'View reports',
                    subtitle: 'Your saved records',
                    onTap: onViewReports,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),
            SectionHeading(
              'Recent reports',
              action: reports.isEmpty ? null : 'See all',
              onAction: onViewReports,
            ),
            const SizedBox(height: 10),
            if (state.isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (state.errorMessage != null)
              _InlineError(message: state.errorMessage!, onRetry: state.load)
            else if (reports.isEmpty)
              const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Your reports will appear here',
                message: 'Nothing is stored yet. Start by entering your own shop and product details.',
              )
            else
              ...reports
                  .take(3)
                  .map(
                    (report) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ReportListTile(
                        report: report,
                        onTap: () => onOpenReport(report),
                      ),
                    ),
                  ),
          ],
        ),
      );
    },
  );
}

class _StatsHero extends StatelessWidget {
  const _StatsHero({
    required this.total,
    required this.drafts,
    required this.completed,
    required this.evidence,
  });

  final int total;
  final int drafts;
  final int completed;
  final int evidence;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.navy, Color(0xFF0D746E)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppColors.navy.withValues(alpha: 0.14),
          blurRadius: 22,
          offset: const Offset(0, 9),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Your overview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Icon(
              Icons.insights_rounded,
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatCell(label: 'Total reports', value: total),
            ),
            Expanded(
              child: _StatCell(label: 'Draft reports', value: drafts),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatCell(label: 'Completed reports', value: completed),
            ),
            Expanded(
              child: _StatCell(label: 'Evidence attached', value: evidence),
            ),
          ],
        ),
      ],
    ),
  );
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$value',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 25,
          height: 1.15,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.72),
          fontSize: 11,
        ),
      ),
    ],
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 25, color: color),
            const SizedBox(height: 14),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ],
        ),
      ),
    ),
  );
}

class ReportListTile extends StatelessWidget {
  const ReportListTile({super.key, required this.report, required this.onTap});

  final ShortReport report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFE6F7F4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                color: AppColors.teal,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.shopName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${report.productName} · ${DateFormat('d MMM yyyy').format(report.purchaseDate)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                  if (report.calculation.isShort) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${report.calculation.shortageGrams.toStringAsFixed(1)} g suspected shortage',
                      style: const TextStyle(
                        color: AppColors.orange,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            StatusBadge(status: report.status),
          ],
        ),
      ),
    ),
  );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(message, style: const TextStyle(color: AppColors.red)),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}
