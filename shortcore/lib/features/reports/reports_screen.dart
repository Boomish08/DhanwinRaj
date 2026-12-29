import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/shortcore_widgets.dart';
import '../../data/models/short_report.dart';
import '../../state/app_state.dart';
import '../dashboard/dashboard_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    required this.state,
    required this.onOpenReport,
  });

  final AppState state;
  final ValueChanged<ShortReport> onOpenReport;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _search = TextEditingController();
  ReportStatus? _status;
  DateTimeRange? _dateRange;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _chooseDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _dateRange,
    );
    if (range != null) setState(() => _dateRange = range);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.state,
    builder: (context, _) {
      final query = _search.text.trim().toLowerCase();
      final reports = widget.state.reports.where((report) {
        final matchesQuery =
            query.isEmpty ||
            [
              report.shopName,
              report.productName,
              report.city,
              report.area,
              report.address,
            ].any((value) => value.toLowerCase().contains(query));
        final matchesStatus = _status == null || report.status == _status;
        final matchesDate =
            _dateRange == null ||
            (!report.purchaseDate.isBefore(_dateRange!.start) &&
                !report.purchaseDate.isAfter(
                  DateTime(
                    _dateRange!.end.year,
                    _dateRange!.end.month,
                    _dateRange!.end.day,
                    23,
                    59,
                    59,
                  ),
                ));
        return matchesQuery && matchesStatus && matchesDate;
      }).toList();

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reports',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Search and review your saved records.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search shop or product',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _search.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                        label: 'All',
                        selected: _status == null,
                        onTap: () => setState(() => _status = null),
                      ),
                      for (final status in ReportStatus.values)
                        _FilterChip(
                          label: status.label,
                          selected: _status == status,
                          onTap: () => setState(() => _status = status),
                        ),
                      const SizedBox(width: 4),
                      OutlinedButton.icon(
                        onPressed: _chooseDates,
                        icon: const Icon(Icons.date_range_rounded, size: 18),
                        label: Text(
                          _dateRange == null
                              ? 'Dates'
                              : '${DateFormat('d MMM').format(_dateRange!.start)}–${DateFormat('d MMM').format(_dateRange!.end)}',
                        ),
                      ),
                      if (_dateRange != null)
                        IconButton(
                          tooltip: 'Clear date filter',
                          onPressed: () => setState(() => _dateRange = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: widget.state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : reports.isEmpty
                ? EmptyState(
                    icon: widget.state.reports.isEmpty
                        ? Icons.receipt_long_outlined
                        : Icons.search_off_rounded,
                    title: widget.state.reports.isEmpty
                        ? 'No reports yet'
                        : 'No matching reports',
                    message: widget.state.reports.isEmpty
                        ? 'Create a report using details from your own purchase.'
                        : 'Try changing your search or filters.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: reports.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) => ReportListTile(
                      report: reports[index],
                      onTap: () => widget.onOpenReport(reports[index]),
                    ),
                  ),
          ),
        ],
      );
    },
  );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: const Color(0xFFE1F4F1),
      labelStyle: TextStyle(
        color: selected ? AppColors.teal : AppColors.muted,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      side: BorderSide(
        color: selected
            ? AppColors.teal.withValues(alpha: 0.3)
            : AppColors.border,
      ),
    ),
  );
}
