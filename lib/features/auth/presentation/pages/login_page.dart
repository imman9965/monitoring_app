import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/flavor_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/flavor_guard.dart';
import '../../logic/bloc/auth_bloc.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _emailFormKey = GlobalKey<FormState>();
  final _phoneFormKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _phoneCtrl.text = "+91 ";

    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _submitEmail() {
    if (_emailFormKey.currentState!.validate()) {
      context.read<AuthBloc>().add(
            AuthLoginRequested(_emailCtrl.text.trim(), _passwordCtrl.text),
          );
    }
  }

  void _submitPhone() {
    if (_phoneFormKey.currentState!.validate()) {
      context.read<AuthBloc>().add(AuthOtpRequested(_phoneCtrl.text.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = FlavorConfig.isAdmin;
    final accent = isAdmin ? AppTheme.warning : AppTheme.primary;

    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) {
          // Only react when this page is on top of the navigation stack.
          // Once we push /otp, the OTP page becomes responsible for state changes.
          final route = ModalRoute.of(context);
          return route?.isCurrent ?? true;
        },
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: AppTheme.danger),
            );
          } else if (state is AuthOtpSent) {
            context.push('/otp', extra: {
              'phone': state.phone,
              'expiresIn': state.expiresIn,
              'devCode': state.devCode,
            });
          } else if (state is AuthAuthenticated) {
            handleFlavorAuth(context, state.user);
          }
        },
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 32),
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        isAdmin ? Icons.admin_panel_settings : Icons.location_on,
                        size: 48,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      isAdmin ? 'Admin Console' : 'Welcome Back',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isAdmin
                          ? 'Sign in to manage your workforce'
                          : 'Sign in to mark your attendance',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 32),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: TabBar(
                        controller: _tabs,
                        indicator: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: const [
                            BoxShadow(blurRadius: 4, color: Colors.black12),
                          ],
                        ),
                        indicatorPadding: const EdgeInsets.all(4),
                        dividerColor: Colors.transparent,
                        labelColor: AppTheme.textDark,
                        unselectedLabelColor: AppTheme.textMuted,
                        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                        tabs: const [
                          Tab(text: 'Email'),
                          Tab(text: 'Phone (OTP)'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 280,
                      child: TabBarView(
                        controller: _tabs,
                        children: [
                          _buildEmailForm(),
                          _buildPhoneForm(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (!isAdmin)
                      const Text(
                        'Demo: john@company.com / employee123\nor +919999900002 (any 6-digit code shown in server logs)',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      )
                    else
                      const Text(
                        'Demo: admin@company.com / admin123\nor +919999900001 (OTP shown in server logs)',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailForm() {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _emailCtrl,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            keyboardType: TextInputType.emailAddress,
            validator: (v) => v == null || v.isEmpty || !v.contains('@')
                ? 'Enter a valid email'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) => v == null || v.length < 6 ? 'Min 6 characters' : null,
          ),
          const SizedBox(height: 20),
          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              final loading = state is AuthLoading;
              return ElevatedButton(
                onPressed: loading ? null : _submitEmail,
                child: loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Sign In'),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneForm() {
    return Form(
      key: _phoneFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _phoneCtrl,
            decoration: const InputDecoration(
              labelText: 'Phone (with country code)',
              hintText: '+919999900002',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d+]')),
              LengthLimitingTextInputFormatter(15),
            ],
            validator: (v) {
              if (v == null || v.isEmpty) return 'Phone required';
              final digits = v.replaceAll(RegExp(r'\D'), '');
              if (digits.length < 8) return 'Enter a valid phone number';
              return null;
            },
          ),
          const SizedBox(height: 12),
          const Text(
            'We\'ll send a 6-digit code to this number',
            style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 20),
          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              final loading = state is AuthLoading;
              return ElevatedButton.icon(
                onPressed: loading ? null : _submitPhone,
                icon: loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Icon(Icons.send),
                label: const Text('Send OTP'),
              );
            },
          ),
        ],
      ),
    );
  }
}
