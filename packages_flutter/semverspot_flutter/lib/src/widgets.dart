/// The dialog, the required page and the banner the gate shows; usable on
/// their own.
library;

import 'package:material_ui/material_ui.dart';
import 'package:semverspot/semverspot.dart';

import 'texts.dart';

/// The label of the update button of [verdict] (`Open Google Play`,
/// `Download for Windows (ARM64)`, `Reload`), or null when there is nothing
/// to do (action `none`).
String? semverSpotActionLabel(
  SemverSpotFlutterTexts texts,
  SemverSpotVerdict verdict, {
  String? platform,
  String? arch,
}) {
  var latest = verdict.latest.v;
  var action = latest?.action.v;
  switch (action) {
    case SemverSpotAction.none:
      return null;
    case SemverSpotAction.reload:
      return texts.reload;
    case SemverSpotAction.download:
      return texts.downloadFor(platform, arch);
    case SemverSpotAction.store:
      var uri = Uri.tryParse(latest?.url.v ?? '');
      var host = uri?.host ?? '';
      if (uri?.scheme == 'market' || host.endsWith('play.google.com')) {
        return texts.openPlay;
      }
      if (uri?.scheme == 'itms-apps' || host.endsWith('apps.apple.com')) {
        return texts.openAppStore;
      }
      if (uri?.scheme == 'ms-windows-store' || host.endsWith('microsoft.com')) {
        return texts.openMsStore;
      }
      return texts.update;
    case null:
      return latest == null ? null : texts.update;
  }
}

/// The dialog of an `available` or `recommended` update: title, new
/// version and its notes, *Update*, *Later* and (available only) *Skip this
/// version*. A card: the gate shows it over a barrier, without a Navigator.
class SemverSpotDialog extends StatelessWidget {
  /// The verdict shown.
  final SemverSpotVerdict verdict;

  /// The labels.
  final SemverSpotFlutterTexts texts;

  /// Called by *Update*.
  final VoidCallback onUpdate;

  /// Called by *Later*.
  final VoidCallback onLater;

  /// Called by *Skip this version* (available only); no button when null.
  final VoidCallback? onSkip;

  /// The platform of the app (the download label).
  final String? platform;

  /// The CPU of the device (the download label).
  final String? arch;

  /// The dialog of [verdict] in [texts], calling [onUpdate], [onLater] and
  /// [onSkip], its download label for [platform] and [arch].
  const SemverSpotDialog({
    super.key,
    required this.verdict,
    required this.texts,
    required this.onUpdate,
    required this.onLater,
    this.onSkip,
    this.platform,
    this.arch,
  });

  @override
  Widget build(BuildContext context) {
    var theme = Theme.of(context);
    var recommended = verdict.status.v == SemverSpotStatus.recommended;
    var latest = verdict.latest.v;
    var notes = latest?.notes.v;
    var actionLabel =
        semverSpotActionLabel(texts, verdict, platform: platform, arch: arch) ??
        texts.update;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Card(
        key: const ValueKey('semverspot_dialog'),
        elevation: 8,
        margin: const EdgeInsets.all(24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    recommended
                        ? Icons.update_rounded
                        : Icons.system_update_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      recommended
                          ? texts.recommendedTitle
                          : texts.availableTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(recommended ? texts.recommendedBody : texts.availableBody),
              if (latest?.version.v != null) ...[
                const SizedBox(height: 12),
                Text(
                  '${texts.newVersion} ${latest!.version.v}',
                  style: theme.textTheme.titleSmall,
                ),
              ],
              if (notes != null) ...[
                const SizedBox(height: 4),
                Text(notes, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (onSkip != null && !recommended)
                    TextButton(
                      key: const ValueKey('semverspot_skip'),
                      onPressed: onSkip,
                      child: Text(texts.skip),
                    ),
                  TextButton(
                    key: const ValueKey('semverspot_later'),
                    onPressed: onLater,
                    child: Text(texts.later),
                  ),
                  FilledButton(
                    key: const ValueKey('semverspot_update'),
                    onPressed: onUpdate,
                    child: Text(actionLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The full page of a `required` update: the app cannot be used. Its
/// reason (below the minimum, blocked with its text, no update for this
/// OS), the update button unless there is nothing to do, *Quit* on desktop
/// when given.
class SemverSpotRequiredPage extends StatelessWidget {
  /// The verdict shown.
  final SemverSpotVerdict verdict;

  /// The labels.
  final SemverSpotFlutterTexts texts;

  /// Called by the update button.
  final VoidCallback onUpdate;

  /// Called by *Quit*; no button when null.
  final VoidCallback? onQuit;

  /// The platform of the app (the download label).
  final String? platform;

  /// The CPU of the device (the download label).
  final String? arch;

  /// The page of [verdict] in [texts], calling [onUpdate] and [onQuit], its
  /// download label for [platform] and [arch].
  const SemverSpotRequiredPage({
    super.key,
    required this.verdict,
    required this.texts,
    required this.onUpdate,
    this.onQuit,
    this.platform,
    this.arch,
  });

  @override
  Widget build(BuildContext context) {
    var theme = Theme.of(context);
    var reason = verdict.reason.v;
    var body = switch (reason) {
      SemverSpotReason.os => texts.osDeadEndBody,
      SemverSpotReason.blocked => texts.blockedBody,
      _ => texts.requiredBody,
    };
    var blockedText = verdict.blockedText.v;
    var actionLabel = semverSpotActionLabel(
      texts,
      verdict,
      platform: platform,
      arch: arch,
    );
    var latest = verdict.latest.v?.version.v;
    return Material(
      key: const ValueKey('semverspot_required_page'),
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    reason == SemverSpotReason.os
                        ? Icons.phonelink_erase_rounded
                        : Icons.system_update_rounded,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    texts.requiredTitle,
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(body, textAlign: TextAlign.center),
                  if (blockedText != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      blockedText,
                      key: const ValueKey('semverspot_blocked_text'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  if (latest != null && actionLabel != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      '${texts.newVersion} $latest',
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (actionLabel != null)
                    FilledButton(
                      key: const ValueKey('semverspot_update'),
                      onPressed: onUpdate,
                      child: Text(actionLabel),
                    ),
                  if (onQuit != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      key: const ValueKey('semverspot_quit'),
                      onPressed: onQuit,
                      child: Text(texts.quit),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A banner: a web update (*A new version is available: Reload*) or the
/// message of a verdict (a maintenance notice), dismissible.
class SemverSpotBanner extends StatelessWidget {
  /// The verdict shown.
  final SemverSpotVerdict verdict;

  /// The labels.
  final SemverSpotFlutterTexts texts;

  /// Called by the update button (a web update); no button when null.
  final VoidCallback? onUpdate;

  /// Called by the dismiss button.
  final VoidCallback onDismiss;

  /// The banner of [verdict] in [texts], calling [onUpdate] and
  /// [onDismiss].
  const SemverSpotBanner({
    super.key,
    required this.verdict,
    required this.texts,
    required this.onDismiss,
    this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    var theme = Theme.of(context);
    var status = verdict.status.v ?? SemverSpotStatus.ok;
    var isUpdate =
        status == SemverSpotStatus.available ||
        status == SemverSpotStatus.recommended;
    var message = verdict.message.v;
    var warning = message?.level.v == SemverSpotMessageLevel.warning;
    String title;
    String? body;
    if (isUpdate) {
      title = texts.webUpdateBanner;
      var latest = verdict.latest.v?.version.v;
      body = latest == null ? null : '${texts.newVersion} $latest';
    } else {
      title = message?.title.v ?? message?.body.v ?? '';
      body = message?.title.v == null ? null : message?.body.v;
    }
    var color = isUpdate
        ? theme.colorScheme.primaryContainer
        : (warning
              ? theme.colorScheme.tertiaryContainer
              : theme.colorScheme.secondaryContainer);
    var onColor = isUpdate
        ? theme.colorScheme.onPrimaryContainer
        : (warning
              ? theme.colorScheme.onTertiaryContainer
              : theme.colorScheme.onSecondaryContainer);
    return Material(
      key: const ValueKey('semverspot_banner'),
      color: color,
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(
              isUpdate
                  ? Icons.refresh_rounded
                  : (warning
                        ? Icons.warning_amber_rounded
                        : Icons.info_outline_rounded),
              color: onColor,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(color: onColor),
                  ),
                  if (body != null)
                    Text(
                      body,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onColor,
                      ),
                    ),
                ],
              ),
            ),
            if (isUpdate && onUpdate != null)
              TextButton(
                key: const ValueKey('semverspot_update'),
                onPressed: onUpdate,
                child: Text(
                  semverSpotActionLabel(texts, verdict) ?? texts.reload,
                ),
              ),
            IconButton(
              key: const ValueKey('semverspot_dismiss'),
              onPressed: onDismiss,
              icon: Icon(
                Icons.close_rounded,
                color: onColor,
                semanticLabel: texts.dismiss,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
