import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'app_icon.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Empty state widget used when no data is available.
/// Shows an icon, title, subtitle, and an optional debug label.
class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.label,
    this.action,
    this.actionLabel,
    this.actionWidget,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// Optional label shown in debug mode (e.g. "[TAHAP 2]")
  final String? label;

  final VoidCallback? action;
  final String? actionLabel;
  final Widget? actionWidget;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: context.warna.aksenLembut,
                shape: BoxShape.circle,
              ),
              child: AppIcon(icon, size: 44, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.warna.teksKedua,
                  ),
              textAlign: TextAlign.center,
            ),
            if (label != null) ...[
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: context.latarNada(AppColors.warningContainer),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
            if (actionWidget != null) ...[
              const SizedBox(height: 24),
              actionWidget!,
            ] else if (action != null && actionLabel != null) ...[
              const SizedBox(height: 24),
              FilledButton(
                onPressed: action,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
