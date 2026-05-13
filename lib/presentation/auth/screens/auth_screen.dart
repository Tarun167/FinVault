import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../bloc/auth_bloc.dart' as auth;
import '../widgets/auth_widgets.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<auth.AuthBloc, auth.AuthState>(
      builder: (context, state) {
        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.darkBg,
                  Color(0xFF0F1338),
                  Color(0xFF141834),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: SafeArea(
              child: switch (state.screen) {
                auth.AuthScreen.loading => const _LoadingView(),
                auth.AuthScreen.setup => _SetupNameView(),
                auth.AuthScreen.setupPin =>
                  const _PinView(isSetup: true),
                auth.AuthScreen.confirmPin =>
                  const _PinView(isSetup: true, isConfirm: true),
                auth.AuthScreen.login => const _PinView(isSetup: false),
                auth.AuthScreen.authenticated => const _LoadingView(),
              },
            ),
          ),
        );
      },
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primaryIndigo),
    );
  }
}

class _SetupNameView extends StatelessWidget {
  _SetupNameView();

  final TextEditingController _controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.account_balance_wallet_rounded,
            size: 72,
            color: AppColors.primaryIndigo,
          ),
          const SizedBox(height: 24),
          Text(
            'Welcome to FinVault',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: AppColors.textWhite,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your finances, locked down.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textGrey,
                ),
          ),
          const SizedBox(height: 48),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'What should we call you?',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.textWhite,
                      ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _controller,
                  style: const TextStyle(color: AppColors.textWhite),
                  decoration: const InputDecoration(
                    hintText: 'Enter your name',
                    prefixIcon: Icon(Icons.person_rounded,
                        color: AppColors.primaryIndigo),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    final name = _controller.text.trim();
                    if (name.isNotEmpty) {
                      context
                          .read<auth.AuthBloc>()
                          .add(auth.AuthSetupName(name));
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryIndigo,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 4,
                  ),
                  child: const Text(
                    'Continue',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PinView extends StatelessWidget {
  final bool isSetup;
  final bool isConfirm;

  const _PinView({required this.isSetup, this.isConfirm = false});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<auth.AuthBloc, auth.AuthState>(
      builder: (context, state) {
        final title = isSetup
            ? (isConfirm ? 'Confirm your PIN' : 'Create a PIN')
            : 'Welcome back${state.userName.isNotEmpty ? ', ${state.userName}' : ''}';
        final subtitle = isSetup
            ? (isConfirm
                ? 'Re-enter your PIN to confirm'
                : 'Set a 4-digit PIN to secure your app')
            : 'Enter your PIN to unlock';

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.primaryGradient,
                  boxShadow: [
                    BoxShadow(
                      color:
                          AppColors.primaryIndigo.withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  size: 36,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(color: AppColors.textWhite),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.textGrey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              PinDots(
                pinLength: AppConstants.pinLength,
                filledCount: state.currentPin.length,
                hasError: state.error != null,
              ),
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: state.error != null
                    ? Text(
                        state.error!,
                        key: ValueKey(state.error),
                        style: const TextStyle(
                          color: AppColors.accentCoral,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      )
                    : const SizedBox(height: 20),
              ),
              const Spacer(flex: 1),
              NumPad(
                onDigitPressed: (digit) {
                  context
                      .read<auth.AuthBloc>()
                      .add(auth.AuthPinDigitEntered(digit));
                },
                onDeletePressed: () {
                  context
                      .read<auth.AuthBloc>()
                      .add(auth.AuthPinDigitDeleted());
                },
                showBiometric: !isSetup &&
                    state.biometricEnabled &&
                    state.biometricAvailable,
                onBiometricPressed: () {
                  context
                      .read<auth.AuthBloc>()
                      .add(auth.AuthBiometricRequested());
                },
              ),
              const Spacer(flex: 1),
            ],
          ),
        );
      },
    );
  }
}
