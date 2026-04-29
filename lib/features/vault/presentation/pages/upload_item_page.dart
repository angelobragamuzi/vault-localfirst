import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/location_service.dart';
import '../../data/vault_repository.dart';
import '../widgets/loading_vault_state.dart';

const _uploadPurple = Color(0xFF8F65FF);
const _uploadPanel = Color(0xE60B071A);
const _uploadMuted = Color(0xFF8C86A8);

class UploadItemPage extends StatefulWidget {
  const UploadItemPage({
    super.key,
    required this.repository,
    required this.locationService,
  });

  final VaultRepository repository;
  final LocationService locationService;

  @override
  State<UploadItemPage> createState() => _UploadItemPageState();
}

class _UploadItemPageState extends State<UploadItemPage> {
  final _titleController = TextEditingController();
  _SelectedVaultFile? _selectedFile;
  bool _isUploading = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(withData: true);
    final file = result?.files.single;
    final bytes = file?.bytes;

    if (file == null || bytes == null) {
      return;
    }

    setState(() {
      _selectedFile = _SelectedVaultFile(
        bytes: bytes,
        fileName: file.name,
        mimeType: lookupMimeType(file.name, headerBytes: bytes),
      );
    });
  }

  Future<void> _pickImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
    );

    if (image == null) {
      return;
    }

    final bytes = await image.readAsBytes();
    setState(() {
      _selectedFile = _SelectedVaultFile(
        bytes: bytes,
        fileName: image.name,
        mimeType: image.mimeType,
      );
    });
  }

  Future<void> _upload() async {
    final selectedFile = _selectedFile;
    if (selectedFile == null) {
      _showMessage('Selecione um arquivo para guardar neste local.');
      return;
    }

    setState(() => _isUploading = true);

    try {
      final location = await widget.locationService.getCurrentLocation();
      final container = await widget.repository.getOrCreateContainerForLocation(
        location: location,
        locationService: widget.locationService,
      );

      await widget.repository.uploadItem(
        container: container,
        upload: VaultUpload(
          bytes: selectedFile.bytes,
          fileName: selectedFile.fileName,
          mimeType: selectedFile.mimeType,
          title: _titleController.text,
        ),
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on Object catch (error) {
      if (mounted) {
        _showMessage(error.toString());
        setState(() => _isUploading = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
              children: [
                _UploadTopBar(onBack: () => Navigator.of(context).pop()),
                const SizedBox(height: 56),
                _UploadTarget(
                  selectedFile: _selectedFile,
                  onTap: _isUploading ? null : _pickFile,
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: _PickOptionButton(
                        icon: Icons.attach_file_rounded,
                        label: 'Arquivo',
                        onTap: _isUploading ? null : _pickFile,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PickOptionButton(
                        icon: Icons.image_outlined,
                        label: 'Imagem',
                        onTap: _isUploading ? null : _pickImage,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (_selectedFile != null) ...[
                  _SelectedFileCard(file: _selectedFile!),
                  const SizedBox(height: 26),
                ],
                const _FieldLabel('NOME DO ARQUIVO'),
                const SizedBox(height: 10),
                _UploadTextField(
                  controller: _titleController,
                  hintText: 'Digite um nome para o arquivo',
                ),
                const SizedBox(height: 34),
                _UploadButton(
                  isUploading: _isUploading,
                  onPressed: _isUploading ? null : _upload,
                ),
              ],
            ),
          ),
          if (_isUploading)
            Container(
              color: Colors.black.withValues(alpha: .74),
              child: const LoadingVaultState(
                message: 'Guardando no Vault deste local...',
              ),
            ),
        ],
      ),
    );
  }
}

class _UploadTopBar extends StatelessWidget {
  const _UploadTopBar({required this.onBack});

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
                border: Border.all(color: _uploadPurple.withValues(alpha: .18)),
              ),
              child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
          ),
        ),
        const Expanded(
          child: Text(
            'U P L O A D',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _uploadPurple,
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 56),
      ],
    );
  }
}

class _UploadTarget extends StatelessWidget {
  const _UploadTarget({required this.selectedFile, required this.onTap});

  final _SelectedVaultFile? selectedFile;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final file = selectedFile;

    return Center(
      child: Tooltip(
        message: 'Selecionar arquivo',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 244,
            height: 244,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xB20B0718),
              border: Border.all(color: _uploadPurple.withValues(alpha: .34)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.file_upload_outlined,
                  color: _uploadPurple,
                  size: 54,
                ),
                const SizedBox(height: 18),
                Text(
                  file == null ? 'Selecione um arquivo' : 'Arquivo selecionado',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.primaryText,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  file == null ? 'toque para escolher' : file.fileName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _uploadMuted, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PickOptionButton extends StatelessWidget {
  const _PickOptionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.primaryText,
        minimumSize: const Size.fromHeight(50),
        side: BorderSide(color: _uploadPurple.withValues(alpha: .26)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: const Color(0x990B0718),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: _uploadMuted,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _UploadTextField extends StatelessWidget {
  const _UploadTextField({required this.controller, required this.hintText});

  final TextEditingController controller;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.done,
      cursorColor: _uploadPurple,
      style: const TextStyle(color: AppTheme.primaryText, fontSize: 17),
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: _uploadPanel,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _uploadPurple.withValues(alpha: .18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _uploadPurple.withValues(alpha: .58)),
        ),
      ),
    );
  }
}

class _UploadButton extends StatelessWidget {
  const _UploadButton({required this.isUploading, required this.onPressed});

  final bool isUploading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: onPressed == null ? const Color(0xFF2D2450) : _uploadPurple,
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: isUploading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.file_upload_outlined),
        label: const Text('Enviar arquivo'),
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
          textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _SelectedVaultFile {
  const _SelectedVaultFile({
    required this.bytes,
    required this.fileName,
    this.mimeType,
  });

  final Uint8List bytes;
  final String fileName;
  final String? mimeType;
}

class _SelectedFileCard extends StatelessWidget {
  const _SelectedFileCard({required this.file});

  final _SelectedVaultFile file;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _uploadPanel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _uploadPurple.withValues(alpha: .18)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _uploadPurple.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.insert_drive_file_outlined,
              color: _uploadPurple,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.primaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatBytes(file.bytes.length),
                  style: const TextStyle(color: _uploadMuted),
                ),
              ],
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
}
