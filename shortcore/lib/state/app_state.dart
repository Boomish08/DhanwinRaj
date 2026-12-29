import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/short_report.dart';
import '../data/repositories/report_repository.dart';

class AppState extends ChangeNotifier {
  AppState({required this.repository, required this.preferences});

  final ReportRepository repository;
  final SharedPreferences preferences;
  List<ShortReport> reports = const [];
  bool isLoading = true;
  String? errorMessage;

  String get preferredUnit => preferences.getString('preferred_unit') ?? 'g';

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      reports = await repository.getAll();
    } catch (error) {
      errorMessage = 'Could not load your saved reports: $error';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<ShortReport> saveReport(ShortReport report) async {
    final saved = await repository.save(report);
    reports = await repository.getAll();
    notifyListeners();
    return saved;
  }

  Future<void> deleteReport(String id) async {
    await repository.delete(id);
    reports = await repository.getAll();
    notifyListeners();
  }

  Future<void> setPreferredUnit(String unit) async {
    await preferences.setString('preferred_unit', unit);
    notifyListeners();
  }
}
