import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';

class EmptyVaultState extends StatelessWidget {
  const EmptyVaultState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border),
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                color: AppTheme.accent,
                size: 34,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Nenhum arquivo neste local',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.primaryText,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Quando alguém guardar algo neste raio, ele aparece aqui.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.secondaryText),
            ),
          ],
        ),
      ),
    );
  }
}
