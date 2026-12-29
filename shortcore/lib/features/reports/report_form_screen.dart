import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/shortcore_widgets.dart';
import '../../data/models/short_report.dart';
import '../../state/app_state.dart';

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({super.key, required this.state, this.existing});

  final AppState state;
  final ShortReport? existing;

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  static const _uuid = Uuid();
  final _formKey = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _address = TextEditingController();
  final _area = TextEditingController();
  final _city = TextEditingController();
  final _receipt = TextEditingController();
  final _product = TextEditingController();
  final _expected = TextEditingController();
  final _measured = TextEditingController();
  final _notes = TextEditingController();
  final _summary = TextEditingController();
  final _imagePicker = ImagePicker();

  late DateTime _purchaseDate;
  late String _unit;
  late ReportStatus _status;
  late List<String> _photos;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final report = widget.existing;
    _purchaseDate = report?.purchaseDate ?? DateTime.now();
    _unit = report?.unit ?? widget.state.preferredUnit;
    _status = report?.status ?? ReportStatus.draft;
    _photos = [...?report?.evidencePaths];
    _shop.text = report?.shopName ?? '';
    _address.text = report?.address ?? '';
    _area.text = report?.area ?? '';
    _city.text = report?.city ?? '';
    _receipt.text = report?.receiptNumber ?? '';
    _product.text = report?.productName ?? '';
    _expected.text = report?.expectedWeight.toString() ?? '';
    _measured.text = report?.measuredWeight.toString() ?? '';
    _notes.text = report?.notes ?? '';
    _summary.text = report?.summary ?? '';
  }

  @override
  void dispose() {
    _shop.dispose();
    _address.dispose();
    _area.dispose();
    _city.dispose();
    _receipt.dispose();
    _product.dispose();
    _expected.dispose();
    _measured.dispose();
    _notes.dispose();
    _summary.dispose();
    super.dispose();
  }

  double? get _expectedValue => double.tryParse(_expected.text.trim());
  double? get _measuredValue => double.tryParse(_measured.text.trim());

  WeightCalculation? get _calculation {
    final expected = _expectedValue;
    final measured = _measuredValue;
    if (expected == null || measured == null || expected <= 0 || measured < 0) {
      return null;
    }
    return calculateWeightDifference(
      expected: expected,
      measured: measured,
      unit: _unit,
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _purchaseDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date != null) setState(() => _purchaseDate = date);
  }

  Future<void> _addPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.teal,
                ),
                title: const Text('Take a photo'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.teal,
                ),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    if (source == ImageSource.gallery) {
      final images = await _imagePicker.pickMultiImage(imageQuality: 90);
      if (images.isNotEmpty && mounted) {
        setState(() => _photos.addAll(images.map((image) => image.path)));
      }
    } else {
      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );
      if (image != null && mounted) setState(() => _photos.add(image.path));
    }
  }

  void _generateSummary() {
    final calc = _calculation;
    if (_shop.text.trim().isEmpty ||
        _product.text.trim().isEmpty ||
        calc == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add the shop, product and valid measurements first.'),
        ),
      );
      return;
    }
    final location = [
      _address.text.trim(),
      _area.text.trim(),
      _city.text.trim(),
    ].where((part) => part.isNotEmpty).join(', ');
    final receipt = _receipt.text.trim().isEmpty
        ? ''
        : ' Receipt number: ${_receipt.text.trim()}.';
    final notes = _notes.text.trim().isEmpty
        ? ''
        : ' My observations: ${_notes.text.trim()}';
    setState(() {
      _summary.text =
          'I would like to report a suspected weight discrepancy involving ${_product.text.trim()}, purchased at ${_shop.text.trim()}${location.isEmpty ? '' : ' at $location'} on ${DateFormat('d MMMM yyyy').format(_purchaseDate)}. The product label indicated ${_expected.text.trim()} $_unit, while my measurement was ${_measured.text.trim()} $_unit, a suspected shortage of ${calc.shortageGrams.toStringAsFixed(1)} grams (${calc.percentage.toStringAsFixed(1)}%).$receipt$notes I request that the matter be reviewed.';
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final expected = _expectedValue!;
    final measured = _measuredValue!;
    final now = DateTime.now();
    final old = widget.existing;
    final location = [
      _address.text.trim(),
      _area.text.trim(),
      _city.text.trim(),
    ].where((part) => part.isNotEmpty).join(', ');
    final report = ShortReport(
      id: old?.id ?? _uuid.v4(),
      shopName: _shop.text.trim(),
      address: _address.text.trim(),
      area: _area.text.trim(),
      city: _city.text.trim(),
      purchaseDate: _purchaseDate,
      receiptNumber: _receipt.text.trim(),
      productName: _product.text.trim(),
      expectedWeight: expected,
      measuredWeight: measured,
      unit: _unit,
      notes: _notes.text.trim(),
      summary: _summary.text.trim().isEmpty
          ? 'I would like to report a suspected weight discrepancy involving ${_product.text.trim()}, purchased at ${_shop.text.trim()}${location.isEmpty ? '' : ' at $location'} on ${DateFormat('d MMMM yyyy').format(_purchaseDate)}. The product label indicated ${_expected.text.trim()} $_unit, while my measurement was ${_measured.text.trim()} $_unit, a suspected shortage of ${_calculation!.shortageGrams.toStringAsFixed(1)} grams (${_calculation!.percentage.toStringAsFixed(1)}%).${_notes.text.trim().isEmpty ? '' : ' My observations: ${_notes.text.trim()}'} I request that the matter be reviewed.'
          : _summary.text.trim(),
      status: _status,
      evidencePaths: _photos,
      createdAt: old?.createdAt ?? now,
      updatedAt: now,
    );

    setState(() => _saving = true);
    try {
      await widget.state.saveReport(report);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save the report: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.existing == null ? 'Create report' : 'Edit report'),
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _formSection(
            title: 'Shop details',
            subtitle: 'Enter details from your own purchase.',
            children: [
              _textField(
                _shop,
                'Shop name',
                required: true,
                icon: Icons.storefront_outlined,
              ),
              const SizedBox(height: 10),
              _textField(
                _address,
                'Street address',
                required: true,
                icon: Icons.location_on_outlined,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _textField(_area, 'Area', required: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _textField(_city, 'City', required: true)),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _selectDate,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  'Purchase date · ${DateFormat('d MMM yyyy').format(_purchaseDate)}',
                ),
              ),
              const SizedBox(height: 10),
              _textField(
                _receipt,
                'Receipt number (optional)',
                icon: Icons.receipt_outlined,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _formSection(
            title: 'Weight measurements',
            subtitle: 'Use the same unit for both measurements.',
            children: [
              _textField(
                _product,
                'Product name',
                required: true,
                icon: Icons.shopping_bag_outlined,
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _textField(
                      _expected,
                      'Expected weight',
                      required: true,
                      numeric: true,
                      icon: Icons.inventory_2_outlined,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _textField(
                      _measured,
                      'Measured weight',
                      required: true,
                      numeric: true,
                      icon: Icons.scale_outlined,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _unit,
                decoration: const InputDecoration(
                  labelText: 'Measurement unit',
                  prefixIcon: Icon(Icons.straighten_rounded),
                ),
                items: const [
                  DropdownMenuItem(value: 'g', child: Text('Grams (g)')),
                  DropdownMenuItem(value: 'kg', child: Text('Kilograms (kg)')),
                ],
                onChanged: (value) => setState(() => _unit = value ?? 'g'),
              ),
              if (_calculation != null) ...[
                const SizedBox(height: 12),
                _CalculationPreview(calculation: _calculation!),
              ],
            ],
          ),
          const SizedBox(height: 14),
          _formSection(
            title: 'Photo evidence',
            subtitle: 'Add photos of the product, label, receipt or weighing process.',
            children: [
              OutlinedButton.icon(
                onPressed: _addPhoto,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('Add photo'),
              ),
              if (_photos.isNotEmpty) ...[
                const SizedBox(height: 13),
                SizedBox(
                  height: 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _photos.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 10),
                    itemBuilder: (context, index) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        EvidenceThumbnail(
                          path: _photos[index],
                          onTap: () => _showPhoto(context, _photos[index]),
                        ),
                        Positioned(
                          right: -5,
                          top: -7,
                          child: IconButton(
                            tooltip: 'Remove photo',
                            visualDensity: VisualDensity.compact,
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.red,
                            ),
                            onPressed: () =>
                                setState(() => _photos.removeAt(index)),
                            icon: const Icon(Icons.close_rounded, size: 17),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          _formSection(
            title: 'Evidence notes',
            subtitle: 'Describe the weighing process, packaging, receipt or anything else you noticed.',
            children: [
              TextFormField(
                controller: _notes,
                minLines: 3,
                maxLines: 6,
                maxLength: 1200,
                decoration: const InputDecoration(
                  hintText: 'Add your observations…',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _formSection(
            title: 'Complaint summary',
            subtitle: 'Review and edit the wording before you share it.',
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _generateSummary,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: const Text('Generate summary'),
                ),
              ),
              TextFormField(
                controller: _summary,
                minLines: 4,
                maxLines: 8,
                maxLength: 1600,
                decoration: const InputDecoration(
                  hintText: 'Your complaint summary will appear here.',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _formSection(
            title: 'Report status',
            subtitle: 'You can update this status at any time.',
            children: [
              DropdownButtonFormField<ReportStatus>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: ReportStatus.values
                    .map(
                      (status) => DropdownMenuItem(
                        value: status,
                        child: Text(status.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _status = value ?? ReportStatus.draft),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(_saving ? 'Saving…' : 'Save report'),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _formSection({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    ),
  );

  Widget _textField(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool numeric = false,
    IconData? icon,
    ValueChanged<String>? onChanged,
  }) => TextFormField(
    controller: controller,
    keyboardType: numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
    onChanged: onChanged,
    validator: (value) {
      final text = value?.trim() ?? '';
      if (required && text.isEmpty) return 'Enter ${label.toLowerCase()}.';
      if (numeric && text.isNotEmpty) {
        final number = double.tryParse(text);
        if (number == null || !number.isFinite) return 'Enter a valid number.';
        if (label == 'Expected weight' && number <= 0) {
          return 'Must be greater than zero.';
        }
        if (label == 'Measured weight' && number < 0) {
          return 'Cannot be negative.';
        }
      }
      return null;
    },
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: icon == null ? null : Icon(icon, size: 19),
    ),
  );
}

class _CalculationPreview extends StatelessWidget {
  const _CalculationPreview({required this.calculation});

  final WeightCalculation calculation;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: calculation.isShort
          ? const Color(0xFFFFF4E8)
          : const Color(0xFFEAF7F4),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(
          calculation.isShort
              ? Icons.info_outline_rounded
              : Icons.check_circle_outline_rounded,
          color: calculation.isShort ? AppColors.orange : AppColors.teal,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            calculation.isShort
                ? 'Suspected shortage: ${calculation.shortageGrams.toStringAsFixed(1)} g (${calculation.percentage.toStringAsFixed(1)}%)'
                : 'Measured weight is equal to or greater than expected; no shortage is calculated.',
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              fontWeight: FontWeight.w600,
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
