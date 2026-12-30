import 'core/extensions/sizer.dart';
import 'ui/view/splash_view.dart';
import 'core/extensions/routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:beacon/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'core/services/push_service.dart';
import 'core/network/internet_connectivity.dart';
import 'package:beacon/core/resources/app_colors.dart';
import 'package:beacon/core/controllers/hr_controller.dart';
import 'package:beacon/core/controllers/wms_controller.dart';
import 'package:beacon/core/controllers/auth_controller.dart';
import 'package:beacon/core/controllers/employes_controller.dart';
import 'package:beacon/core/controllers/notices_controller.dart';
import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/ui/components/responsive_web_shell.dart';
import 'package:beacon/core/controllers/connectivity_controller.dart';
import 'package:beacon/core/controllers/sales_period_controller.dart';
import 'package:beacon/core/controllers/ui_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    usePathUrlStrategy();
  } else {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  PushService.prepare();

  runApp(Phoenix(child: const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    SizeConfig.init(context);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeManager()),
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => ParcSession()),
        ChangeNotifierProvider(create: (_) => NoticesController()),
        ChangeNotifierProvider(create: (_) => EmployesController()),
        ChangeNotifierProvider(create: (_) => HRController()),
        ChangeNotifierProvider(create: (_) => WMSController()),
        ChangeNotifierProvider(create: (_) => ConnectivityController()),
        ChangeNotifierProvider(create: (_) => SalesPeriodController()),
        ChangeNotifierProvider(create: (_) => UiController()),
      ],
      child: Consumer<ThemeManager>(
        builder: (context, themeManager, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            navigatorKey: AppRoutes.navigatorKey,
            title: 'PARC',
            theme: AppTheme.lightTheme,
            home: const SplashView(),
            builder: (context, child) {
              return Material(
                type: MaterialType.transparency,
                child: ResponsiveWebShell(
                  child: Builder(
                    builder: (context) {
                      SizeConfig.init(context);
                      return GestureDetector(
                        onTap: () =>
                            FocusManager.instance.primaryFocus?.unfocus(),
                        behavior: HitTestBehavior.translucent,
                        child: Consumer<ConnectivityController>(
                          builder: (context, connectivity, _) {
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                child ?? const SizedBox.shrink(),
                                if (!connectivity.isOnline)
                                  const Positioned.fill(
                                    child: NoInternetView(),
                                  ),
                              ],
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
