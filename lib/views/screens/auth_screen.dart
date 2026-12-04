import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_session.dart';
import '../../controllers/planner_controller.dart';
import '../../core/app_theme.dart';
import '../../data/atm_api.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({this.register = false, super.key});
  final bool register;
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _busy = false;
  bool _visible = false;
  String? _error;
  bool _registered = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = ref.read(apiProvider);
    final credentials = <String, Object?>{
      'email': _email.text.trim(),
      'password': _password.text,
    };
    try {
      if (widget.register && !_registered) {
        await api.object('POST', 'users', body: credentials);
        _registered = true;
      }
      final result = await api.object('POST', 'sessions', body: credentials);
      final token = result['token'];
      if (token is! String || token.isEmpty) {
        throw const ApiException(
          'The API did not return a session. Please try signing in again.',
        );
      }
      if (!mounted) {
        return;
      }
      TextInput.finishAutofillContext();
      ref.read(authSessionProvider).setToken(token);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = _registered
              ? 'Your account was created. Sign in to continue. ${error.message}'
              : error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not complete sign-in. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  void _switchPage() {
    final next = GoRouterState.of(context).uri.queryParameters['next'];
    context.go(
      Uri(
        path: widget.register ? '/login' : '/register',
        queryParameters: next == null ? null : {'next': next},
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 80).clamp(0, double.infinity),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          'assets/branding/ascent.svg',
                          width: 32,
                          height: 32,
                          semanticsLabel: 'ATM Ascent logo',
                        ),
                        const SizedBox(width: 12),
                        const Flexible(
                          child: Text(
                            'another task manager.',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                              letterSpacing: -.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                    Container(
                      padding: EdgeInsets.all(
                        constraints.maxWidth < 480 ? 24 : 36,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: AutofillGroup(
                        child: Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                widget.register
                                    ? 'Make room for what matters.'
                                    : 'Welcome back.',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineLarge,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                widget.register
                                    ? 'Create your account and take your first small step.'
                                    : 'A little focus. A little progress. Your plan is waiting.',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 28),
                              TextFormField(
                                controller: _email,
                                enabled: !_busy && !_registered,
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                ),
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.email],
                                autocorrect: false,
                                validator: (value) =>
                                    value == null ||
                                        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                            .hasMatch(value.trim())
                                    ? 'Enter a valid email address.'
                                    : null,
                              ),
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _password,
                                enabled: !_busy,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  helperText: widget.register
                                      ? '12–72 bytes (most letters use one byte).'
                                      : null,
                                  helperMaxLines: 2,
                                  suffixIcon: IconButton(
                                    tooltip: _visible
                                        ? 'Hide password'
                                        : 'Show password',
                                    onPressed: () => setState(() {
                                      _visible = !_visible;
                                    }),
                                    icon: Icon(
                                      _visible
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                    ),
                                  ),
                                ),
                                obscureText: !_visible,
                                autocorrect: false,
                                enableSuggestions: false,
                                autofillHints: [
                                  widget.register
                                      ? AutofillHints.newPassword
                                      : AutofillHints.password,
                                ],
                                textInputAction: widget.register
                                    ? TextInputAction.next
                                    : TextInputAction.done,
                                onFieldSubmitted: (_) {
                                  if (!widget.register) _submit();
                                },
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Enter your password.';
                                  }
                                  final bytes = utf8.encode(value).length;
                                  if (widget.register &&
                                      (bytes < 12 || bytes > 72)) {
                                    return 'Use a password between 12 and 72 bytes.';
                                  }
                                  return null;
                                },
                              ),
                              if (widget.register) ...[
                                const SizedBox(height: 18),
                                TextFormField(
                                  controller: _confirmation,
                                  enabled: !_busy,
                                  obscureText: !_visible,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  decoration: const InputDecoration(
                                    labelText: 'Confirm password',
                                  ),
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submit(),
                                  validator: (value) => value != _password.text
                                      ? 'Passwords do not match.'
                                      : null,
                                ),
                              ],
                              if (_error != null) ...[
                                const SizedBox(height: 20),
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    _error!,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 24),
                              FilledButton(
                                onPressed: _busy ? null : _submit,
                                child: _busy
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        widget.register && !_registered
                                            ? 'Create account'
                                            : 'Sign in',
                                      ),
                              ),
                              const SizedBox(height: 16),
                              TextButton(
                                onPressed: _busy ? null : _switchPage,
                                child: Text(
                                  widget.register
                                      ? 'Already have an account? Sign in'
                                      : 'New here? Create an account',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Small steps. Meaningful progress.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
