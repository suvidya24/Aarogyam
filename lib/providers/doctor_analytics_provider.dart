import 'package:flutter/foundation.dart';
import '../models/doctor_analytics_models.dart';
import '../services/fake_doctor_analytics_service.dart';

class DoctorAnalyticsProvider extends ChangeNotifier {
  final FakeDoctorAnalyticsService _service = FakeDoctorAnalyticsService();

  String _selectedFilter = 'Monthly';
  String get selectedFilter => _selectedFilter;

  late SeniorDoctorAnalyticsModel _seniorData;
  SeniorDoctorAnalyticsModel get seniorData => _seniorData;

  late JuniorDoctorAnalyticsModel _juniorData;
  JuniorDoctorAnalyticsModel get juniorData => _juniorData;

  DoctorAnalyticsProvider() {
    _seniorData = _service.getSeniorAnalyticsFor(_selectedFilter);
    _juniorData = _service.getJuniorAnalyticsFor(_selectedFilter);
  }

  void setFilter(String filter) {
    if (_selectedFilter != filter) {
      _selectedFilter = filter;
      _seniorData = _service.getSeniorAnalyticsFor(filter);
      _juniorData = _service.getJuniorAnalyticsFor(filter);
      notifyListeners();
    }
  }

  String getDateRangeText() {
    switch (_selectedFilter) {
      case 'Today':
        return '28 Jun 2026';
      case 'Weekly':
        return '22 Jun 2026 - 28 Jun 2026';
      case 'Yearly':
        return '01 Jan 2026 - 31 Dec 2026';
      case 'Monthly':
      default:
        return '01 Jun 2026 - 30 Jun 2026';
    }
  }
}
