import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'models/models.dart';
import 'screens/admin_item_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/item_screen.dart';
import 'screens/loans_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/shell_screen.dart';
import 'services/api.dart';
import 'state/app_state.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: BColor.surface,
    ),
  );
  final state = AppState(api: Api(), store: SecureTokenStore());
  runApp(PinjamProdiApp(state: state));
  await state.initialize();
}

class PinjamProdiApp extends StatefulWidget {
  const PinjamProdiApp({super.key, required this.state});
  final AppState state;
  @override
  State<PinjamProdiApp> createState() => _PinjamProdiState();
}

class _PinjamProdiState extends State<PinjamProdiApp> {
  final navigator = GlobalKey<NavigatorState>();
  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    state.addListener(_resetRoutes);
  }

  @override
  void didUpdateWidget(PinjamProdiApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != state) {
      oldWidget.state.removeListener(_resetRoutes);
      state.addListener(_resetRoutes);
    }
  }

  void _resetRoutes() {
    if (state.user?.profileComplete != true) {
      navigator.currentState?.popUntil((route) => route.isFirst);
    }
  }

  @override
  void dispose() {
    state.removeListener(_resetRoutes);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: MaterialApp(
      navigatorKey: navigator,
      debugShowCheckedModeBanner: false,
      title: 'PinjamProdi',
      theme: pinjamProdiTheme(),
      builder: (context, child) => FocusTraversalGroup(
        policy: WidgetOrderTraversalPolicy(),
        child: child!,
      ),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Builder(
        builder: (context) {
          final state = AppScope.of(context);
          return !state.ready
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : state.startupError != null
              ? Scaffold(
                  body: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 450),
                      child: EmptyState(
                        title: 'Belum terhubung.',
                        message: state.startupError!,
                        action: FilledButton(
                          onPressed: state.initialize,
                          child: const Text('Coba lagi'),
                        ),
                      ),
                    ),
                  ),
                )
              : state.user == null
              ? const AuthScreen()
              : !state.user!.profileComplete
              ? const EditProfileScreen(firstLogin: true)
              : const ShellScreen();
        },
      ),
      onGenerateRoute: (settings) {
        if (state.user == null) {
          return MaterialPageRoute<void>(builder: (_) => const AuthScreen());
        }
        if (!state.user!.profileComplete) {
          return MaterialPageRoute<void>(
            builder: (_) => const EditProfileScreen(firstLogin: true),
          );
        }
        final Widget page = switch (settings.name) {
          '/item' => ItemScreen(itemId: settings.arguments as int),
          '/loan' => LoanDetailScreen(loanId: settings.arguments as int),
          '/favorites' => Scaffold(
            appBar: AppBar(),
            body: const CatalogScreen(favoritesOnly: true),
          ),
          '/edit-profile' => const EditProfileScreen(),
          '/notifications' => const NotificationsScreen(),
          '/help' => const HelpScreen(),
          '/edit-item' when state.isAdmin => AdminItemScreen(
            item: settings.arguments as Inventory?,
          ),
          _ => const Scaffold(
            body: Center(child: Text('Halaman tidak tersedia.')),
          ),
        };
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ColoredBox(
            color: BColor.bg,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: page,
              ),
            ),
          ),
        );
      },
    ),
  );
}
