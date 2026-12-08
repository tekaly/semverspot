import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_panel.dart';
import 'demo_controller.dart';
import 'demo_texts.dart';
import 'exchange_panel.dart';
import 'server_panel.dart';

/// The demo app: the page in the demo's language and theme.
class DemoApp extends StatelessWidget {
  /// The demo.
  final DemoController demo;

  /// The page of [demo].
  const DemoApp({super.key, required this.demo});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: demo,
      builder: (context, _) {
        // Nameless routes: the page's location is the demo's state, set by
        // the controller, not the route.
        Route<void> route(RouteSettings settings) =>
            MaterialPageRoute<void>(builder: (_) => DemoPage(demo: demo));
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: DemoTexts.of(demo.lang).title,
          theme: demoTheme(Brightness.light),
          darkTheme: demoTheme(Brightness.dark),
          themeMode: demo.themeMode,
          locale: Locale(demo.lang),
          supportedLocales: const [Locale('en'), Locale('fr')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          onGenerateInitialRoutes: (_) => [route(const RouteSettings())],
          onGenerateRoute: route,
        );
      },
    );
  }
}

/// The page: three columns when wide, three tabs (the app first) when
/// narrow.
class DemoPage extends StatelessWidget {
  /// The demo.
  final DemoController demo;

  /// The page of [demo].
  const DemoPage({super.key, required this.demo});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: demo,
      builder: (context, _) {
        var texts = DemoTexts.of(demo.lang);
        return LayoutBuilder(
          builder: (context, constraints) {
            var wide = constraints.maxWidth >= 1200;
            var appBar = AppBar(
              title: Text(texts.title),
              actions: [
                SegmentedButton<String>(
                  key: const ValueKey('demo_lang'),
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'en', label: Text('EN')),
                    ButtonSegment(value: 'fr', label: Text('FR')),
                  ],
                  selected: {demo.lang},
                  onSelectionChanged: (value) =>
                      unawaited(demo.setLang(value.first)),
                ),
                IconButton(
                  key: const ValueKey('demo_theme'),
                  tooltip: texts.darkMode,
                  onPressed: () => demo.setThemeMode(
                    demo.themeMode == ThemeMode.dark
                        ? ThemeMode.light
                        : ThemeMode.dark,
                  ),
                  icon: Icon(
                    demo.themeMode == ThemeMode.dark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                  ),
                ),
                IconButton(
                  key: const ValueKey('demo_copy_link'),
                  tooltip: texts.copyLink,
                  onPressed: () {
                    var link = Uri.base.resolveUri(demo.toUri()).toString();
                    unawaited(Clipboard.setData(ClipboardData(text: link)));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${texts.copied}: $link')),
                    );
                  },
                  icon: const Icon(Icons.link_rounded),
                ),
                const SizedBox(width: 8),
              ],
            );
            var server = DemoServerPanel(demo: demo);
            var app = DemoAppPanel(demo: demo);
            var exchange = DemoExchangePanel(demo: demo);
            if (wide) {
              return Scaffold(
                appBar: appBar,
                body: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 4, child: server),
                    const VerticalDivider(width: 1),
                    Expanded(flex: 5, child: app),
                    const VerticalDivider(width: 1),
                    Expanded(flex: 4, child: exchange),
                  ],
                ),
              );
            }
            return DefaultTabController(
              length: 3,
              child: Scaffold(
                appBar: AppBar(
                  title: appBar.title,
                  actions: appBar.actions,
                  bottom: TabBar(
                    tabs: [
                      Tab(text: texts.app),
                      Tab(text: texts.server),
                      Tab(text: texts.exchange),
                    ],
                  ),
                ),
                body: TabBarView(children: [app, server, exchange]),
              ),
            );
          },
        );
      },
    );
  }
}
