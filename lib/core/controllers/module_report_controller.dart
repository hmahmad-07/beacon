import 'package:flutter/widgets.dart';

import '../network/api_paths.dart';
import '../network/office_api.dart';
import '../utils/json_x.dart';
import 'hr_scope.dart';

/// One report of HR, Inventory, Finance, Purchasing or Vehicles for the month
/// and the place of its [scope], or for one day.
class ModuleReportController extends ChangeNotifier {
  ModuleReportController({
    required this.scope,
    required this.report,
    this.query = const {},
    this.byMonth = true,
    this.bySite = true,
    DateTime? day,
    this.onBody,
  }) : _day = day {
    scope.addListener(load);
    search.addListener(_tell);
    load();
  }

  final HrScope scope;
  final String report;
  final Map<String, String> query;
  final bool byMonth, bySite;
  final void Function(J body)? onBody;
  final search = TextEditingController();

  DateTime? _day;
  J? body;
  String? error;
  bool loading = true;
  int _asked = 0;
  bool _gone = false;

  DateTime? get day => _day;
  String get searched => search.text.trim().toLowerCase();

  set day(DateTime? value) {
    _day = value;
    load();
  }

  Future<void> load() async {
    final asked = ++_asked;
    loading = true;
    _tell();
    J? answer;
    String? problem;
    try {
      answer = J.of(
        await officeGet(Report.file(scope.files, report), {
          if (_day != null) 'date': isoDay(_day!) else if (byMonth) 'month': scope.monthKey,
          if (bySite && scope.site != null) scope.filter: scope.site,
          ...query,
        }),
      );
    } catch (e) {
      problem = '$e';
    }
    if (_gone || asked != _asked) return;
    if (answer != null) onBody?.call(answer);
    loading = false;
    body = answer;
    error = problem;
    _tell();
  }

  void _tell() {
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    scope.removeListener(load);
    search.dispose();
    super.dispose();
  }
}
