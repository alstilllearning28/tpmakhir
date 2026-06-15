import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CurrencyController extends ChangeNotifier {
  // Exchange rates (relative to USD)
  Map<String, double> _rates = {
    'USD': 1.0,
    'IDR': 15850.0,
    'JPY': 149.5,
    'EUR': 0.92,
    'GBP': 0.79,
  };

  final Map<String, String> currencySymbols = {
    'USD': '\$',
    'IDR': 'Rp',
    'JPY': '¥',
    'EUR': '€',
    'GBP': '£',
  };

  final Map<String, String> currencyNames = {
    'USD': 'US Dollar',
    'IDR': 'Rupiah Indonesia',
    'JPY': 'Yen Jepang',
    'EUR': 'Euro',
    'GBP': 'Pound Sterling',
  };

  String _fromCurrency = 'USD';
  String _toCurrency = 'IDR';
  double _amount = 1.0;
  bool _isLoadingRates = false;
  DateTime? _lastUpdated;
  String? _rateError;

  String get fromCurrency => _fromCurrency;
  String get toCurrency => _toCurrency;
  double get amount => _amount;
  Map<String, double> get rates => _rates;
  bool get isLoadingRates => _isLoadingRates;
  DateTime? get lastUpdated => _lastUpdated;
  String? get rateError => _rateError;

  double get convertedAmount {
    final fromRate = _rates[_fromCurrency] ?? 1.0;
    final toRate = _rates[_toCurrency] ?? 1.0;
    return (_amount / fromRate) * toRate;
  }

  double convertAmount(double amount, String from, String to) {
    final fromRate = _rates[from] ?? 1.0;
    final toRate = _rates[to] ?? 1.0;
    return (amount / fromRate) * toRate;
  }

  /// Fetch realtime exchange rates from API
  Future<void> fetchRates() async {
    if (_isLoadingRates) return;
    _isLoadingRates = true;
    _rateError = null;
    notifyListeners();

    try {
      final fetchedRates = await ApiService.getExchangeRates('USD');
      if (fetchedRates.isNotEmpty) {
        _rates = fetchedRates;
        _lastUpdated = DateTime.now();
      }
    } catch (e) {
      _rateError = 'Gagal memuat kurs: $e';
    } finally {
      _isLoadingRates = false;
      notifyListeners();
    }
  }

  void setFromCurrency(String currency) {
    _fromCurrency = currency;
    notifyListeners();
  }

  void setToCurrency(String currency) {
    _toCurrency = currency;
    notifyListeners();
  }

  void setAmount(double amount) {
    _amount = amount;
    notifyListeners();
  }

  void swap() {
    final temp = _fromCurrency;
    _fromCurrency = _toCurrency;
    _toCurrency = temp;
    notifyListeners();
  }

  // --- Timezone Conversion ---
  static const Map<String, int> timezoneOffsets = {
    'WIB': 7,
    'WITA': 8,
    'WIT': 9,
    'London (GMT)': 0,
    'London (BST)': 1,
  };

  static const Map<String, String> timezoneDescriptions = {
    'WIB': 'Waktu Indonesia Barat (UTC+7)',
    'WITA': 'Waktu Indonesia Tengah (UTC+8)',
    'WIT': 'Waktu Indonesia Timur (UTC+9)',
    'London (GMT)': 'Greenwich Mean Time (UTC+0)',
    'London (BST)': 'British Summer Time (UTC+1)',
  };

  DateTime getTimeForZone(String zone) {
    final now = DateTime.now().toUtc();
    final offset = timezoneOffsets[zone] ?? 0;
    return now.add(Duration(hours: offset));
  }

  Map<String, DateTime> getAllTimes() {
    final times = <String, DateTime>{};
    for (final zone in timezoneOffsets.keys) {
      times[zone] = getTimeForZone(zone);
    }
    return times;
  }
}
