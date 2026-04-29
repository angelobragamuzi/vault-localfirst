import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../data/models/vault_item.dart';

const _cardPurple = Color(0xFF8F65FF);
const _cardBackground = Color(0xE60B071A);
const _cardMuted = Color(0xFF8C86A8);

class VaultItemCard extends StatelessWidget {
  const VaultItemCard({super.key, required this.item, required this.onTap});

  final VaultItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final displayTitle = item.title.isEmpty ? item.fileName : item.title;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardPurple.withValues(alpha: .14)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              Icon(_iconFor(item), color: _cardPurple, size: 38),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.primaryText,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _formatDate(item.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _cardMuted, fontSize: 15),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xB4130D2B),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _formatBytes(item.fileSize),
                  style: const TextStyle(
                    color: _cardMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.more_vert_rounded, color: _cardMuted),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(VaultItem item) {
    if (item.isImage) {
      return Icons.image_outlined;
    }

    if (item.mimeType == 'application/pdf' ||
        item.fileName.toLowerCase().endsWith('.pdf')) {
      return Icons.picture_as_pdf_outlined;
    }

    return Icons.description_outlined;
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatDate(DateTime value) {
    final local = value.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(local.year, local.month, local.day);
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';

    if (date == today) {
      return 'Hoje, $time';
    }

    if (date == today.subtract(const Duration(days: 1))) {
      return 'Ontem, $time';
    }

    const months = [
      'jan',
      'fev',
      'mar',
      'abr',
      'mai',
      'jun',
      'jul',
      'ago',
      'set',
      'out',
      'nov',
      'dez',
    ];

    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]}, $time';
  }
}
