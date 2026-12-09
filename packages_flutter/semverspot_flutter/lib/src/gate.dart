/// The gate: checks the version at start and on resume, and shows the
/// dialog, the banner or the required page over the app, without a
/// Navigator.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:semverspot/semverspot.dart';

import 'actions.dart';
import 'texts.dart';
import 'widgets.dart';

/// The state of a gate: the last check, what is shown, and the actions of
/// the buttons. The About and settings rows, and the demo, read it and call
/// [checkNow].
class SemverSpotGateController extends ChangeNotifier {
  /// The client of the app.
  final SemverSpotClient client;

  /// True on the web (banners instead of dialogs, *Reload*).
  final bool isWeb;

  /// The update action.
  final SemverSpotActionHandler onAction;

  SemverSpotCheck? _lastCheck;
  var _prompt = SemverSpotPrompt.none;
  var _running = 0;
  bool? _enabled;
  var _disposed = false;
  var _generation = 0;

  /// The controller of [client] ([isWeb] or not), running [onAction] for
  /// the update button.
  SemverSpotGateController({
    required this.client,
    required this.isWeb,
    SemverSpotActionHandler? onAction,
  }) : onAction = onAction ?? semverSpotDefaultAction;

  /// The last check (cached at start, then the service's), or null.
  SemverSpotCheck? get lastCheck => _lastCheck;

  /// The verdict of the last check, or null.
  SemverSpotVerdict? get verdict => _lastCheck?.verdict;

  /// What is shown now.
  SemverSpotPrompt get prompt => _prompt;

  /// True while asking the service.
  bool get checking => _running > 0;

  /// True when the check runs (always unless opt in and not turned on);
  /// null until read.
  bool? get enabled => _enabled;

  /// The platform of the app (`android`), for the labels.
  String? get platform => client.info.platform ?? semverSpotCurrentPlatform;

  /// The CPU of the device, for the labels.
  String? get arch => client.info.arch;

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> _apply(SemverSpotCheck check, int generation) async {
    var prompt = check.disabled
        ? SemverSpotPrompt.none
        : await client.promptFor(check.verdict, isWeb: isWeb);
    if (generation != _generation) {
      return;
    }
    _lastCheck = check;
    _prompt = prompt;
    _notify();
  }

  /// At start: the cached verdict at once (a cached `required` blocks),
  /// then the service's.
  Future<void> start() async {
    var generation = _generation;
    _enabled = await client.isEnabled();
    _notify();
    var cached = await client.checkCached();
    if (cached != null && generation == _generation) {
      await _apply(cached, generation);
    }
    await checkNow();
  }

  /// Asks the service now and shows what its verdict calls for.
  ///
  /// [fresh] for a check the user asked for (the version row, *Check
  /// now*): no cache on the way answers it, see [SemverSpotClient.check].
  Future<SemverSpotCheck> checkNow({bool fresh = false}) async {
    var generation = ++_generation;
    _running++;
    _notify();
    try {
      var check = await client.check(fresh: fresh);
      await _apply(check, generation);
      return check;
    } finally {
      _running--;
      _notify();
    }
  }

  /// On resume: asks again when the interval of the last verdict passed.
  Future<void> resumed() async {
    if (await client.isDue()) {
      await checkNow();
    }
  }

  /// Turns the check on or off (opt in), checking at once when turned on.
  Future<void> setEnabled(bool enabled) async {
    await client.setEnabled(enabled);
    _enabled = enabled;
    if (!enabled) {
      _generation++;
      _prompt = SemverSpotPrompt.none;
    }
    _notify();
    if (enabled) {
      await checkNow();
    }
  }

  /// The update button: runs [onAction]; hides a dialog or a banner (a
  /// required page stays).
  Future<void> update() async {
    var verdict = this.verdict;
    if (verdict == null) {
      return;
    }
    if (_prompt != SemverSpotPrompt.page) {
      _prompt = SemverSpotPrompt.none;
      _notify();
    }
    await onAction(verdict);
  }

  /// *Later*: hides the dialog (3 days for an available update, until the
  /// next start for a recommended one).
  Future<void> later() async {
    var verdict = this.verdict;
    _prompt = SemverSpotPrompt.none;
    _notify();
    if (verdict != null) {
      await client.snooze(verdict);
    }
  }

  /// *Skip this version*: never shows this release again.
  Future<void> skip() async {
    var verdict = this.verdict;
    _prompt = SemverSpotPrompt.none;
    _notify();
    if (verdict != null) {
      await client.skip(verdict);
    }
  }

  /// Hides the banner until the next check.
  void dismissBanner() {
    if (_prompt == SemverSpotPrompt.banner) {
      _prompt = SemverSpotPrompt.none;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}

/// Builds what the gate shows for [controller] (a replacement of the
/// default dialog, page or banner).
typedef SemverSpotGateBuilder =
    Widget Function(BuildContext context, SemverSpotGateController controller);

/// Checks the version of the app at start and on resume, and shows over
/// [child] the update dialog, the web banner or the required page.
///
/// Made for the `builder` of a `MaterialApp`, above its Navigator:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) =>
///       SemverSpotGate(client: semverSpot, child: child!),
/// )
/// ```
///
/// It needs no Navigator and no Overlay: it draws in a Stack over [child].
class SemverSpotGate extends StatefulWidget {
  /// The client of the app.
  final SemverSpotClient client;

  /// The app.
  final Widget child;

  /// True for banners and *Reload* (the web); from the client's platform
  /// when null.
  final bool? isWeb;

  /// The update action (opens the link, reloads the page by default).
  final SemverSpotActionHandler? onAction;

  /// *Quit* on the required page (desktop); no button when null.
  final VoidCallback? onQuit;

  /// The labels; from the app's locale when null.
  final SemverSpotFlutterTexts? texts;

  /// False to check only when asked ([SemverSpotGateController.checkNow]).
  final bool checkOnStart;

  /// Replaces the dialog.
  final SemverSpotGateBuilder? dialogBuilder;

  /// Replaces the required page.
  final SemverSpotGateBuilder? pageBuilder;

  /// Replaces the banner.
  final SemverSpotGateBuilder? bannerBuilder;

  /// A gate over [child] for [client]: web or not ([isWeb]), running
  /// [onAction] and [onQuit], in [texts], checking at start unless
  /// [checkOnStart] is false, with optional [dialogBuilder], [pageBuilder]
  /// and [bannerBuilder].
  const SemverSpotGate({
    super.key,
    required this.client,
    required this.child,
    this.isWeb,
    this.onAction,
    this.onQuit,
    this.texts,
    this.checkOnStart = true,
    this.dialogBuilder,
    this.pageBuilder,
    this.bannerBuilder,
  });

  /// The controller of the nearest gate, or null.
  static SemverSpotGateController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_SemverSpotGateScope>()
      ?.notifier;

  /// The controller of the nearest gate.
  ///
  /// Throws a [StateError] when there is none.
  static SemverSpotGateController of(BuildContext context) {
    var controller = maybeOf(context);
    if (controller == null) {
      throw StateError('No SemverSpotGate above this context');
    }
    return controller;
  }

  @override
  State<SemverSpotGate> createState() => _SemverSpotGateState();
}

class _SemverSpotGateScope extends InheritedNotifier<SemverSpotGateController> {
  const _SemverSpotGateScope({
    required SemverSpotGateController controller,
    required super.child,
  }) : super(notifier: controller);
}

class _SemverSpotGateState extends State<SemverSpotGate> {
  late SemverSpotGateController _controller;
  AppLifecycleListener? _lifecycle;

  bool get _isWeb =>
      widget.isWeb ??
      (widget.client.info.platform ?? semverSpotCurrentPlatform) == 'web';

  void _create() {
    _controller = SemverSpotGateController(
      client: widget.client,
      isWeb: _isWeb,
      onAction: widget.onAction,
    );
    if (widget.checkOnStart) {
      unawaited(_controller.start());
    }
  }

  @override
  void initState() {
    super.initState();
    _create();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_controller.resumed()),
    );
  }

  @override
  void didUpdateWidget(covariant SemverSpotGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.client != widget.client || oldWidget.isWeb != widget.isWeb) {
      _controller.dispose();
      _create();
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SemverSpotGateScope(
      controller: _controller,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, child) => _buildStack(context, child!),
        child: widget.child,
      ),
    );
  }

  Widget _buildStack(BuildContext context, Widget child) {
    var texts = widget.texts ?? SemverSpotFlutterTexts.of(context);
    var controller = _controller;
    var verdict = controller.verdict;
    var prompt = verdict == null ? SemverSpotPrompt.none : controller.prompt;
    var blocking =
        prompt == SemverSpotPrompt.page || prompt == SemverSpotPrompt.dialog;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: blocking,
          child: IgnorePointer(ignoring: blocking, child: child),
        ),
        if (prompt == SemverSpotPrompt.banner && verdict != null)
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child:
                      widget.bannerBuilder?.call(context, controller) ??
                      SemverSpotBanner(
                        verdict: verdict,
                        texts: texts,
                        onUpdate: controller.update,
                        onDismiss: controller.dismissBanner,
                      ),
                ),
              ),
            ),
          ),
        if (prompt == SemverSpotPrompt.dialog && verdict != null) ...[
          const ModalBarrier(dismissible: false, color: Colors.black54),
          Center(
            child: SingleChildScrollView(
              child:
                  widget.dialogBuilder?.call(context, controller) ??
                  SemverSpotDialog(
                    verdict: verdict,
                    texts: texts,
                    platform: controller.platform,
                    arch: controller.arch,
                    onUpdate: controller.update,
                    onLater: controller.later,
                    onSkip: verdict.status.v == SemverSpotStatus.available
                        ? controller.skip
                        : null,
                  ),
            ),
          ),
        ],
        if (prompt == SemverSpotPrompt.page && verdict != null)
          Positioned.fill(
            child:
                widget.pageBuilder?.call(context, controller) ??
                SemverSpotRequiredPage(
                  verdict: verdict,
                  texts: texts,
                  platform: controller.platform,
                  arch: controller.arch,
                  onUpdate: controller.update,
                  onQuit: widget.onQuit,
                ),
          ),
      ],
    );
  }
}
