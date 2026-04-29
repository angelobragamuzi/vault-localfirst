import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import 'core/app_theme.dart';
import 'core/supabase_config.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/auth_user.dart';
import 'features/auth/presentation/pages/auth_page.dart';
import 'features/vault/data/vault_repository.dart';
import 'features/vault/presentation/pages/splash_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VaultApp());
}

class VaultApp extends StatelessWidget {
  const VaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vault',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const AppStartupPage(),
    );
  }
}

class AppStartupPage extends StatefulWidget {
  const AppStartupPage({super.key});

  @override
  State<AppStartupPage> createState() => _AppStartupPageState();
}

class _AppStartupPageState extends State<AppStartupPage> {
  late final Future<void> _startupFuture = _initialize();
  AuthUser? _currentUser;

  Future<void> _initialize() async {
    await dotenv.load(fileName: '.env');

    if (!SupabaseConfig.isConfigured) {
      return;
    }

    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _startupFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: SafeArea(
              child: Center(
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return StartupErrorPage(error: snapshot.error);
        }

        if (!SupabaseConfig.isConfigured) {
          return const MissingSupabaseConfigPage();
        }

        final currentUser = _currentUser;
        if (currentUser == null) {
          return AuthPage(
            repository: AuthRepository(Supabase.instance.client),
            onAuthenticated: (user) => setState(() => _currentUser = user),
          );
        }

        return SplashPage(
          repository: VaultRepository(Supabase.instance.client, currentUser),
          userName: currentUser.name,
          onSignOut: () => setState(() => _currentUser = null),
        );
      },
    );
  }
}

class StartupErrorPage extends StatelessWidget {
  const StartupErrorPage({super.key, required this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppTheme.accent,
                  size: 44,
                ),
                const SizedBox(height: 18),
                Text(
                  'Não foi possível iniciar o Vault.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  '$error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.secondaryText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MissingSupabaseConfigPage extends StatelessWidget {
  const MissingSupabaseConfigPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppTheme.accent.withValues(alpha: .4),
                    ),
                  ),
                  child: const Icon(
                    Icons.lock_outline,
                    color: AppTheme.accent,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Vault',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Configure o Supabase para iniciar o app.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.secondaryText),
                ),
                const SizedBox(height: 20),
                const SelectableText(
                  'Crie um arquivo .env na raiz com SUPABASE_URL e '
                  'SUPABASE_ANON_KEY.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.primaryText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
