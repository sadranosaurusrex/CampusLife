import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/campus_logo.dart';
import '../../core/widgets/pin_pad.dart';
import '../../providers/app_providers.dart';

/// Figcraft SCR_Sup_06_LockScreen (Light & Dark):
/// 4-digit PIN entry keypad + optional Biometric unlock.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _entered = '';
  bool _hasError = false;
  bool _biometricSupported = false;

  @override
  void initState() {
    super.initState();
    _initBiometrics();
  }

  Future<void> _initBiometrics() async {
    final settings = ref.read(settingsProvider);
    if (!settings.biometricEnabled) return;
    final available = await ref.read(securityServiceProvider).isBiometricAvailable();
    if (!mounted) return;
    setState(() => _biometricSupported = available);
    if (available) {
      await _tryBiometricUnlock();
    }
  }

  Future<void> _tryBiometricUnlock() async {
    final strings = AppStrings.of(context);
    final ok = await ref
        .read(securityServiceProvider)
        .authenticateWithBiometrics(reason: strings.useBiometrics);
    if (ok && mounted) {
      ref.read(settingsProvider.notifier).unlockFromBiometric();
    }
  }

  void _onDigit(String digit) {
    if (_entered.length >= 4) return;
    setState(() {
      _hasError = false;
      _entered += digit;
    });
    if (_entered.length == 4) {
      final ok = ref.read(settingsProvider.notifier).verifyAndUnlockPin(_entered);
      if (!ok) {
        Future.delayed(const Duration(milliseconds: 180), () {
          if (!mounted) return;
          setState(() {
            _hasError = true;
            _entered = '';
          });
        });
      }
    }
  }

  void _onBackspace() {
    if (_entered.isEmpty) return;
    setState(() {
      _hasError = false;
      _entered = _entered.substring(0, _entered.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CampusLogo(size: 72, showShadow: true),
                const SizedBox(height: AppSpacing.md),
                Text(strings.lockTitle, style: context.tt.headlineMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _hasError ? strings.wrongPin : strings.lockSubtitle,
                  textAlign: TextAlign.center,
                  style: context.tt.bodyMedium?.copyWith(
                    color: _hasError ? cs.error : cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                PinPadWidget(
                  enteredLength: _entered.length,
                  hasError: _hasError,
                  onDigit: _onDigit,
                  onBackspace: _onBackspace,
                  isPersian: settings.isPersian,
                  onBiometricTap:
                      settings.biometricEnabled && _biometricSupported
                          ? _tryBiometricUnlock
                          : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
