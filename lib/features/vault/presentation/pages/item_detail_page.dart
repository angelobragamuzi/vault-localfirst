import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/location_service.dart';
import '../../data/models/vault_item.dart';
import '../../data/vault_repository.dart';
import '../widgets/loading_vault_state.dart';

const _detailPurple = Color(0xFF8F65FF);
const _detailPanel = Color(0xE60B071A);
const _detailMuted = Color(0xFF8C86A8);

class ItemDetailPage extends StatefulWidget {
  const ItemDetailPage({
    super.key,
    required this.repository,
    required this.locationService,
    required this.itemId,
  });

  final VaultRepository repository;
  final LocationService locationService;
  final String itemId;

  @override
  State<ItemDetailPage> createState() => _ItemDetailPageState();
}

class _ItemDetailPageState extends State<ItemDetailPage> {
  late Future<VaultItem> _itemFuture;
  bool _isOpening = false;

  @override
  void initState() {
    super.initState();
    _itemFuture = _loadItemForCurrentLocation();
  }

  Future<VaultItem> _loadItemForCurrentLocation() async {
    final location = await widget.locationService.getCurrentLocation();
    return widget.repository.getItemForCurrentLocation(
      itemId: widget.itemId,
      location: location,
      locationService: widget.locationService,
    );
  }

  Future<void> _openItem(VaultItem item) async {
    setState(() => _isOpening = true);

    try {
      final signedUrl = await widget.repository.createSignedUrl(item);
      final didLaunch = await launchUrl(
        Uri.parse(signedUrl),
        mode: LaunchMode.externalApplication,
      );

      if (!didLaunch) {
        final bytes = await widget.repository.downloadItem(item);
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/${item.fileName}');
        await file.writeAsBytes(bytes);
        await OpenFilex.open(file.path);
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => _isOpening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05030E),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('background.png', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xD9000000),
                  Color(0xCC050311),
                  Color(0xFF05030E),
                ],
              ),
            ),
          ),
          SafeArea(
            child: FutureBuilder<VaultItem>(
              future: _itemFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingVaultState(
                    message: 'Confirmando local...',
                  );
                }

                if (snapshot.hasError) {
                  return const _BlockedState();
                }

                final item = snapshot.requireData;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                  children: [
                    _DetailTopBar(onBack: () => Navigator.of(context).pop()),
                    const SizedBox(height: 34),
                    _ItemPreview(item: item, repository: widget.repository),
                    const SizedBox(height: 22),
                    _FileInfoCard(
                      item: item,
                      formattedSize: _formatBytes(item.fileSize),
                      formattedDate: _formatDate(item.createdAt),
                    ),
                    const SizedBox(height: 28),
                    _OpenFileButton(
                      isOpening: _isOpening,
                      onPressed: _isOpening ? null : () => _openItem(item),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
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
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }
}

class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Tooltip(
          message: 'Voltar',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onBack,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xB20B0718),
                border: Border.all(color: _detailPurple.withValues(alpha: .18)),
              ),
              child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
          ),
        ),
        const Expanded(
          child: Text(
            'A R Q U I V O',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _detailPurple,
              fontSize: 23,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 56),
      ],
    );
  }
}

class _ItemPreview extends StatelessWidget {
  const _ItemPreview({required this.item, required this.repository});

  final VaultItem item;
  final VaultRepository repository;

  @override
  Widget build(BuildContext context) {
    if (!item.isImage) {
      return _PreviewFallback(item: item);
    }

    return FutureBuilder<String>(
      future: repository.createSignedUrl(item),
      builder: (context, imageSnapshot) {
        if (!imageSnapshot.hasData) {
          return const SizedBox(
            height: 292,
            child: LoadingVaultState(message: 'Abrindo imagem...'),
          );
        }

        return Container(
          height: 292,
          decoration: BoxDecoration(
            color: _detailPanel,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _detailPurple.withValues(alpha: .18)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.network(
            imageSnapshot.requireData,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _PreviewFallback(item: item),
          ),
        );
      },
    );
  }
}

class _FileInfoCard extends StatelessWidget {
  const _FileInfoCard({
    required this.item,
    required this.formattedSize,
    required this.formattedDate,
  });

  final VaultItem item;
  final String formattedSize;
  final String formattedDate;

  @override
  Widget build(BuildContext context) {
    final title = item.title.isEmpty ? item.fileName : item.title;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _detailPanel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _detailPurple.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _detailPurple.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  item.isImage
                      ? Icons.image_outlined
                      : Icons.insert_drive_file_outlined,
                  color: _detailPurple,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.primaryText,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _DetailRow(label: 'Nome', value: item.fileName),
          _DetailRow(label: 'Tipo', value: item.mimeType),
          _DetailRow(label: 'Tamanho', value: formattedSize),
          _DetailRow(label: 'Guardado em', value: formattedDate),
          const SizedBox(height: 8),
          const Text(
            'Este arquivo pertence a este local.',
            style: TextStyle(color: _detailMuted),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: _detailMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppTheme.primaryText),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewFallback extends StatelessWidget {
  const _PreviewFallback({required this.item});

  final VaultItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 292,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _detailPanel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _detailPurple.withValues(alpha: .18)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            item.isImage ? Icons.image_outlined : Icons.description_outlined,
            color: _detailPurple,
            size: 64,
          ),
          const SizedBox(height: 14),
          Text(
            item.fileName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.primaryText,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OpenFileButton extends StatelessWidget {
  const _OpenFileButton({required this.isOpening, required this.onPressed});

  final bool isOpening;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: onPressed == null ? const Color(0xFF2D2450) : _detailPurple,
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: isOpening
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.open_in_new_rounded),
        label: const Text('Baixar ou abrir arquivo'),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(64),
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withValues(alpha: .64),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _BlockedState extends StatelessWidget {
  const _BlockedState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _detailPanel,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _detailPurple.withValues(alpha: .18)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, color: _detailPurple, size: 46),
              const SizedBox(height: 18),
              Text(
                'Este item só pode ser acessado no local onde foi guardado.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
