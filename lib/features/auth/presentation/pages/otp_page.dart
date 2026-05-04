import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/flavor_guard.dart';
import '../../logic/bloc/auth_bloc.dart';

class OtpPage extends StatefulWidget {
  final String phone;
  final int expiresIn;
  final String? devCode;

  const OtpPage({
    super.key,
    required this.phone,
    required this.expiresIn,
    this.devCode,
  });

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final _controllers = List.generate(6, (_) => TextEditingController());
  final _focusNodes = List.generate(6, (_) => FocusNode());

  Timer? _countdown;
  int _remaining = 0;

  @override
  void initState() {
    super.initState();
    _remaining = widget.expiresIn;
    _startCountdown();
    // Pre-fill dev code if present (debugging convenience)
    if (widget.devCode != null && widget.devCode!.length == 6) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (var i = 0; i < 6; i++) {
          _controllers[i].text = widget.devCode![i];
        }
      });
    }
  }

  void _startCountdown() {
    _countdown?.cancel();
    _countdown = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remaining <= 0) {
        t.cancel();
        return;
      }
      setState(() => _remaining--);
    });
  }

  @override
  void dispose() {
    _countdown?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  void _verify() {
    if (_code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter all 6 digits'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }
    context.read<AuthBloc>().add(AuthOtpVerifyRequested(widget.phone, _code));
  }

  void _resend() {
    context.read<AuthBloc>().add(AuthOtpRequested(widget.phone));
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            context.read<AuthBloc>().add(AuthOtpReset());
            context.pop();
          },
        ),
      ),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: AppTheme.danger),
            );
          } else if (state is AuthOtpSent) {
            // Resend success — reset timer and clear stale digits
            setState(() => _remaining = state.expiresIn);
            for (final c in _controllers) {
              c.clear();
            }
            _focusNodes[0].requestFocus();
            _startCountdown();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('New OTP sent'),
                backgroundColor: AppTheme.secondary,
              ),
            );
          } else if (state is AuthAuthenticated) {
            handleFlavorAuth(context, state.user);
          }
        },
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),
                const Text(
                  'Verify your phone',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'We sent a 6-digit code to ${widget.phone}',
                  style: const TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(6, (i) => _buildBox(i)),
                ),
                const SizedBox(height: 24),
                if (_remaining > 0)
                  Center(
                    child: Text(
                      'Code expires in ${_formatTime(_remaining)}',
                      style: const TextStyle(color: AppTheme.textMuted),
                    ),
                  )
                else
                  Center(
                    child: TextButton.icon(
                      onPressed: _resend,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Resend code'),
                    ),
                  ),
                const SizedBox(height: 32),
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, state) {
                    final loading = state is AuthLoading;
                    return ElevatedButton(
                      onPressed: loading ? null : _verify,
                      child: loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.white),
                            )
                          : const Text('Verify & Sign In'),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBox(int i) {
    return SizedBox(
      width: 48,
      height: 56,
      child: TextField(
        controller: _controllers[i],
        focusNode: _focusNodes[i],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(
          counterText: '',
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (v) {
          if (v.isNotEmpty && i < 5) {
            _focusNodes[i + 1].requestFocus();
          } else if (v.isEmpty && i > 0) {
            _focusNodes[i - 1].requestFocus();
          }
          if (i == 5 && v.isNotEmpty) _verify();
        },
      ),
    );
  }
}
