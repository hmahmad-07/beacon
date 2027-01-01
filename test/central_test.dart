import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nothing is written into a screen that belongs to one place of the app:
/// colours, sizes, pictures, addresses of the API and the way to another page.
/// This test reads the code and names the line that breaks the rule.
void main() {
  List<(String, int, String)> lines(String folder, {List<String> except = const []}) => [
    for (final f in Directory(folder).listSync(recursive: true).whereType<File>())
      if (f.path.endsWith('.dart') && !except.any(f.path.replaceAll(r'\', '/').contains))
        for (final (i, line) in f.readAsLinesSync().indexed)
          if (!line.trimLeft().startsWith('//')) (f.path.replaceAll(r'\', '/'), i + 1, line.trim()),
  ];

  void none(String why, RegExp wrong, Iterable<(String, int, String)> code) {
    final found = [
      for (final (file, line, text) in code)
        if (wrong.hasMatch(text)) '$file:$line  $text',
    ];
    expect(found, isEmpty, reason: '$why\n${found.join('\n')}');
  }

  const own = ['core/resources/', 'firebase_options.dart'];

  test('colours come from AppColor', () {
    none(
      'Add it to core/resources/app_colors.dart and use AppColor.',
      RegExp(
        r'(?<![A-Za-z.])Color\(0x|(?<![A-Za-z.])Color\.from|PdfColor\.fromInt\(0x|(?<![A-Za-z.])Colors\.|CupertinoColors\.(?!systemRed)',
      ),
      lines('lib', except: own),
    );
  });

  test('pictures come from AppImage, the font from AppText', () {
    none(
      'Use core/resources/app_images.dart or AppText.font.',
      RegExp('''['"]assets/|'PlusJakartaSans'|boxShadow: (const )?\\[BoxShadow'''),
      lines('lib', except: own),
    );
  });

  test('sizes follow the phone (sizer.dart) or come from AppSize', () {
    none(
      'Use .w .h .r .sp, or a measure of core/resources/app_sizes.dart.',
      RegExp(
        r'\b(fontSize|size|radius|strokeWidth|blurRadius): (?!0|\.|1\b|1\.[0-9]+[,)])[0-9.]+ *[,)]'
        r'|\b(width|height): ([2-9]|[1-9][0-9]+)(\.[0-9]+)?[,)]'
        r'|(?<!pw\.)(EdgeInsets\.all|BorderRadius\.circular|Radius\.circular)\([0-9.]+\)'
        r'|(?<!pw\.)EdgeInsets\.(only|symmetric)\([^)]*: ([2-9]|[1-9][0-9]+)[,)]',
      ),
      lines('lib/ui', except: const []).followedBy(lines('lib/core/utils', except: const ['sales_pdf.dart'])),
    );
  });

  test('pages open and close through AppRoutes', () {
    none(
      'Use AppRoutes of core/extensions/routes.dart.',
      RegExp(r'(?<![A-Za-z])Navigator\.|MaterialPageRoute|CupertinoPageRoute'),
      lines('lib', except: const ['extensions/routes.dart']),
    );
  });

  test('addresses of the API are in api_paths.dart', () {
    none(
      'Add it to core/network/api_paths.dart.',
      RegExp(r"""'/[a-z]+(/|')|\.php['"]|report: '"""),
      lines('lib', except: const ['network/api_paths.dart']).where((l) => !l.$3.startsWith('import')),
    );
  });

  test('screens do not talk to the server: a controller or a service does', () {
    none(
      'Move it to core/controllers (view model) or core/services.',
      RegExp(r'ParcApi|ApiClient|officeGet|package:dio|network/(parc_api|office_api|api_client)|SharedPreferences'),
      lines('lib/ui'),
    );
  });

  test('controllers, models and services know no screen', () {
    for (final part in ['controllers', 'models', 'services', 'network', 'utils', 'resources']) {
      none(
        'The screen uses the controller, never the other way round.',
        RegExp(r"import '[^']*ui/"),
        lines('lib/core/$part'),
      );
    }
  });
}
