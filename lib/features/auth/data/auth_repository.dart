import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import 'auth_user.dart';

class AuthRepositoryException implements Exception {
  const AuthRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  Future<AuthUser> signIn({
    required String name,
    required String password,
  }) async {
    return _runAuthFunction(
      functionName: 'vault_sign_in',
      name: name,
      password: password,
    );
  }

  Future<AuthUser> signUp({
    required String name,
    required String password,
  }) async {
    return _runAuthFunction(
      functionName: 'vault_sign_up',
      name: name,
      password: password,
    );
  }

  Future<AuthUser> _runAuthFunction({
    required String functionName,
    required String name,
    required String password,
  }) async {
    final normalizedName = name.trim();
    if (normalizedName.length < 3) {
      throw const AuthRepositoryException(
        'Use um nome com pelo menos 3 caracteres.',
      );
    }

    if (password.length < 6) {
      throw const AuthRepositoryException(
        'Use uma senha com pelo menos 6 caracteres.',
      );
    }

    try {
      final response = await _client.rpc(
        functionName,
        params: {'input_name': normalizedName, 'input_password': password},
      );

      return AuthUser.fromJson(_firstRowFrom(response));
    } on AuthRepositoryException {
      rethrow;
    } on PostgrestException catch (error) {
      throw AuthRepositoryException(error.message);
    } on Object catch (error) {
      throw AuthRepositoryException('Falha na autenticação: $error');
    }
  }

  Map<String, dynamic> _firstRowFrom(Object? response) {
    if (response is List && response.isNotEmpty) {
      return Map<String, dynamic>.from(response.first as Map);
    }

    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }

    throw const AuthRepositoryException('Nome ou senha inválidos.');
  }
}
