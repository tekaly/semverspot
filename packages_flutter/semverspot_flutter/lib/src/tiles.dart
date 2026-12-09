/// The rows an app puts in its About and settings screens.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:semverspot/semverspot.dart';

import 'gate.dart';
import 'texts.dart';
import 'widgets.dart';

String _two(int value) => value.toString().padLeft(2, '0');

/// [at] as `2026-12-08 14:05` (local time).
String semverSpotFormatTime(DateTime at) {
  var local = at.toLocal();
  return '${local.year}-${_two(local.month)}-${_two(local.day)} '
      '${_two(local.hour)}:${_two(local.minute)}';
}

/// The words of the verdict of [check] in [texts]: `up to date`, `newer
/// than the latest release`, `update available (1.1.0)`, `update
/// recommended (1.1.0)`, `update required (1.1.0)`; `update checks are
/// off` for a check that did not run (opt in); with [failure], `could not
/// check...` when the service did not answer (otherwise the words of the
/// cached verdict).
///
/// The same words in every app: the About row, the report of a check asked
/// by the user ([semverSpotCheckAndReport]).
String semverSpotCheckWords(
  SemverSpotFlutterTexts texts,
  SemverSpotCheck check, {
  bool failure = true,
}) {
  if (check.disabled) {
    return texts.checkOff;
  }
  if (failure && check.error != null) {
    return texts.checkFailed;
  }
  var verdict = check.verdict;
  var latest = verdict.latest.v?.version.v;
  String withLatest(String words) =>
      latest == null ? words : '$words ($latest)';
  return switch (check.status) {
    SemverSpotStatus.ok =>
      verdict.ahead.v == true ? texts.newerThanLatest : texts.upToDate,
    SemverSpotStatus.available => withLatest(texts.updateAvailable),
    SemverSpotStatus.recommended => withLatest(texts.updateRecommended),
    SemverSpotStatus.required => withLatest(texts.updateRequired),
  };
}

/// Checks the version now, as the user asked ([controller] of the nearest
/// [SemverSpotGate] when null), past every cache (`fresh`: a release
/// published a minute ago is seen), and answers: the gate shows its dialog, its
/// banner or its required page when the verdict calls for one; otherwise a
/// line at the bottom of the screen (a [SnackBar] of the nearest
/// [ScaffoldMessenger]) says what the check found ([semverSpotCheckWords]:
/// `Version 1.0.20: up to date`), with the update button when there is
/// an update (a snoozed or skipped one).
///
/// [version] is the version shown (the client's when null), [texts] the
/// labels (the app's locale when null). Returns the check, or null without
/// a gate.
Future<SemverSpotCheck?> semverSpotCheckAndReport(
  BuildContext context, {
  SemverSpotGateController? controller,
  String? version,
  SemverSpotFlutterTexts? texts,
}) async {
  controller ??= SemverSpotGate.maybeOf(context);
  if (controller == null) {
    return null;
  }
  texts ??= SemverSpotFlutterTexts.of(context);
  version ??= controller.client.versionText;
  var messenger = ScaffoldMessenger.maybeOf(context);
  var check = await controller.checkNow(fresh: true);
  if (controller.prompt != SemverSpotPrompt.none || messenger == null) {
    return check;
  }
  var hasUpdate = !check.disabled && check.status != SemverSpotStatus.ok;
  var actionLabel = hasUpdate
      ? semverSpotActionLabel(
          texts,
          check.verdict,
          platform: controller.platform,
          arch: controller.arch,
        )
      : null;
  var gate = controller;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        key: const ValueKey('semverspot_report'),
        content: Text(
          texts.statusLine(version, semverSpotCheckWords(texts, check)),
        ),
        action: actionLabel == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                onPressed: () => unawaited(gate.update()),
              ),
      ),
    );
  return check;
}

/// The About row: *Version 1.0.20* and what the last check found
/// ([semverSpotCheckWords]: *up to date*, *update available (1.1.0)*...); a
/// tap checks again and reports ([semverSpotCheckAndReport]).
///
/// Reads the nearest [SemverSpotGate] (or [controller]); without one it
/// shows the version only.
class SemverSpotAboutTile extends StatelessWidget {
  /// The gate's controller; the nearest gate's when null.
  final SemverSpotGateController? controller;

  /// The version shown; the client's when null.
  final String? version;

  /// The labels; from the app's locale when null.
  final SemverSpotFlutterTexts? texts;

  /// The row of [controller] (the nearest gate's when null), showing
  /// [version] (the client's when null), in [texts].
  const SemverSpotAboutTile({
    super.key,
    this.controller,
    this.version,
    this.texts,
  });

  @override
  Widget build(BuildContext context) {
    var texts = this.texts ?? SemverSpotFlutterTexts.of(context);
    var controller = this.controller ?? SemverSpotGate.maybeOf(context);
    var version = this.version ?? controller?.client.versionText ?? '';
    if (controller == null) {
      return ListTile(
        leading: const Icon(Icons.info_outline_rounded),
        title: Text(texts.versionLine(version)),
      );
    }
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        var lastCheck = controller.lastCheck;
        var hasUpdate =
            lastCheck != null &&
            !lastCheck.disabled &&
            lastCheck.status != SemverSpotStatus.ok;
        String? subtitle;
        if (controller.checking) {
          subtitle = texts.checking;
        } else if (lastCheck != null && !lastCheck.disabled) {
          // The verdict known, the cached one when the service did not
          // answer: a tap says so.
          subtitle = semverSpotCheckWords(texts, lastCheck, failure: false);
        }
        return ListTile(
          key: const ValueKey('semverspot_about_tile'),
          leading: Icon(
            hasUpdate
                ? Icons.system_update_rounded
                : Icons.info_outline_rounded,
          ),
          title: Text(texts.versionLine(version)),
          subtitle: subtitle == null ? null : Text(subtitle),
          onTap: () => unawaited(
            semverSpotCheckAndReport(
              context,
              controller: controller,
              version: version,
              texts: texts,
            ),
          ),
        );
      },
    );
  }
}

/// The settings row of an opt in app: *Check for updates* (a switch),
/// *Check now* and the time of the last check.
///
/// Reads the nearest [SemverSpotGate] (or [controller]).
class SemverSpotSettingsTile extends StatelessWidget {
  /// The gate's controller; the nearest gate's when null.
  final SemverSpotGateController? controller;

  /// The labels; from the app's locale when null.
  final SemverSpotFlutterTexts? texts;

  /// The row of [controller] (the nearest gate's when null), in [texts].
  const SemverSpotSettingsTile({super.key, this.controller, this.texts});

  @override
  Widget build(BuildContext context) {
    var texts = this.texts ?? SemverSpotFlutterTexts.of(context);
    var controller = this.controller ?? SemverSpotGate.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        var enabled = controller.enabled ?? false;
        var at = controller.lastCheck?.at;
        var lastLine = controller.checking
            ? texts.checking
            : (at == null
                  ? texts.neverChecked
                  : '${texts.lastCheck} ${semverSpotFormatTime(at)}');
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              key: const ValueKey('semverspot_settings_switch'),
              title: Text(texts.checkForUpdates),
              subtitle: Text(lastLine),
              value: enabled,
              onChanged: (value) => unawaited(controller.setEnabled(value)),
            ),
            if (enabled)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextButton.icon(
                    key: const ValueKey('semverspot_check_now'),
                    onPressed: controller.checking
                        ? null
                        : () => unawaited(
                            semverSpotCheckAndReport(
                              context,
                              controller: controller,
                              texts: texts,
                            ),
                          ),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(texts.checkNow),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
