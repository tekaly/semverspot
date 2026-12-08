import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:semverspot_flutter/semverspot_flutter.dart';

import 'demo_controller.dart';
import 'demo_texts.dart';

/// The theme of the demo app and the page.
ThemeData demoTheme(Brightness brightness, {Color seed = Colors.indigo}) =>
    ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: brightness,
      ),
    );

/// The column of the app: the device frame with the demo app in it, the
/// device and its controls.
class DemoAppPanel extends StatelessWidget {
  /// The demo.
  final DemoController demo;

  /// The panel of [demo].
  const DemoAppPanel({super.key, required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(texts.app, style: theme.textTheme.titleLarge),
        Text(texts.appHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        Center(child: DemoFrame(demo: demo)),
        const SizedBox(height: 16),
        DemoControls(demo: demo),
        const SizedBox(height: 12),
        DemoDeviceCard(demo: demo),
      ],
    );
  }
}

/// The frame of the device (a phone, a desktop window, a browser) with the
/// demo app in it, scaled down to the width available.
class DemoFrame extends StatelessWidget {
  /// The demo.
  final DemoController demo;

  /// The frame of [demo].
  const DemoFrame({super.key, required this.demo});

  @override
  Widget build(BuildContext context) {
    var Size(:width, :height) = switch (demo.platform) {
      'android' || 'ios' => const Size(360, 740),
      _ => const Size(640, 480),
    };
    var screen = SizedBox(
      width: width,
      height: height,
      child: _DemoScreen(demo: demo),
    );
    Widget frame;
    if (demo.platform == 'android' || demo.platform == 'ios') {
      frame = _PhoneFrame(child: screen);
    } else if (demo.isWeb) {
      frame = _BrowserFrame(child: screen);
    } else {
      frame = _WindowFrame(platform: demo.platform, child: screen);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        var maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : width + 40;
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: FittedBox(fit: BoxFit.scaleDown, child: frame),
        );
      },
    );
  }
}

class _PhoneFrame extends StatelessWidget {
  final Widget child;

  const _PhoneFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1B1F),
        borderRadius: BorderRadius.circular(44),
        boxShadow: const [
          BoxShadow(
            blurRadius: 24,
            color: Colors.black26,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 360,
              height: 28,
              color: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: const DefaultTextStyle(
                style: TextStyle(color: Colors.white, fontSize: 12),
                child: Row(
                  children: [
                    Text('12:00'),
                    Spacer(),
                    Icon(
                      Icons.signal_cellular_alt,
                      size: 14,
                      color: Colors.white,
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.wifi, size: 14, color: Colors.white),
                    SizedBox(width: 4),
                    Icon(Icons.battery_full, size: 14, color: Colors.white),
                  ],
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _WindowFrame extends StatelessWidget {
  final String platform;
  final Widget child;

  const _WindowFrame({required this.platform, required this.child});

  @override
  Widget build(BuildContext context) {
    var theme = Theme.of(context);
    var mac = platform == 'macos';
    Widget dot(Color color) => Container(
      width: 12,
      height: 12,
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: const [
          BoxShadow(
            blurRadius: 24,
            color: Colors.black26,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 640,
              height: 34,
              color: theme.colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  if (mac) ...[
                    dot(const Color(0xFFFF5F57)),
                    dot(const Color(0xFFFEBC2E)),
                    dot(const Color(0xFF28C840)),
                  ] else
                    const Icon(Icons.apps_rounded, size: 16),
                  const SizedBox(width: 8),
                  Text('Demo app', style: theme.textTheme.labelLarge),
                  const Spacer(),
                  if (!mac) ...[
                    const Icon(Icons.minimize_rounded, size: 16),
                    const SizedBox(width: 16),
                    const Icon(Icons.crop_square_rounded, size: 14),
                    const SizedBox(width: 16),
                    const Icon(Icons.close_rounded, size: 16),
                  ],
                ],
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _BrowserFrame extends StatelessWidget {
  final Widget child;

  const _BrowserFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    var theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: const [
          BoxShadow(
            blurRadius: 24,
            color: Colors.black26,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 640,
              height: 40,
              color: theme.colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.arrow_back_rounded, size: 16),
                  const SizedBox(width: 12),
                  const Icon(Icons.refresh_rounded, size: 16),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'https://demo-app.example/',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// What the device shows: the demo app, the store above it, or nothing.
class _DemoScreen extends StatelessWidget {
  final DemoController demo;

  const _DemoScreen({required this.demo});

  @override
  Widget build(BuildContext context) {
    var dark = demo.themeMode == ThemeMode.dark;
    var theme = demoTheme(
      dark ? Brightness.dark : Brightness.light,
      seed: Colors.teal,
    );
    return Theme(
      data: theme,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (demo.ready && demo.screen != DemoScreen.closed)
            _DemoAppHost(demo: demo, theme: theme),
          if (demo.screen == DemoScreen.store ||
              demo.screen == DemoScreen.download)
            _StorePage(demo: demo),
          if (demo.screen == DemoScreen.closed) _ClosedPage(demo: demo),
          if (!demo.ready) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}

/// The demo app: its own MaterialApp (its Navigator and Overlay), the gate
/// in its builder as an app would put it.
class _DemoAppHost extends StatelessWidget {
  final DemoController demo;
  final ThemeData theme;

  const _DemoAppHost({required this.demo, required this.theme});

  @override
  Widget build(BuildContext context) {
    // Nameless routes: the app does not report its routes to the page's
    // location (the url is the demo's state).
    Route<void> route(RouteSettings settings) =>
        MaterialPageRoute<void>(builder: (_) => _DemoHome(demo: demo));
    return MaterialApp(
      key: ValueKey('demo_app_${demo.starts}'),
      debugShowCheckedModeBanner: false,
      title: 'Demo app',
      theme: theme,
      locale: Locale(demo.lang),
      supportedLocales: const [Locale('en'), Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      onGenerateInitialRoutes: (_) => [route(const RouteSettings())],
      onGenerateRoute: route,
      builder: (context, child) => SemverSpotGate(
        client: demo.client,
        isWeb: demo.isWeb,
        onAction: demo.onAction,
        onQuit: demo.isDesktop ? demo.quit : null,
        child: _GateBridge(demo: demo, child: child!),
      ),
    );
  }
}

/// Gives the gate's controller to the demo (the exchange column shows what
/// it shows).
class _GateBridge extends StatefulWidget {
  final DemoController demo;
  final Widget child;

  const _GateBridge({required this.demo, required this.child});

  @override
  State<_GateBridge> createState() => _GateBridgeState();
}

class _GateBridgeState extends State<_GateBridge> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    var gate = SemverSpotGate.maybeOf(context);
    if (gate != null) {
      widget.demo.attachGate(gate);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _DemoLogo extends StatelessWidget {
  final double size;

  const _DemoLogo({this.size = 72});

  @override
  Widget build(BuildContext context) {
    var scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.tertiary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size / 4),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.sticky_note_2_rounded,
        color: scheme.onPrimary,
        size: size / 2,
      ),
    );
  }
}

/// The home screen of the demo app.
class _DemoHome extends StatelessWidget {
  final DemoController demo;

  const _DemoHome({required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var line = [
      demo.version,
      DemoTexts.platformName(demo.platform),
      if (demo.source != null) texts.sourceName(demo.source),
      ?demo.channel,
    ].join(' · ');
    return Scaffold(
      appBar: AppBar(title: const Text('Demo app')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(child: _DemoLogo()),
          const SizedBox(height: 12),
          Text(
            'Demo app',
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          Text(line, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                const SemverSpotAboutTile(),
                if (demo.optIn) const SemverSpotSettingsTile(),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(texts.yourNotes, style: theme.textTheme.titleSmall),
          for (var note in texts.notes)
            Card(
              child: ListTile(
                leading: const Icon(Icons.notes_rounded),
                title: Text(note),
              ),
            ),
        ],
      ),
    );
  }
}

/// The fake store page (mobile) or download page (desktop) of the update.
class _StorePage extends StatelessWidget {
  final DemoController demo;

  const _StorePage({required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var appTexts = SemverSpotFlutterTexts.forLang(demo.lang);
    var theme = Theme.of(context);
    var latest = demo.update?.latest.v;
    var version = latest?.version.v;
    var download = demo.screen == DemoScreen.download;
    var url = latest?.url.v;
    var file = url == null ? null : Uri.tryParse(url)?.pathSegments.lastOrNull;
    return Material(
      key: const ValueKey('demo_store'),
      color: theme.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: download
                ? theme.colorScheme.surfaceContainerHigh
                : theme.colorScheme.primaryContainer,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('demo_store_back'),
                  onPressed: demo.backToApp,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                Icon(
                  download ? Icons.download_rounded : Icons.storefront_rounded,
                ),
                const SizedBox(width: 8),
                Text(
                  download ? texts.downloadPage : texts.store,
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Row(
                  children: [
                    const _DemoLogo(size: 64),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Demo app',
                            style: theme.textTheme.headlineSmall,
                          ),
                          Text(texts.demoCompany),
                          if (version != null)
                            Text(
                              '${appTexts.newVersion} $version',
                              style: theme.textTheme.titleSmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (latest?.notes.v != null) Text(latest!.notes.v!),
                if (download && file != null) ...[
                  const SizedBox(height: 12),
                  ListTile(
                    leading: const Icon(Icons.insert_drive_file_outlined),
                    title: Text(file),
                    subtitle: Text(
                      appTexts.downloadFor(demo.platform, demo.arch),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const ValueKey('demo_store_install'),
                  onPressed: () => unawaited(demo.install(version)),
                  icon: Icon(
                    download
                        ? Icons.download_rounded
                        : Icons.system_update_rounded,
                  ),
                  label: Text(download ? texts.install : texts.storeUpdate),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClosedPage extends StatelessWidget {
  final DemoController demo;

  const _ClosedPage({required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    return Material(
      color: const Color(0xFF202124),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _DemoLogo(size: 56),
            const SizedBox(height: 12),
            Text(texts.closed, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            FilledButton(
              key: const ValueKey('demo_open'),
              onPressed: () => unawaited(demo.restart()),
              child: Text(texts.open),
            ),
          ],
        ),
      ),
    );
  }
}

/// *Restart app*, *Reset device*, the bucket, the network, opt in.
class DemoControls extends StatelessWidget {
  /// The demo.
  final DemoController demo;

  /// The controls of [demo].
  const DemoControls({super.key, required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var bucket = demo.bucket ?? 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  key: const ValueKey('demo_restart'),
                  onPressed: () => unawaited(demo.restart()),
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: Text(texts.restart),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('demo_reset'),
                  onPressed: () => unawaited(demo.resetDevice()),
                  icon: const Icon(Icons.phonelink_erase_rounded),
                  label: Text(texts.reset),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(texts.network, style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            SegmentedButton<DemoNetwork>(
              key: const ValueKey('demo_network'),
              segments: [
                ButtonSegment(
                  value: DemoNetwork.normal,
                  label: Text(texts.networkNormal),
                  icon: const Icon(Icons.wifi_rounded),
                ),
                ButtonSegment(
                  value: DemoNetwork.slow,
                  label: Text(texts.networkSlow),
                  icon: const Icon(Icons.network_check_rounded),
                ),
                ButtonSegment(
                  value: DemoNetwork.down,
                  label: Text(texts.networkDown),
                  icon: const Icon(Icons.wifi_off_rounded),
                ),
              ],
              selected: {demo.network},
              onSelectionChanged: (value) => demo.setNetwork(value.first),
            ),
            const SizedBox(height: 12),
            Text(
              '${texts.bucket} $bucket: ${texts.bucketHint}',
              style: theme.textTheme.labelLarge,
            ),
            Slider(
              key: const ValueKey('demo_bucket'),
              value: bucket.toDouble(),
              max: 99,
              divisions: 99,
              label: '$bucket',
              onChanged: (value) {},
              onChangeEnd: (value) => unawaited(demo.setBucket(value.round())),
            ),
            SwitchListTile(
              key: const ValueKey('demo_opt_in'),
              contentPadding: EdgeInsets.zero,
              title: Text(texts.optIn),
              value: demo.optIn,
              onChanged: (value) => unawaited(demo.setOptIn(value)),
            ),
          ],
        ),
      ),
    );
  }
}

/// The device: version, platform, OS, CPU.
class DemoDeviceCard extends StatefulWidget {
  /// The demo.
  final DemoController demo;

  /// The device of [demo].
  const DemoDeviceCard({super.key, required this.demo});

  @override
  State<DemoDeviceCard> createState() => _DemoDeviceCardState();
}

class _DemoDeviceCardState extends State<DemoDeviceCard> {
  late final _version = TextEditingController(text: widget.demo.version);
  late final _os = TextEditingController(text: widget.demo.os ?? '');
  late final _source = TextEditingController(text: widget.demo.source ?? '');

  @override
  void didUpdateWidget(covariant DemoDeviceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    var demo = widget.demo;
    if (_version.text != demo.version) {
      _version.text = demo.version;
    }
    if (_os.text != (demo.os ?? '')) {
      _os.text = demo.os ?? '';
    }
    if (_source.text != (demo.source ?? '')) {
      _source.text = demo.source ?? '';
    }
  }

  @override
  void dispose() {
    _version.dispose();
    _os.dispose();
    _source.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var demo = widget.demo;
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    // Live: any platform (the rules of the real project are not in the
    // page).
    var platforms = demo.live
        ? semverSpotPlatforms
        : <String>{
            for (var track in demo.project.tracks.v ?? <SemverSpotTrack>[])
              ?track.platform.v,
            demo.platform,
          }.toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(texts.device, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 130,
                  child: TextField(
                    key: const ValueKey('demo_version'),
                    controller: _version,
                    decoration: InputDecoration(
                      labelText: texts.version,
                      isDense: true,
                    ),
                    onSubmitted: (value) =>
                        unawaited(demo.editDevice(version: value.trim())),
                  ),
                ),
                DropdownMenu<String>(
                  key: ValueKey('demo_platform:${demo.platform}'),
                  label: Text(texts.platform),
                  initialSelection: demo.platform,
                  width: 160,
                  dropdownMenuEntries: [
                    for (var platform in platforms)
                      DropdownMenuEntry(
                        value: platform,
                        label: DemoTexts.platformName(platform),
                      ),
                  ],
                  onSelected: (value) {
                    if (value != null) {
                      unawaited(demo.editDevice(platform: value));
                    }
                  },
                ),
                SizedBox(
                  width: 110,
                  child: TextField(
                    key: const ValueKey('demo_source'),
                    controller: _source,
                    decoration: InputDecoration(
                      labelText: texts.source,
                      isDense: true,
                    ),
                    onSubmitted: (value) =>
                        unawaited(demo.editDevice(source: value)),
                  ),
                ),
                SizedBox(
                  width: 90,
                  child: TextField(
                    key: const ValueKey('demo_os'),
                    controller: _os,
                    decoration: InputDecoration(
                      labelText: texts.os,
                      isDense: true,
                    ),
                    onSubmitted: (value) => unawaited(
                      demo.editDevice(os: value.trim(), clearOs: value.isEmpty),
                    ),
                  ),
                ),
                DropdownMenu<String>(
                  key: ValueKey('demo_arch:${demo.arch}'),
                  label: Text(texts.arch),
                  initialSelection: demo.arch ?? '',
                  width: 130,
                  dropdownMenuEntries: [
                    DropdownMenuEntry(value: '', label: texts.none),
                    const DropdownMenuEntry(value: 'x64', label: 'x64'),
                    const DropdownMenuEntry(value: 'arm64', label: 'arm64'),
                  ],
                  onSelected: (value) => unawaited(
                    demo.editDevice(
                      arch: (value?.isEmpty ?? true) ? null : value,
                      clearArch: value?.isEmpty ?? true,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
