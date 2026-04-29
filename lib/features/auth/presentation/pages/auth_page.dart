import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../../data/auth_user.dart';

const _loginPurple = Color(0xFF8F65FF);
const _loginDeepPurple = Color(0xFF2E126E);
const _loginText = Color(0xFFE9E0FF);
const _loginMutedText = Color(0xFF817A9E);

class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    required this.repository,
    required this.onAuthenticated,
  });

  final AuthRepository repository;
  final ValueChanged<AuthUser> onAuthenticated;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isCreatingAccount = false;
  bool _isSubmitting = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = _isCreatingAccount
          ? await widget.repository.signUp(
              name: _nameController.text,
              password: _passwordController.text,
            )
          : await widget.repository.signIn(
              name: _nameController.text,
              password: _passwordController.text,
            );

      if (mounted) {
        widget.onAuthenticated(user);
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final actionLabel = _isCreatingAccount ? 'CRIAR CONTA' : 'ENTRAR';
    final toggleLabel = _isCreatingAccount
        ? 'Já tenho acesso'
        : 'Criar acesso com nome e senha';

    return Scaffold(
      resizeToAvoidBottomInset: false,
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
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0x99000000),
                  Color(0xFF02020A),
                ],
                stops: [0, .36, .72, 1],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 740;
                final horizontalPadding = constraints.maxWidth < 380
                    ? 28.0
                    : 36.0;

                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    compact ? 18 : 28,
                    horizontalPadding,
                    compact ? 10 : 18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: constraints.maxHeight * .08),
                      _VaultMark(compact: compact),
                      SizedBox(height: constraints.maxHeight * .12),
                      Expanded(
                        child: Align(
                          alignment: const Alignment(0, -.18),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _LoginField(
                                controller: _nameController,
                                enabled: !_isSubmitting,
                                label: 'Nome',
                                hint: 'Digite seu nome',
                                compact: compact,
                                textInputAction: TextInputAction.next,
                                textCapitalization: TextCapitalization.words,
                              ),
                              SizedBox(height: compact ? 18 : 22),
                              _LoginField(
                                controller: _passwordController,
                                enabled: !_isSubmitting,
                                label: 'Senha',
                                hint: 'Digite sua senha',
                                compact: compact,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _submit(),
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Mostrar senha'
                                      : 'Ocultar senha',
                                  onPressed: _isSubmitting
                                      ? null
                                      : () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: _loginPurple.withValues(alpha: .9),
                                    size: compact ? 22 : 24,
                                  ),
                                ),
                              ),
                              SizedBox(height: compact ? 26 : 32),
                              _VaultButton(
                                label: actionLabel,
                                compact: compact,
                                isSubmitting: _isSubmitting,
                                onPressed: _isSubmitting ? null : _submit,
                              ),
                              SizedBox(height: compact ? 6 : 10),
                              TextButton(
                                onPressed: _isSubmitting
                                    ? null
                                    : () => setState(
                                        () => _isCreatingAccount =
                                            !_isCreatingAccount,
                                      ),
                                style: TextButton.styleFrom(
                                  foregroundColor: _loginText.withValues(
                                    alpha: .72,
                                  ),
                                  textStyle: TextStyle(
                                    fontSize: compact ? 13 : 14,
                                  ),
                                ),
                                child: Text(toggleLabel),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _VaultMark extends StatelessWidget {
  const _VaultMark({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final logoSize = compact ? 38.0 : 42.0;
    final keyGap = compact ? 76.0 : 92.0;
    final keyHeight = compact ? 72.0 : 82.0;
    final ringSize = compact ? 28.0 : 30.0;
    final stemHeight = compact ? 48.0 : 56.0;

    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFB28AFF), Color(0xFF6F49E8)],
          ).createShader(bounds),
          child: _VaultLogoText(size: logoSize),
        ),
        SizedBox(height: keyGap),
        SizedBox(
          width: ringSize,
          height: keyHeight,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: ringSize - 8,
                child: Container(
                  width: 2,
                  height: stemHeight,
                  decoration: BoxDecoration(
                    color: _loginPurple.withValues(alpha: .72),
                    boxShadow: [
                      BoxShadow(
                        color: _loginPurple.withValues(alpha: .6),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: ringSize,
                height: ringSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _loginPurple, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: _loginPurple.withValues(alpha: .36),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VaultLogoText extends StatelessWidget {
  const _VaultLogoText({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      'V A U L T',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white,
        fontSize: size,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _LoginField extends StatelessWidget {
  const _LoginField({
    required this.controller,
    required this.enabled,
    required this.label,
    required this.hint,
    this.obscureText = false,
    this.compact = false,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final bool enabled;
  final String label;
  final String hint;
  final bool obscureText;
  final bool compact;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final fontSize = compact ? 17.0 : 18.0;

    return TextField(
      controller: controller,
      enabled: enabled,
      obscureText: obscureText,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      onSubmitted: onSubmitted,
      cursorColor: _loginPurple,
      style: TextStyle(
        color: _loginText,
        fontSize: fontSize,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: suffixIcon,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        isDense: true,
        filled: false,
        contentPadding: EdgeInsets.only(top: 4, bottom: compact ? 10 : 12),
        labelStyle: TextStyle(
          color: _loginText.withValues(alpha: .72),
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: TextStyle(
          color: _loginMutedText.withValues(alpha: .74),
          fontSize: fontSize,
          fontWeight: FontWeight.w400,
        ),
        disabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: _loginPurple.withValues(alpha: .34)),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: _loginPurple.withValues(alpha: .78)),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: _loginPurple, width: 1.6),
        ),
      ),
    );
  }
}

class _VaultButton extends StatelessWidget {
  const _VaultButton({
    required this.label,
    required this.compact,
    required this.isSubmitting,
    required this.onPressed,
  });

  final String label;
  final bool compact;
  final bool isSubmitting;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          colors: onPressed == null
              ? const [Color(0xFF2B2350), Color(0xFF453B6F)]
              : const [_loginDeepPurple, Color(0xFF4321A0), Color(0xFF603BE8)],
        ),
        boxShadow: [
          BoxShadow(
            color: _loginPurple.withValues(alpha: .28),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withValues(alpha: .62),
          minimumSize: Size.fromHeight(compact ? 52 : 58),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontSize: compact ? 16 : 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        child: isSubmitting
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }
}
