import 'sales_common.dart';
import 'sales_models.dart';

/// Sales of one day: "31 Dec, 12 bills, 8 clients, PKR 45,000".
class SalesDay {
  const SalesDay({
    required this.date,
    required this.totals,
    required this.clientCount,
  });

  /// `2026-12-31`
  final String date;
  final SalesTotals totals;
  final int clientCount;

  factory SalesDay.fromJson(Map<String, dynamic> map) => SalesDay(
    date: salesString(map['date']) ?? '',
    totals: SalesTotals.fromJson(map),
    clientCount: salesInt(map['client_count']),
  );
}

/// Sales of one outlet ("CC TUCK SHOP") in the period.
class SalesOutlet {
  const SalesOutlet({
    required this.id,
    required this.name,
    required this.orderCount,
    required this.clientCount,
    required this.amount,
    required this.quantity,
  });

  final String id;
  final String name;
  final int orderCount;
  final int clientCount;
  final double amount;
  final double quantity;

  factory SalesOutlet.fromJson(Map<String, dynamic> map) => SalesOutlet(
    id: salesString(map['shop_id']) ?? '',
    name: salesString(map['shop_name']) ?? 'Unnamed outlet',
    orderCount: salesInt(map['order_count']),
    clientCount: salesInt(map['client_count']),
    amount: salesDouble(map['sales_amount']),
    quantity: salesDouble(map['sales_quantity']),
  );
}

class SalesBillItem {
  const SalesBillItem({
    required this.name,
    required this.quantity,
    required this.rate,
    required this.amount,
  });

  final String name;
  final double quantity;
  final double rate;
  final double amount;

  factory SalesBillItem.fromJson(Map<String, dynamic> map) => SalesBillItem(
    name: salesString(map['name']) ?? 'Unnamed product',
    quantity: salesDouble(map['quantity']),
    rate: salesDouble(map['rate']),
    amount: salesDouble(map['amount']),
  );
}

/// One bill or return with its products.
class SalesBill {
  const SalesBill({
    required this.billNo,
    required this.date,
    required this.time,
    required this.shopName,
    required this.type,
    required this.erpType,
    required this.counted,
    required this.clientId,
    required this.clientName,
    required this.clientType,
    required this.createdBy,
    required this.amount,
    required this.quantity,
    required this.items,
  });

  final String billNo;
  final String date;

  /// `14:05`, or null when the ERP saved only the date.
  final String? time;

  final String? shopName;

  /// SALE, RETURN, SECURITY or UNCLASSIFIED.
  final String type;

  /// The ERP's own word for the type, such as SALEORDER; null when blank.
  final String? erpType;

  /// Whether the amount is part of the net sales.
  final bool counted;
  final String? clientId;
  final String clientName;
  final String? clientType;
  final String? createdBy;
  final double amount;
  final double quantity;
  final List<SalesBillItem> items;

  factory SalesBill.fromJson(Map<String, dynamic> map) => SalesBill(
    billNo: salesString(map['bill_no']) ?? '-',
    date: salesString(map['date']) ?? '',
    time: salesString(map['time']),
    shopName: salesString(map['shop_name']),
    type: salesString(map['type']) ?? 'UNCLASSIFIED',
    erpType: salesString(map['erp_type']),
    counted: map['counted'] == true,
    clientId: salesString(map['client_id']),
    clientName: salesString(map['client_name']) ?? 'No client on the bill',
    clientType: salesString(map['client_type']),
    createdBy: salesString(map['created_by']),
    amount: salesDouble(map['amount']),
    quantity: salesDouble(map['quantity']),
    items: _list(map['items'], SalesBillItem.fromJson),
  );
}

/// Every day of a period with its totals, and one page of its bills.
class SalesActivity {
  const SalesActivity({
    required this.days,
    required this.outlets,
    required this.bills,
    required this.totals,
    required this.clientCount,
    required this.meta,
    this.sections = all,
  });

  static const all = {'invoices', 'orders', 'balances'};

  /// Newest first; days without a bill are not in it.
  final List<SalesDay> days;

  /// The one with the highest sales first.
  final List<SalesOutlet> outlets;
  final List<SalesBill> bills;
  final SalesTotals totals;
  final int clientCount;
  final SalesPageMeta meta;

  /// Parts of the ERP that are in use for the business.
  final Set<String> sections;

  /// Net sales over the days that had any.
  double get averagePerDay {
    final sold = days.where((d) => d.totals.orderCount > 0).length;
    return sold == 0 ? 0 : totals.salesAmount / sold;
  }

  factory SalesActivity.fromJson(Map<String, dynamic> body) {
    final summary = salesMap(body['summary']);
    return SalesActivity(
      days: _list(body['days'], SalesDay.fromJson),
      outlets: _list(body['outlets'], SalesOutlet.fromJson),
      bills: _list(body['data'], SalesBill.fromJson),
      totals: SalesTotals.fromJson(summary),
      clientCount: salesInt(summary['client_count']),
      meta: SalesPageMeta.fromJson(body['meta']),
      // An older server does not say it.
      sections: body['sections'] is Map
          ? {
              for (final e in (body['sections'] as Map).entries)
                if (e.value == true) '${e.key}',
            }
          : all,
    );
  }
}

List<T> _list<T>(Object? value, T Function(Map<String, dynamic>) make) => [
  if (value is List)
    for (final e in value.whereType<Map>()) make(Map<String, dynamic>.from(e)),
];
