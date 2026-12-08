/// The rows an app puts in its About and settings screens.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:semverspot/semverspot.dart';

import 'gate.dart';
import 'texts.dart';

String _two(int value) => value.toString().padLeft(2, '0');

/// [at] as `2026-12-08 14:05` (local time).
String semverSpotFormatTime(DateTime at) {
  var local = at.toLocal();
  return '${local.year}-${_two(local.month)}-${_two(local.day)} '
      '${_two(local.hour)}:${_two(local.minute)}';
}

/// The About row: *Version 1.0.20* and *update available* or *up to date*;
/// a tap opens the update when there is one, checks otherwise.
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
        var status = controller.verdict?.status.v;
        var hasUpdate =
            status == SemverSpotStatus.available ||
            status == SemverSpotStatus.recommended ||
            status == SemverSpotStatus.required;
        String? subtitle;
        if (controller.checking) {
          subtitle = texts.checking;
        } else if (hasUpdate) {
          var latest = controller.verdict?.latest.v?.version.v;
          subtitle = latest == null
              ? texts.updateAvailable
              : '${texts.updateAvailable} ($latest)';
        } else if (controller.lastCheck != null &&
            !controller.lastCheck!.disabled) {
          subtitle = texts.upToDate;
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
            hasUpdate ? controller.update() : controller.checkNow(),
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
                        : () => unawaited(controller.checkNow()),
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
