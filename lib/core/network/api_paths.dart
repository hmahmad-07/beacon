/// Every address of the unified backend's API, in one place.
abstract final class ApiPath {
  // Sign-in and the person
  static const login = '/auth/login', logout = '/auth/logout', check = '/auth/check';
  static const me = '/me', profile = '/profile', home = '/home';

  // Notifications
  static const notifications = '/notifications',
      unread = '/notifications/count',
      markRead = '/notifications/read',
      phone = '/notifications/phone',
      activity = '/activity';
  static String notification(int id) => '$notifications/$id';

  // People
  static const people = '/people';
  static String person(Object id) => '$people/$id';
  static String personDay(Object id) => '$people/$id/day';
  static String personReport(Object id) => '$people/$id/report.pdf';

  // FieldFlo
  static const fieldfloDaily = '/fieldflo/daily',
      fieldfloActivity = '/fieldflo/activity',
      attendance = '/fieldflo/attendance',
      visits = '/fieldflo/visits',
      orders = '/fieldflo/orders',
      skus = '/fieldflo/skus',
      shops = '/fieldflo/shops';
  static String visit(int id) => '$visits/$id';

  // Al Azeem
  static const alazeemDaily = '/alazeem/daily', tasks = '/alazeem/tasks', checklists = '/alazeem/checklists';
  static String sheet(int id) => '/alazeem/sheet/$id';

  // WhatsApp
  static const whatsapp = '/whatsapp', chats = '/whatsapp/chats';
  static String chat(int id) => '$chats/$id';
  static String chatFile(int id) => '/whatsapp/media/$id';

  // Costing
  static const costing = '/costing/overview',
      quotations = '/costing/quotations',
      dishes = '/costing/dishes',
      dishRequests = '/costing/requests',
      rates = '/costing/rates',
      pricingRules = '/costing/policy';
  static String quotation(int id) => '$quotations/$id';
  static String quotationPdf(int id) => '$quotations/$id/document.pdf';
  static String dish(int id) => '$dishes/$id';
  static String rate(int id) => '$rates/$id';

  // Admin
  static const users = '/admin/users', adminActivity = '/admin/activity';
  static String adminList(String kind) => '/admin/lists/$kind';

  /// An Excel file with the filters of the list it belongs to.
  static String export(String name) => '/export/$name';
}

/// The reports of the ERP's API. A file is called after its module and its
/// report: `hr_people.php`, `sales_cc_rates.php`.
abstract final class Report {
  static const overview = 'overview';

  // HR
  static const attendance = 'attendance',
      salary = 'salary',
      person = 'person',
      people = 'people',
      moves = 'moves',
      leaves = 'leaves',
      records = 'records';

  // Inventory and purchasing
  static const balance = 'balance',
      itemCard = 'item_card',
      days = 'days',
      flow = 'flow',
      document = 'document',
      expiring = 'expiring',
      suppliers = 'suppliers',
      prices = 'prices',
      orders = 'orders',
      quotes = 'quotes';

  // Finance
  static const money = 'money',
      profit = 'profit',
      parties = 'parties',
      lines = 'lines',
      vouchers = 'vouchers',
      position = 'position',
      aging = 'aging';

  // Sales
  static const dashboard = 'dashboard',
      activity = 'activity',
      products = 'products',
      invoices = 'invoices',
      balances = 'balances',
      rates = 'rates',
      clientDetail = 'client_detail',
      clientSkus = 'client_skus',
      clientLedger = 'client_ledger',
      externalBookers = 'external_bookers',
      internalClients = 'internal_clients',
      salespersons = 'salespersons';

  // Vehicles
  static const trips = 'trips', trip = 'trip';

  static String file(String module, String report) => '$module$report.php';
}
