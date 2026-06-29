import 'package:flutter/foundation.dart';
import '../models/admin_analytics_model.dart';
import '../services/fake_admin_analytics_service.dart';

class AdminAnalyticsProvider extends ChangeNotifier {
  final FakeAdminAnalyticsService _service = FakeAdminAnalyticsService();

  String _selectedFilter = 'Monthly';
  String get selectedFilter => _selectedFilter;

  late AdminAnalyticsModel _analyticsData;
  AdminAnalyticsModel get analyticsData => _analyticsData;

  AdminAnalyticsProvider() {
    _analyticsData = _service.getAnalyticsFor(_selectedFilter);
  }

  void setFilter(String filter) {
    if (_selectedFilter != filter) {
      _selectedFilter = filter;
      _analyticsData = _service.getAnalyticsFor(filter);
      notifyListeners();
    }
  }

  String getDateRangeText() {
    // Demo dates just like the prompt asked for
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
