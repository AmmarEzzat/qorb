

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/locale_provider.dart';
import '../utils/Colors.dart';
import '../utils/app_sizes.dart';

class LanguageToggle extends StatelessWidget {
  final bool showLabel;

  const LanguageToggle({
    super.key,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LocaleProvider>();
    final isAr = provider.isArabic;

    return GestureDetector(
      onTap: () => provider.toggleLocale(),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.spaceMD,
          vertical: AppSizes.spaceXS,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(AppSizes.radiusXXL),
          border: Border.all(
              color: Colors.white.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isAr ? "🇬🇧" : "🇪🇬",
              style: TextStyle(fontSize: AppSizes.lg),
            ),
            if (showLabel) ...[
              SizedBox(width: AppSizes.spaceXS),
              Text(
                isAr ? "EN" : "عربي",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: AppSizes.sm,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
