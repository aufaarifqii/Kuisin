import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'kiko_mascot.dart';
import '../../../core/theme/warna_kuisin.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    this.expression = KikoExpression.semangat,
    required this.title,
    required this.subtitle,
  });

  final KikoExpression expression;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kiko Mascot Container
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.tepiNada(AppColors.outlineVariant), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: KikoMascot(
            size: 68,
            expression: expression,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: context.warna.teks,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: context.warna.teksKedua,
              ),
        ),
      ],
    );
  }
}
