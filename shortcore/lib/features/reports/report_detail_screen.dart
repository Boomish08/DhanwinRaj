import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/shortcore_widgets.dart';
import '../../data/models/short_report.dart';
import '../../services/complaint_export_service.dart';
import '../../state/app_state.dart';
import 'report_form_screen.dart';

class ReportDetailScreen extends StatefulWidget {
  const ReportDetailScreen({
    super.key,
    required this.state,
    required this.report,
  });

  final AppState state;
  final ShortReport report;

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  bool _working = false;

  Future<void> _edit(ShortReport report) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportFormScreen(state: widget.state, existing: report),
      ),
    );
  }

  Future<void> _delete(ShortReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this report?'),
        content: const Text(
          'This also removes its attached photos from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.state.deleteReport(report.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _share(ShortReport report) async {
    setState(() => _working = true);
    try {
      await ComplaintExportService().sharePdf(report);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _setStatus(ShortReport report, ReportStatus status) async {
    await widget.state.saveReport(report.copyWith(status: status));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.state,
    builder: (context, _) {
      final report = widget.state.reports
          .where((item) => item.id == widget.report.id)
          .firstOrNull;
      if (report == null) {
        return const Scaffold(
          body: Center(child: Text('This report is no longer available.')),
        );
      }
      return Scaffold(
        appBar: AppBar(
          title: const Text('Report details'),
          actions: [
            PopupMenuButton<ReportStatus>(
              tooltip: 'Update report status',
              onSelected: (status) => _setStatus(report, status),
              itemBuilder: (context) => ReportStatus.values
                  .map(
                    (status) => PopupMenuItem(
                      value: status,
                      child: Row(
                        children: [
                          if (status == report.status)
                            const Icon(Icons.check_rounded, size: 18),
                          if (status == report.status) const SizedBox(width: 8),
                          Text(status.label),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              icon: const Icon(Icons.more_vert_rounded),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    report.shopName,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                StatusBadge(status: report.status),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              '${report.productName}  ·  ${DateFormat('d MMM yyyy').format(report.purchaseDate)}',
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            _DetailsCard(
              title: 'Shop details',
              icon: Icons.storefront_outlined,
              children: [
                _DetailLine(
                  'Address',
                  _join([report.address, report.area, report.city]),
                ),
                _DetailLine(
                  'Purchase date',
                  DateFormat('d MMMM yyyy').format(report.purchaseDate),
                ),
                if (report.receiptNumber.isNotEmpty)
                  _DetailLine('Receipt number', report.receiptNumber),
              ],
            ),
            const SizedBox(height: 12),
            _DetailsCard(
              title: 'Weight measurements',
              icon: Icons.scale_outlined,
              children: [
                _DetailLine(
                  'Expected',
                  '${_number(report.expectedWeight)} ${report.unit}',
                ),
                _DetailLine(
                  'Measured',
                  '${_number(report.measuredWeight)} ${report.unit}',
                ),
                _DetailLine(
                  'Suspected shortage',
                  '${_number(report.calculation.shortageGrams)} g',
                  emphasis: report.calculation.isShort,
                ),
                _DetailLine(
                  'Difference',
                  '${_number(report.calculation.percentage)}%',
                ),
                if (!report.calculation.isShort)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'The measured weight is equal to or greater than the expected weight. No shortage is calculated.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (report.evidencePaths.isNotEmpty) ...[
              _DetailsCard(
                title: 'Photo evidence (${report.evidencePaths.length})',
                icon: Icons.photo_library_outlined,
                children: [
                  SizedBox(
                    height: 88,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: report.evidencePaths.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 9),
                      itemBuilder: (context, index) => EvidenceThumbnail(
                        path: report.evidencePaths[index],
                        onTap: () =>
                            _showPhoto(context, report.evidencePaths[index]),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (report.notes.isNotEmpty) ...[
              _DetailsCard(
                title: 'Evidence notes',
                icon: Icons.sticky_note_2_outlined,
                children: [
                  Text(report.notes, style: const TextStyle(height: 1.5)),
                ],
              ),
              const SizedBox(height: 12),
            ],
            _DetailsCard(
              title: 'Complaint summary',
              icon: Icons.description_outlined,
              children: [
                SelectableText(
                  report.summary.isEmpty
                      ? 'No summary has been added.'
                      : report.summary,
                  style: const TextStyle(height: 1.55),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _working ? null : () => _share(report),
                icon: _working
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded),
                label: Text(_working ? 'Preparing PDF…' : 'Export & share PDF'),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _edit(report),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  tooltip: 'Delete report',
                  onPressed: () => _delete(report),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(52, 52),
                    foregroundColor: AppColors.red,
                    backgroundColor: const Color(0xFFFFECEA),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: AppColors.teal),
              const SizedBox(width: 9),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    ),
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.label, this.value, {this.emphasis = false});

  final String label;
  final String value;
  final bool emphasis;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 126,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: emphasis ? AppColors.orange : AppColors.navy,
            ),
          ),
        ),
      ],
    ),
  );
}

void _showPhoto(BuildContext context, String path) {
  showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.file(File(path), fit: BoxFit.contain),
        ),
      ),
    ),
  );
}

String _join(List<String> values) =>
    values.where((value) => value.trim().isNotEmpty).join(', ');

String _number(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(2);
