import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../utils/persian_utils.dart';

/// Figcraft 4-digit PIN Keypad with Persian/English digits,
/// tactile circular buttons, dot indicators, backspace & biometric slot.
class PinPadWidget extends StatelessWidget {
  const PinPadWidget({
    super.key,
    required this.enteredLength,
    required this.onDigit,
    required this.onBackspace,
    required this.isPersian,
    this.pinLength = 4,
    this.hasError = false,
    this.onBiometricTap,
    this.biometricIcon = Icons.fingerprint_rounded,
  });

  final int enteredLength;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool isPersian;
  final int pinLength;
  final bool hasError;
  final VoidCallback? onBiometricTap;
  final IconData biometricIcon;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final rows = const [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Pin dots
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(pinLength, (i) {
              final filled = i < enteredLength;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                margin: const EdgeInsets.symmetric(horizontal: 8),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasError
                      ? cs.error
                      : (filled ? cs.primary : Colors.transparent),
                  border: Border.all(
                    color: hasError
                        ? cs.error
                        : (filled ? cs.primary : cs.outline),
                    width: 2,
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        // Always lay keypad digits 1-2-3 left-to-right like standard numeric pinpads
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              for (final row in rows) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: row.map((d) => _digitKey(context, d)).toList(),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 72,
                    height: 64,
                    child: onBiometricTap != null
                        ? Center(
                            child: InkWell(
                              onTap: onBiometricTap,
                              borderRadius: BorderRadius.circular(AppRadius.full),
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: cs.primaryContainer,
                                ),
                                child: Icon(
                                  biometricIcon,
                                  color: cs.onPrimaryContainer,
                                  size: 28,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  _digitKey(context, '0'),
                  SizedBox(
                    width: 72,
                    height: 64,
                    child: Center(
                      child: InkWell(
                        onTap: onBackspace,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: cs.surfaceContainerHigh,
                          ),
                          child: Icon(
                            Icons.backspace_outlined,
                            color: cs.onSurface,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _digitKey(BuildContext context, String digit) {
    final cs = context.cs;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: InkWell(
        onTap: () => onDigit(digit),
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: cs.surfaceContainer,
            border: Border.all(color: cs.outlineVariant),
          ),
          alignment: Alignment.center,
          child: Text(
            PersianUtils.digits(digit, isPersian: isPersian),
            style: context.tt.headlineMedium?.copyWith(fontSize: 22),
          ),
        ),
      ),
    );
  }
}
