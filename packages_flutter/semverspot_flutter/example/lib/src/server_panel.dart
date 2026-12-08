import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:semverspot_flutter/semverspot_flutter.dart';

import 'demo_controller.dart';
import 'demo_texts.dart';

/// The color of [status].
Color demoStatusColor(ColorScheme scheme, SemverSpotStatus? status) =>
    switch (status) {
      SemverSpotStatus.required => scheme.error,
      SemverSpotStatus.recommended => Colors.orange.shade700,
      SemverSpotStatus.available => scheme.primary,
      _ => Colors.green.shade700,
    };

/// A small chip of [status].
class DemoStatusChip extends StatelessWidget {
  /// The status.
  final SemverSpotStatus? status;

  /// The labels.
  final DemoTexts texts;

  /// The chip of [status] in [texts].
  const DemoStatusChip({super.key, required this.status, required this.texts});

  @override
  Widget build(BuildContext context) {
    var color = demoStatusColor(Theme.of(context).colorScheme, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        texts.status(status),
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// The column of the server: the scenarios, the rules of each track, the
/// rule errors and the verdict preview.
class DemoServerPanel extends StatelessWidget {
  /// The demo.
  final DemoController demo;

  /// The panel of [demo].
  const DemoServerPanel({super.key, required this.demo});

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var scenario = demo.scenario;
    var tracks = demo.project.tracks.v ?? <SemverSpotTrack>[];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(texts.server, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (demo.liveAllowed) DemoLiveCard(demo: demo),
        // The live mode: the rules are in the console of the project.
        if (!demo.live) ...[
          const SizedBox(height: 12),
          Text(texts.serverHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          Text(texts.scenarios, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var item in semverSpotScenarios)
                ChoiceChip(
                  key: ValueKey('demo_scenario_${item.id}'),
                  label: Text(demo.lang == 'fr' ? item.titleFr : item.titleEn),
                  selected: item.id == demo.scenarioId,
                  onSelected: (_) => unawaited(demo.applyScenario(item.id)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('${texts.expected}: '),
              DemoStatusChip(status: scenario.expectedStatus, texts: texts),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  [
                    texts.prompt(scenario.expectedPrompt),
                    ?scenario.expectedLatest,
                  ].join(' · '),
                ),
              ),
            ],
          ),
          if (demo.customRules) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.edit_note_rounded,
                  color: theme.colorScheme.tertiary,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(texts.customRules)),
                TextButton(
                  onPressed: () => unawaited(demo.resetRules()),
                  child: Text(texts.backToScenario),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          for (var (index, track) in tracks.indexed)
            _TrackCard(
              key: ValueKey('demo_track_${demo.scenarioId}_$index'),
              demo: demo,
              index: index,
              track: track,
            ),
        ],
      ],
    );
  }
}

class _TrackCard extends StatelessWidget {
  final DemoController demo;
  final int index;
  final SemverSpotTrack track;

  const _TrackCard({
    super.key,
    required this.demo,
    required this.index,
    required this.track,
  });

  Future<void> _edit(void Function(SemverSpotTrack track) edit) =>
      demo.editTrack(index, edit);

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var now = semverSpotScenarioNow;
    var errors = semverSpotTrackErrors(track, now: now);
    var preview = semverSpotPreview(track, now: now, lang: demo.lang);
    var releases = track.releases.v ?? <SemverSpotRelease>[];
    var url = track.url.v;
    var urls = track.urls.v;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${texts.track} ${track.id.v}',
                  style: theme.textTheme.titleMedium,
                ),
                if (track.isDefault.v ?? false)
                  Chip(
                    label: Text(texts.defaultTrack),
                    visualDensity: VisualDensity.compact,
                  ),
                Chip(
                  avatar: Icon(
                    track.accessOrDefault == SemverSpotAccess.server
                        ? Icons.lock_rounded
                        : Icons.public_rounded,
                    size: 16,
                  ),
                  label: Text(
                    track.accessOrDefault == SemverSpotAccess.server
                        ? texts.accessServer
                        : texts.accessPublic,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            Text(
              [
                DemoTexts.platformName(track.platform.v),
                if (track.source.v != null) texts.sourceName(track.source.v),
                track.channelOrDefault,
              ].join(' · '),
              style: theme.textTheme.bodySmall,
            ),
            if (url != null)
              Text('${texts.link}: $url', style: theme.textTheme.bodySmall),
            if (urls != null)
              for (var MapEntry(:key, :value) in urls.entries)
                Text(
                  '${texts.link} $key: $value',
                  style: theme.textTheme.bodySmall,
                ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _RuleField(
                  key: ValueKey('demo_minimum_${track.minimum.v}'),
                  label: texts.minimum,
                  value: track.minimum.v,
                  onSubmitted: (value) => _edit((track) {
                    track.minimum.v = value;
                  }),
                ),
                _RuleField(
                  key: ValueKey('demo_recommended_${track.recommendedBelow.v}'),
                  label: texts.recommendedBelow,
                  value: track.recommendedBelow.v,
                  onSubmitted: (value) => _edit((track) {
                    track.recommendedBelow.v = value;
                  }),
                ),
              ],
            ),
            if (track.blocked.v?.isNotEmpty ?? false) ...[
              const SizedBox(height: 12),
              Text(texts.blocked, style: theme.textTheme.titleSmall),
              for (var (blockedIndex, blocked) in track.blocked.v!.indexed)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.block_rounded),
                  title: Text(blocked.range.v ?? ''),
                  subtitle: Text(
                    semverSpotLocalized(blocked.text.v, lang: demo.lang) ?? '',
                  ),
                  trailing: IconButton(
                    tooltip: texts.remove,
                    onPressed: () => unawaited(
                      _edit((track) {
                        track.blocked.v = [...track.blocked.v!]
                          ..removeAt(blockedIndex);
                      }),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            Text(texts.releases, style: theme.textTheme.titleSmall),
            for (var (releaseIndex, release) in releases.indexed)
              _ReleaseRow(
                demo: demo,
                release: release,
                onEdit: (edit) => _edit((track) {
                  edit(track.releases.v![releaseIndex]);
                }),
                onRemove: () => _edit((track) {
                  track.releases.v = [...track.releases.v!]
                    ..removeAt(releaseIndex);
                }),
              ),
            TextButton.icon(
              key: ValueKey('demo_add_release_$index'),
              onPressed: () => unawaited(
                _edit((track) {
                  track.releases.v = [
                    ...?track.releases.v,
                    SemverSpotRelease()
                      ..version.v = _nextVersion(track)
                      ..releasedAt.v = semverSpotScenarioNow
                          .subtract(const Duration(hours: 1))
                          .toIso8601String()
                      ..notes.v = {
                        'en': 'A new release of the demo',
                        'fr': 'Une nouvelle version de la démo',
                      },
                  ];
                }),
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(texts.addRelease),
            ),
            if (errors.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                texts.ruleErrors,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              for (var error in errors)
                Text(
                  '• ${texts.ruleError(error)}',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
            ],
            const SizedBox(height: 12),
            Text(texts.preview, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            for (var row in preview)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(row.version ?? texts.older),
                    ),
                    DemoStatusChip(status: row.verdict.status.v, texts: texts),
                    if (row.verdict.reason.v != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        row.verdict.reason.v!.name,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _nextVersion(SemverSpotTrack track) {
  var newest = semverSpotParseVersion('0.0.0');
  for (var release in track.releases.v ?? <SemverSpotRelease>[]) {
    var version = semverSpotTryParseVersion(release.version.v ?? '');
    if (version != null && semverSpotCompareVersions(version, newest) > 0) {
      newest = version;
    }
  }
  return newest.nextMinor.toString();
}

class _RuleField extends StatefulWidget {
  final String label;
  final String? value;
  final void Function(String? value) onSubmitted;

  const _RuleField({
    super.key,
    required this.label,
    required this.value,
    required this.onSubmitted,
  });

  @override
  State<_RuleField> createState() => _RuleFieldState();
}

class _RuleFieldState extends State<_RuleField> {
  late final _controller = TextEditingController(text: widget.value ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: TextField(
        controller: _controller,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: '—',
          isDense: true,
        ),
        onSubmitted: (value) {
          var text = value.trim();
          widget.onSubmitted(text.isEmpty ? null : text);
        },
      ),
    );
  }
}

class _ReleaseRow extends StatelessWidget {
  final DemoController demo;
  final SemverSpotRelease release;
  final Future<void> Function(void Function(SemverSpotRelease release) edit)
  onEdit;
  final Future<void> Function() onRemove;

  const _ReleaseRow({
    required this.demo,
    required this.release,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    var releasedAt = DateTime.tryParse(release.releasedAt.v ?? '');
    var days = releasedAt == null
        ? null
        : (releasedAt.difference(semverSpotScenarioNow).inHours / 24).round();
    var rollout = release.rollout.v ?? 100;
    var rollouts = {1, 10, 30, 50, 100, rollout}.toList()..sort();
    var paused = release.paused.v ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 76,
            child: Text(
              release.version.v ?? '',
              style: theme.textTheme.titleSmall?.copyWith(
                decoration: paused ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          Expanded(
            child: Text(
              [
                if (days != null) texts.relativeDays(days),
                if (release.minOs.v != null)
                  '${texts.minOs} ${release.minOs.v}',
              ].join(' · '),
              style: theme.textTheme.bodySmall,
            ),
          ),
          Tooltip(
            message: texts.rollout,
            child: DropdownButton<int>(
              value: rollout,
              isDense: true,
              underline: const SizedBox.shrink(),
              items: [
                for (var value in rollouts)
                  DropdownMenuItem(value: value, child: Text('$value %')),
              ],
              onChanged: (value) => unawaited(
                onEdit((release) {
                  release.rollout.v = (value == null || value >= 100)
                      ? null
                      : value;
                }),
              ),
            ),
          ),
          IconButton(
            tooltip: texts.paused,
            isSelected: paused,
            visualDensity: VisualDensity.compact,
            onPressed: () => unawaited(
              onEdit((release) {
                release.paused.v = paused ? null : true;
              }),
            ),
            icon: const Icon(Icons.pause_circle_outline_rounded, size: 20),
            selectedIcon: Icon(
              Icons.pause_circle_filled_rounded,
              size: 20,
              color: theme.colorScheme.error,
            ),
          ),
          IconButton(
            tooltip: texts.remove,
            visualDensity: VisualDensity.compact,
            onPressed: () => unawaited(onRemove()),
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

/// The live mode: the api url and the app key of a real project (and a
/// server key for *Through the backend*), *Ask this api*, back to the
/// simulated server.
class DemoLiveCard extends StatefulWidget {
  /// The demo.
  final DemoController demo;

  /// The live card of [demo].
  const DemoLiveCard({super.key, required this.demo});

  @override
  State<DemoLiveCard> createState() => _DemoLiveCardState();
}

class _DemoLiveCardState extends State<DemoLiveCard> {
  late final _api = TextEditingController(text: widget.demo.liveApiUrl);
  late final _appKey = TextEditingController(text: widget.demo.liveAppKey);
  late final _serverKey = TextEditingController(
    text: widget.demo.liveServerKey,
  );

  @override
  void dispose() {
    _api.dispose();
    _appKey.dispose();
    _serverKey.dispose();
    super.dispose();
  }

  void _goLive() {
    if (_api.text.trim().isEmpty) {
      return;
    }
    unawaited(
      widget.demo.goLive(
        apiUrl: _api.text,
        appKey: _appKey.text,
        serverKey: _serverKey.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var demo = widget.demo;
    var texts = DemoTexts.of(demo.lang);
    var theme = Theme.of(context);
    return Card(
      key: const ValueKey('demo_live'),
      color: demo.live ? theme.colorScheme.secondaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  demo.live ? Icons.cloud_done_rounded : Icons.cloud_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(texts.live, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              demo.live ? texts.liveOnHint : texts.liveHint,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('demo_live_api'),
              controller: _api,
              decoration: InputDecoration(
                labelText: texts.apiUrl,
                hintText: 'https://…',
                isDense: true,
              ),
              keyboardType: TextInputType.url,
              onSubmitted: (_) => _goLive(),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('demo_live_app_key'),
              controller: _appKey,
              decoration: InputDecoration(
                labelText: texts.appKey,
                hintText: '$semverSpotAppKeyPrefix…',
                isDense: true,
              ),
              onSubmitted: (_) => _goLive(),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('demo_live_server_key'),
              controller: _serverKey,
              obscureText: true,
              decoration: InputDecoration(
                labelText: texts.serverKey,
                helperText: texts.serverKeyHint,
                helperMaxLines: 2,
                isDense: true,
              ),
              onSubmitted: (_) => _goLive(),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const ValueKey('demo_live_go'),
                  onPressed: _goLive,
                  icon: const Icon(Icons.send_rounded),
                  label: Text(texts.goLive),
                ),
                if (demo.live)
                  TextButton(
                    key: const ValueKey('demo_live_off'),
                    onPressed: () => unawaited(demo.backToSimulation()),
                    child: Text(texts.backToSimulation),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
