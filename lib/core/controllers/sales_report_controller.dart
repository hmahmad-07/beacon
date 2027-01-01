import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/Sales/sales_common.dart';
import '../utils/json_x.dart';
import 'sales_controller.dart';
import 'sales_period_controller.dart';

/// One list of Sales for the shared period: its search and its pages.
class SalesReportController extends ChangeNotifier {
  SalesReportController({required this.business, required this.report, required this.period, this.query = const {}})
    : _api = SalesController(business: business) {
    period.addListener(restart);
    load();
  }

  static const _typingRests = Duration(milliseconds: 450);

  final SalesBusiness business;
  final String report;
  final SalesPeriodController period;
  final Map<String, String> query;
  final SalesController _api;
  final search = TextEditingController();

  Timer? _typing;
  J? body;
  String? error;
  bool loading = true;
  int _page = 1, _asked = 0;
  bool _gone = false;

  SalesFilters get filters => period.filters;

  Map<String, dynamic> get _query => {
    ...filters.toQuery(),
    ...query,
    if (search.text.trim().isNotEmpty) 'q': search.text.trim(),
  };

  /// From the first page, for another period or another search.
  void restart() => openPage(1);

  void openPage(int page) {
    _page = page;
    load();
  }

  /// Waits until typing stops.
  void typed() {
    _typing?.cancel();
    _typing = Timer(_typingRests, restart);
  }

  Future<void> load() async {
    final asked = ++_asked;
    loading = true;
    _tell();
    J? answer;
    String? problem;
    try {
      answer = J.of(await _api.fetch(report, {..._query, 'page': _page, 'per_page': 50}));
    } catch (e) {
      problem = '$e';
    }
    if (_gone || asked != _asked) return;
    loading = false;
    body = answer;
    error = problem;
    _tell();
  }

  /// Every row of the list, for its PDF.
  Future<J> all([Map<String, String> more = const {}]) async => J.of(await _api.fetchAll(report, {..._query, ...more}));

  void _tell() {
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    period.removeListener(restart);
    _typing?.cancel();
    search.dispose();
    _api.dispose();
    super.dispose();
  }
}
