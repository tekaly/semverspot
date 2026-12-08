import 'dart:async';
import 'dart:convert';

import 'package:cv/cv_json.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semverspot_flutter/semverspot_flutter.dart';

import 'demo_controller.dart';
import 'demo_texts.dart';
import 'server_panel.dart';

const _monospace = TextStyle(
  fontFamily: 'monospace',
  fontFamilyFallback: ['Courier New', 'Roboto Mono'],
  fontSize: 12,
);

/// [query] on [path] of the service at [apiUrl] (the real api in the live
/// mode).
String demoServiceUrl(
  String path,
  Map<String, String> query, {
  String apiUrl = semverSpotDefaultApiUrl,
}) {
  var base = apiUrl.endsWith('/')
      ? apiUrl.substring(0, apiUrl.length - 1)
      : apiUrl;
  return Uri.parse('$base$path').replace(queryParameters: query).toString();
}

/// The column of the exchange: direct or through a backend, the request,
/// the answer, the evaluation trace, the lookup.
class DemoExchangePanel extends StatelessWidget {
  /// The demo.
  final DemoController demo;

  /// The panel of [demo].
  const DemoExchangePanel({super.key, required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var check = demo.lastCheck;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(texts.exchange, style: theme.textTheme.titleLarge),
        Text(texts.exchangeHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          key: const ValueKey('demo_mode'),
          segments: [
            ButtonSegment(
              value: false,
              label: Text(texts.direct),
              icon: const Icon(Icons.phone_android_rounded),
            ),
            ButtonSegment(
              value: true,
              label: Text(texts.backend),
              icon: const Icon(Icons.dns_rounded),
            ),
          ],
          selected: {demo.throughBackend},
          onSelectionChanged: (value) =>
              unawaited(demo.setThroughBackend(value.first)),
        ),
        const SizedBox(height: 12),
        _Hops(demo: demo),
        const SizedBox(height: 12),
        if (check == null)
          Text(texts.noCheck)
        else ...[
          _RequestCard(demo: demo, exchange: check),
          _AnswerCard(demo: demo, exchange: check),
          _DeviceCard(demo: demo),
          if (check.trace.isNotEmpty) _TraceCard(demo: demo, exchange: check),
        ],
        _LatestCard(demo: demo),
        if (demo.exchanges.length > 1) _HistoryCard(demo: demo),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? keyLabel;

  const _Box({required this.icon, required this.label, this.keyLabel});

  @override
  Widget build(BuildContext context) {
    var theme = Theme.of(context);
    return Container(
      width: 104,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: theme.colorScheme.onSecondaryContainer),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium,
          ),
          if (keyLabel != null)
            Text(
              keyLabel!,
              textAlign: TextAlign.center,
              style: _monospace.copyWith(
                fontSize: 10,
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  final String label;

  const _Arrow(this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: _monospace.copyWith(fontSize: 10),
            ),
          ),
          const Icon(Icons.arrow_forward_rounded),
        ],
      ),
    );
  }
}

/// The hops of the question and where each key lives.
class _Hops extends StatelessWidget {
  final DemoController demo;

  const _Hops({required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var serverTrack =
        demo.project.tracks.v?.any(
          (track) => track.accessOrDefault == SemverSpotAccess.server,
        ) ??
        false;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Box(
                  icon: Icons.phone_android_rounded,
                  label: 'Demo app',
                  keyLabel: demo.throughBackend
                      ? null
                      : (demo.live ? demo.liveAppKey : demoAppKey),
                ),
                if (demo.throughBackend) ...[
                  const _Arrow('GET'),
                  const _Box(
                    icon: Icons.dns_rounded,
                    label: 'Your backend',
                    keyLabel: '$semverSpotServerKeyPrefix…',
                  ),
                  const _Arrow('GET + Bearer'),
                ] else
                  const _Arrow('GET ?key='),
                const _Box(icon: Icons.verified_rounded, label: 'SemverSpot'),
              ],
            ),
            const SizedBox(height: 8),
            if (demo.throughBackend) ...[
              Text(texts.appToBackend, style: theme.textTheme.bodySmall),
              Text(texts.backendToService, style: theme.textTheme.bodySmall),
            ] else
              Text(texts.directHop, style: theme.textTheme.bodySmall),
            if (serverTrack) ...[
              const SizedBox(height: 4),
              Text(
                texts.serverTrackNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CopyableText extends StatelessWidget {
  final String text;
  final DemoTexts texts;

  const _CopyableText(this.text, {required this.texts});

  @override
  Widget build(BuildContext context) {
    var theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: SelectableText(text, style: _monospace),
            ),
          ),
          IconButton(
            tooltip: texts.copy,
            visualDensity: VisualDensity.compact,
            onPressed: () =>
                unawaited(Clipboard.setData(ClipboardData(text: text))),
            icon: const Icon(Icons.copy_rounded, size: 16),
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final DemoController demo;
  final DemoExchange exchange;

  const _RequestCard({required this.demo, required this.exchange});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var serviceUrl = demoServiceUrl(
      semverSpotCheckPath,
      exchange.query,
      apiUrl: demo.serviceUrl,
    );
    var curl = demo.throughBackend
        ? 'curl -H "Authorization: Bearer \$SEMVERSPOT_SERVER_KEY" '
              '"$serviceUrl"'
        : 'curl "$serviceUrl"';
    var backendQuery = Map.of(exchange.query)..remove(semverSpotKeyParam);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${texts.request} #${exchange.number}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (demo.throughBackend) ...[
              _CopyableText(
                'GET ${Uri.parse('$demoBackendUrl/app/version').replace(queryParameters: backendQuery)}',
                texts: texts,
              ),
              const SizedBox(height: 6),
              _CopyableText(
                'GET $serviceUrl\n'
                'Authorization: Bearer $semverSpotServerKeyPrefix…',
                texts: texts,
              ),
            ] else
              _CopyableText('GET $serviceUrl', texts: texts),
            const SizedBox(height: 8),
            Text(
              demo.live ? texts.curlNoteLive : texts.curlNote,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            _CopyableText(curl, texts: texts),
          ],
        ),
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  final DemoController demo;
  final DemoExchange exchange;

  const _AnswerCard({required this.demo, required this.exchange});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var answer = exchange.answer;
    Widget body;
    if (exchange.pending) {
      body = Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Text(texts.waiting),
        ],
      );
    } else if (answer == null) {
      body = Text(
        texts.noAnswer,
        key: const ValueKey('demo_no_answer'),
        style: TextStyle(color: theme.colorScheme.error),
      );
    } else {
      body = _CopyableText(
        const JsonEncoder.withIndent('  ').convert(answer),
        texts: texts,
      );
    }
    var status = answer == null
        ? null
        : SemverSpotStatus.values
              .where((status) => status.name == answer['status'])
              .firstOrNull;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${texts.answer}${answer == null ? '' : ' 200'}',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(width: 8),
                if (answer != null)
                  DemoStatusChip(status: status, texts: texts),
              ],
            ),
            const SizedBox(height: 8),
            body,
          ],
        ),
      ),
    );
  }
}

/// What the device makes of the answer: the rollout, the cache, what the
/// gate shows.
class _DeviceCard extends StatelessWidget {
  final DemoController demo;

  const _DeviceCard({required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var gate = demo.gate;
    var check = gate?.lastCheck;
    if (check == null) {
      return const SizedBox.shrink();
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(texts.onDevice, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DemoStatusChip(status: check.status, texts: texts),
                if (check.fromCache) Chip(label: Text(texts.fromCache)),
                Text('${texts.bucket} ${demo.bucket ?? '-'}'),
                Text(
                  '${texts.shown}: ${texts.prompt(gate!.prompt)}',
                  key: const ValueKey('demo_shown'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TraceCard extends StatelessWidget {
  final DemoController demo;
  final DemoExchange exchange;

  const _TraceCard({required this.demo, required this.exchange});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(texts.trace, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (var (index, line) in exchange.trace.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 1),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text('${index + 1}.', style: _monospace),
                    ),
                    Expanded(child: Text(line, style: _monospace)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The lookup drawn as a download list.
class _LatestCard extends StatelessWidget {
  final DemoController demo;

  const _LatestCard({required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var exchange = demo.lookup;
    var answer = exchange?.answer;
    var lookup = answer?.cv<SemverSpotLookup>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    texts.latestVersions,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('demo_refresh_latest'),
                  onPressed: () => unawaited(demo.refreshLatest()),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(texts.refresh),
                ),
              ],
            ),
            if (exchange != null)
              Text(
                'GET ${demoServiceUrl(semverSpotLatestPath, exchange.query, apiUrl: demo.serviceUrl)}',
                style: _monospace.copyWith(fontSize: 10),
              ),
            if (exchange != null && !exchange.pending && answer == null)
              Text(
                texts.noAnswer,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            if (lookup != null)
              for (var track in lookup.tracks.v ?? <SemverSpotLookupTrack>[])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_platformIcon(track.platform.v)),
                  title: Text(
                    [
                      DemoTexts.platformName(track.platform.v),
                      if (track.source.v != null)
                        texts.sourceName(track.source.v),
                      if (track.channel.v != null &&
                          track.channel.v != semverSpotDefaultChannel)
                        track.channel.v!,
                    ].join(' · '),
                  ),
                  subtitle: Text(
                    [
                      track.latest.v?.version.v ?? '-',
                      if (track.minimum.v != null)
                        '${texts.minimum} ${track.minimum.v}',
                    ].join(' · '),
                  ),
                  trailing: track.latest.v?.url.v == null
                      ? null
                      : Tooltip(
                          message: track.latest.v!.url.v,
                          child: const Icon(Icons.open_in_new_rounded),
                        ),
                ),
          ],
        ),
      ),
    );
  }
}

IconData _platformIcon(String? platform) => switch (platform) {
  'android' => Icons.android_rounded,
  'ios' || 'macos' => Icons.apple_rounded,
  'web' => Icons.language_rounded,
  'windows' || 'linux' => Icons.desktop_windows_rounded,
  _ => Icons.devices_rounded,
};

class _HistoryCard extends StatelessWidget {
  final DemoController demo;

  const _HistoryCard({required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(texts.history, style: theme.textTheme.titleMedium),
            for (var exchange in demo.exchanges.reversed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    SizedBox(width: 36, child: Text('#${exchange.number}')),
                    SizedBox(
                      width: 80,
                      child: Text(exchange.query['version'] ?? ''),
                    ),
                    if (exchange.pending)
                      Text(texts.waiting)
                    else if (exchange.answer == null)
                      Text(
                        texts.networkDown,
                        style: TextStyle(color: theme.colorScheme.error),
                      )
                    else
                      DemoStatusChip(
                        status: SemverSpotStatus.values
                            .where((s) => s.name == exchange.answer!['status'])
                            .firstOrNull,
                        texts: texts,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
