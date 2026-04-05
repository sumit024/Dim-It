import 'package:flutter/material.dart';

import '../view_model/dimmer_view_model.dart';
import '../widgets/dimmer_toggle_widgets.dart';

class DimmerHomePage extends StatefulWidget {
  const DimmerHomePage({super.key, required this.viewModel});

  final DimmerViewModel viewModel;

  @override
  State<DimmerHomePage> createState() => _DimmerHomePageState();
}

class _DimmerHomePageState extends State<DimmerHomePage>
    with WidgetsBindingObserver {
  DimmerViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _vm.bootstrap();
    _vm.addListener(_onVmChanged);
  }

  @override
  void dispose() {
    _vm.removeListener(_onVmChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onVmChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _vm.onAppResumed();
    }
  }

  Future<void> _onToggle(bool value) async {
    final err = await _vm.setDimmerEnabled(value);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
    }
  }

  Future<void> _onIntensityChanged(double v) async {
    await _vm.setIntensity(v);
  }

  Future<void> _onBatteryTap() async {
    final showHint = await _vm.openBatterySettings();
    if (!mounted) return;
    if (showHint) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Open Settings → Apps → Dim It → Battery → Unrestricted',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_vm.loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final card = Theme.of(context).colorScheme.surface;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_vm.supportsSystemOverlay) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'System-wide dimming is only available on Android.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.nights_stay_outlined,
                    color: Colors.white,
                    size: 60,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Dim It',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 36),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      DimmerToggleRow(
                        enabled: _vm.enabled,
                        onChanged: _onToggle,
                      ),
                      const SizedBox(height: 24),
                      Slider(
                        value: _vm.intensity.clamp(0, 100),
                        min: 0,
                        max: 100,
                        activeColor: Colors.white,
                        inactiveColor: Colors.white24,
                        onChanged: _vm.enabled ? _onIntensityChanged : null,
                      ),
                      Text(
                        '${_vm.intensity.round()}%',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_vm.supportsSystemOverlay) ...[
                  const SizedBox(height: 24),
                  TextButton.icon(
                    onPressed: _onBatteryTap,
                    icon: Icon(
                      Icons.battery_charging_full,
                      color: Colors.white.withValues(alpha: 0.6),
                      size: 20,
                    ),
                    label: Text(
                      'Battery optimization',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'If dimming stops in the background, allow unrestricted '
                    'battery use for this app.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
