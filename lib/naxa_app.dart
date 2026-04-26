import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/services/router/app_router.dart';
import 'core/styles/naxa_app_theme.dart';
import 'l10n/app_localizations.dart';
import 'l10n/l10n.dart';

/// Main App Widget
///
class NaxaApp extends ConsumerStatefulWidget {
  /// Creates new instance of [NaxaApp]
  const NaxaApp({super.key});

  @override
  ConsumerState<NaxaApp> createState() => _NaxaAppState();
}

class _NaxaAppState extends ConsumerState<NaxaApp> {
  @override
  void initState() {
    super.initState();

    // Set app orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeStateProvider);

    return MaterialApp.router(
      title: "Starter Template",
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: NaxaAppTheme.light(),
      darkTheme: NaxaAppTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      routerConfig: AppRouter.router,
    );
  }
}
