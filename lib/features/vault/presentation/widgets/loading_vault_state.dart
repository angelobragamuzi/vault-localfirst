import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';

class LoadingVaultState extends StatelessWidget {
  const LoadingVaultState({
    super.key,
    this.message = 'Carregando Vault deste local...',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: 18),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.secondaryText),
          ),
        ],
      ),
    );
  }
}
