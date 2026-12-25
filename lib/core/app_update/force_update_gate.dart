import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../i18n/i18n.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/brand.dart';
import '../widgets/ui.dart';
import 'force_update.dart';

/// Covers the whole app with an "Update Required" screen while this build is
/// below the minimum version. Checked at launch and whenever the app returns
/// to the foreground, since Android usually resumes rather than restarts it.
class ForceUpdateGate extends StatefulWidget {
  const ForceUpdateGate({super.key, required this.child, this.check = ForceUpdate.fetch});

  final Widget child;
  final Future<ForceUpdate?> Function() check;

  @override
  State<ForceUpdateGate> createState() => _ForceUpdateGateState();
}

class _ForceUpdateGateState extends State<ForceUpdateGate> with WidgetsBindingObserver {
  static const _recheckInterval = Duration(minutes: 1);

  ForceUpdate? _status;
  bool _checking = false;
  DateTime? _lastCheck;

  bool get _blocked => _status?.required ?? false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final last = _lastCheck;
    if (_blocked || last == null || DateTime.now().difference(last) >= _recheckInterval) _check();
  }

  Future<void> _check() async {
    if (_checking) return;
    _checking = true;
    _lastCheck = DateTime.now();
    final status = await widget.check();
    _checking = false;
    // A failed re-check keeps the current state rather than unblocking.
    if (!mounted || status == null) return;
    if (status.required && !_blocked) FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _status = status);
  }

  Future<void> _openStore() async {
    try {
      await launchUrl(Uri.parse(_status!.storeUrl), mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not open the store: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      // Always at the same place in the tree, so the app keeps its state.
      ExcludeFocus(
        excluding: _blocked,
        child: ExcludeSemantics(excluding: _blocked, child: widget.child),
      ),
      if (_blocked) _ForceUpdateScreen(onUpdate: _openStore),
    ],
  );
}

class _ForceUpdateScreen extends StatelessWidget {
  const _ForceUpdateScreen({required this.onUpdate});
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.cream,
    child: SafeArea(
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const PanditEmblem(height: 112),
                  const SizedBox(height: 24),
                  const PanditWordmark(width: 170),
                  const SizedBox(height: 40),
                  Text(
                    t('force_update_title', 'Update Required'),
                    textAlign: TextAlign.center,
                    style: AppText.heading(size: 26),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t('force_update_message', 'This version is no longer supported. Please update the app to continue.'),
                    textAlign: TextAlign.center,
                    style: AppText.body(size: 15, color: AppColors.mutedForeground, height: 1.5),
                  ),
                  const SizedBox(height: 32),
                  AppButton(label: t('force_update_button', 'Update Now'), icon: LucideIcons.download, onPressed: onUpdate),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
