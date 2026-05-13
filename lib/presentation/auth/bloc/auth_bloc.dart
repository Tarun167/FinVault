import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:local_auth/local_auth.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/security_utils.dart';

// ── Events ──

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthCheckStatus extends AuthEvent {}

class AuthPinDigitEntered extends AuthEvent {
  final String digit;
  const AuthPinDigitEntered(this.digit);
  @override
  List<Object?> get props => [digit];
}

class AuthPinDigitDeleted extends AuthEvent {}

class AuthPinSubmitted extends AuthEvent {}

class AuthBiometricRequested extends AuthEvent {}

class AuthSetupName extends AuthEvent {
  final String name;
  const AuthSetupName(this.name);
  @override
  List<Object?> get props => [name];
}

class AuthToggleBiometric extends AuthEvent {
  final bool enabled;
  const AuthToggleBiometric(this.enabled);
  @override
  List<Object?> get props => [enabled];
}

class AuthLogout extends AuthEvent {}

// ── States ──

enum AuthScreen { loading, setup, setupPin, confirmPin, login, authenticated }

class AuthState extends Equatable {
  final AuthScreen screen;
  final String currentPin;
  final String? setupPin; // First PIN entry during setup
  final String userName;
  final bool biometricAvailable;
  final bool biometricEnabled;
  final int failedAttempts;
  final bool isLockedOut;
  final DateTime? lockoutEnd;
  final String? error;

  const AuthState({
    this.screen = AuthScreen.loading,
    this.currentPin = '',
    this.setupPin,
    this.userName = '',
    this.biometricAvailable = false,
    this.biometricEnabled = false,
    this.failedAttempts = 0,
    this.isLockedOut = false,
    this.lockoutEnd,
    this.error,
  });

  AuthState copyWith({
    AuthScreen? screen,
    String? currentPin,
    String? setupPin,
    String? userName,
    bool? biometricAvailable,
    bool? biometricEnabled,
    int? failedAttempts,
    bool? isLockedOut,
    DateTime? lockoutEnd,
    String? error,
  }) {
    return AuthState(
      screen: screen ?? this.screen,
      currentPin: currentPin ?? this.currentPin,
      setupPin: setupPin ?? this.setupPin,
      userName: userName ?? this.userName,
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      isLockedOut: isLockedOut ?? this.isLockedOut,
      lockoutEnd: lockoutEnd ?? this.lockoutEnd,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        screen,
        currentPin,
        setupPin,
        userName,
        biometricAvailable,
        biometricEnabled,
        failedAttempts,
        isLockedOut,
        lockoutEnd,
        error,
      ];
}

// ── BLoC ──

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LocalAuthentication _localAuth = LocalAuthentication();

  AuthBloc() : super(const AuthState()) {
    on<AuthCheckStatus>(_onCheckStatus);
    on<AuthPinDigitEntered>(_onPinDigitEntered);
    on<AuthPinDigitDeleted>(_onPinDigitDeleted);
    on<AuthPinSubmitted>(_onPinSubmitted);
    on<AuthBiometricRequested>(_onBiometricRequested);
    on<AuthSetupName>(_onSetupName);
    on<AuthToggleBiometric>(_onToggleBiometric);
    on<AuthLogout>(_onLogout);
  }

  Future<void> _onCheckStatus(
      AuthCheckStatus event, Emitter<AuthState> emit) async {
    final isFirst = await SecurityUtils.isFirstLaunch();

    if (isFirst) {
      emit(state.copyWith(screen: AuthScreen.setup));
      return;
    }

    final biometricAvailable = await _checkBiometricAvailability();
    final biometricEnabled = await SecurityUtils.isBiometricEnabled();
    final userName = await SecurityUtils.getUserName();

    emit(state.copyWith(
      screen: AuthScreen.login,
      biometricAvailable: biometricAvailable,
      biometricEnabled: biometricEnabled,
      userName: userName,
    ));

    // Auto-trigger biometric if enabled
    if (biometricEnabled && biometricAvailable) {
      add(AuthBiometricRequested());
    }
  }

  Future<void> _onSetupName(
      AuthSetupName event, Emitter<AuthState> emit) async {
    await SecurityUtils.setUserName(event.name);
    emit(state.copyWith(
      screen: AuthScreen.setupPin,
      userName: event.name,
    ));
  }

  Future<void> _onPinDigitEntered(
      AuthPinDigitEntered event, Emitter<AuthState> emit) async {
    if (state.currentPin.length >= AppConstants.pinLength) return;
    if (state.isLockedOut) {
      if (state.lockoutEnd != null &&
          DateTime.now().isAfter(state.lockoutEnd!)) {
        emit(state.copyWith(
          isLockedOut: false,
          failedAttempts: 0,
          error: null,
        ));
      } else {
        return;
      }
    }

    final newPin = state.currentPin + event.digit;
    emit(state.copyWith(currentPin: newPin, error: null));

    if (newPin.length == AppConstants.pinLength) {
      add(AuthPinSubmitted());
    }
  }

  void _onPinDigitDeleted(
      AuthPinDigitDeleted event, Emitter<AuthState> emit) {
    if (state.currentPin.isEmpty) return;
    emit(state.copyWith(
      currentPin: state.currentPin.substring(0, state.currentPin.length - 1),
      error: null,
    ));
  }

  Future<void> _onPinSubmitted(
      AuthPinSubmitted event, Emitter<AuthState> emit) async {
    final pin = state.currentPin;

    if (state.screen == AuthScreen.setupPin) {
      // First PIN entry during setup
      emit(AuthState(
        screen: AuthScreen.confirmPin,
        setupPin: pin,
        userName: state.userName,
        biometricAvailable: state.biometricAvailable,
      ));
    } else if (state.screen == AuthScreen.confirmPin) {
      // Confirm PIN matches
      if (pin == state.setupPin) {
        await SecurityUtils.createPin(pin);
        final biometricAvailable = await _checkBiometricAvailability();
        emit(state.copyWith(
          screen: AuthScreen.authenticated,
          currentPin: '',
          biometricAvailable: biometricAvailable,
        ));
      } else {
        emit(AuthState(
          screen: AuthScreen.setupPin,
          userName: state.userName,
          error: 'PINs don\'t match. Try again.',
          biometricAvailable: state.biometricAvailable,
        ));
      }
    } else if (state.screen == AuthScreen.login) {
      // Verify PIN
      final verified = await SecurityUtils.verifyPin(pin);
      if (verified) {
        emit(state.copyWith(
          screen: AuthScreen.authenticated,
          currentPin: '',
          failedAttempts: 0,
        ));
      } else {
        final newAttempts = state.failedAttempts + 1;
        if (newAttempts >= AppConstants.maxPinAttempts) {
          emit(state.copyWith(
            currentPin: '',
            failedAttempts: newAttempts,
            isLockedOut: true,
            lockoutEnd: DateTime.now().add(
              const Duration(seconds: AppConstants.lockoutDurationSeconds),
            ),
            error:
                'Too many attempts. Locked for ${AppConstants.lockoutDurationSeconds}s.',
          ));
        } else {
          emit(state.copyWith(
            currentPin: '',
            failedAttempts: newAttempts,
            error:
                'Wrong PIN. ${AppConstants.maxPinAttempts - newAttempts} attempts left.',
          ));
        }
      }
    }
  }

  Future<void> _onBiometricRequested(
      AuthBiometricRequested event, Emitter<AuthState> emit) async {
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Unlock FinVault',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
      if (authenticated) {
        emit(state.copyWith(
          screen: AuthScreen.authenticated,
          currentPin: '',
          failedAttempts: 0,
        ));
      }
    } catch (_) {
      // Biometric failed — user can still use PIN
    }
  }

  Future<void> _onToggleBiometric(
      AuthToggleBiometric event, Emitter<AuthState> emit) async {
    await SecurityUtils.setBiometricEnabled(event.enabled);
    emit(state.copyWith(biometricEnabled: event.enabled));
  }

  void _onLogout(AuthLogout event, Emitter<AuthState> emit) {
    emit(const AuthState(screen: AuthScreen.login));
  }

  Future<bool> _checkBiometricAvailability() async {
    try {
      final isAvailable = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return isAvailable && isSupported;
    } catch (_) {
      return false;
    }
  }
}
