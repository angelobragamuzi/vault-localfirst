import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/location_service.dart';
import '../../data/vault_repository.dart';
import '../widgets/loading_vault_state.dart';
import 'vault_home_page.dart';
import 'vault_session.dart';

class SplashPage extends StatefulWidget {
  SplashPage({
    super.key,
    required this.repository,
    required this.userName,
    required this.onSignOut,
    LocationService? locationService,
  }) : locationService = locationService ?? LocationService();

  final VaultRepository repository;
  final String userName;
  final VoidCallback onSignOut;
  final LocationService locationService;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  String? _error;
  VaultSession? _session;
  LocationFailureAction _errorAction = LocationFailureAction.none;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _error = null;
      _errorAction = LocationFailureAction.none;
    });

    try {
      final location = await widget.locationService.getCurrentLocation();
      final container = await widget.repository.getOrCreateContainerForLocation(
        location: location,
        locationService: widget.locationService,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _session = VaultSession(location: location, container: container);
      });
    } on LocationServiceException catch (exception, stackTrace) {
      debugPrint('Location error: $exception');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _error = exception.message;
          _errorAction = exception.action;
        });
      }
    } on VaultRepositoryException catch (exception, stackTrace) {
      debugPrint('Vault repository error: $exception');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _error = exception.message;
          _errorAction = LocationFailureAction.none;
        });
      }
    } on Object catch (error, stackTrace) {
      debugPrint('Unexpected bootstrap error: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _error =
              'Não foi possível preparar o Vault deste local.\n\nDetalhes: $error';
          _errorAction = LocationFailureAction.none;
        });
      }
    }
  }

  Future<void> _openSettings() async {
    await widget.locationService.openSettingsFor(_errorAction);
  }

  String get _settingsLabel {
    return switch (_errorAction) {
      LocationFailureAction.openAppSettings => 'Abrir configurações do app',
      LocationFailureAction.openLocationSettings => 'Abrir localização',
      LocationFailureAction.none => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session != null) {
      return VaultHomePage(
        repository: widget.repository,
        locationService: widget.locationService,
        session: session,
        userName: widget.userName,
        onSignOut: widget.onSignOut,
      );
    }

    return Scaffold(
      body: SafeArea(
        child: _error == null
            ? const LoadingVaultState(message: 'Detectando local...')
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_off_outlined,
                        color: AppTheme.accent,
                        size: 44,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 18),
                      if (_errorAction != LocationFailureAction.none) ...[
                        OutlinedButton.icon(
                          onPressed: _openSettings,
                          icon: const Icon(Icons.settings_outlined),
                          label: Text(_settingsLabel),
                        ),
                        const SizedBox(height: 10),
                      ],
                      ElevatedButton.icon(
                        onPressed: _bootstrap,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
