import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../../core/usecases/usecase.dart';
import '../../../domain/usecases/auth/get_current_user_usecase.dart';
import '../../../domain/usecases/auth/login_usecase.dart';
import '../../../domain/usecases/auth/logout_usecase.dart';
import '../../../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

@injectable
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase _loginUseCase;
  final LogoutUseCase _logoutUseCase;
  final GetCurrentUserUseCase _getCurrentUserUseCase;
  final AuthRepository _authRepository; // Needed for isAuthenticated check

  AuthBloc(
    this._loginUseCase,
    this._logoutUseCase,
    this._getCurrentUserUseCase,
    this._authRepository,
  ) : super(const AuthInitial()) {
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRequestOtp>(_onRequestOtp);
    on<AuthVerifyOtp>(_onVerifyOtp);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthCheckRequested>(_onCheckRequested);
    on<AuthGetCurrentUser>(_onGetCurrentUser);
    on<AuthContinueAsGuest>((event, emit) {
      emit(const AuthGuestMode());
    });
    on<AuthCustomerRegisterRequested>(_onCustomerRegisterRequested);
    on<AuthCustomerLoginRequested>(_onCustomerLoginRequested);
  }

  Future<void> _onCustomerRegisterRequested(
    AuthCustomerRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _authRepository.registerCustomer(
      name: event.name,
      email: event.email,
      password: event.password,
      phone: event.phone,
      qatarId: event.qatarId,
    );
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthCustomerRegistered(
        message: 'Registration successful! Please sign in with your credentials.',
        email: user.email.isNotEmpty ? user.email : event.email,
      )),
    );
  }

  Future<void> _onCustomerLoginRequested(
    AuthCustomerLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _authRepository.loginCustomer(
      identifier: event.identifier,
      password: event.password,
    );
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _loginUseCase(LoginParams(
      email: event.email,
      password: event.password,
    ));
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> _onRequestOtp(
    AuthRequestOtp event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _authRepository.requestOtp(event.phone);
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (_) => emit(AuthOtpSent(event.phone)),
    );
  }

  Future<void> _onVerifyOtp(
    AuthVerifyOtp event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _authRepository.verifyOtp(event.phone, event.otp);
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    await _logoutUseCase(NoParams());
    emit(const AuthUnauthenticated());
  }

  Future<void> _onCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    final isAuthenticated = await _authRepository.isAuthenticated();
    if (isAuthenticated) {
      add(const AuthGetCurrentUser());
    } else {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onGetCurrentUser(
    AuthGetCurrentUser event,
    Emitter<AuthState> emit,
  ) async {
    // Only emit loading if we don't have a user yet
    if (state is! AuthAuthenticated) {
      emit(const AuthLoading());
    }

    final result = await _getCurrentUserUseCase(NoParams());
    result.fold(
      (failure) {
        emit(AuthError(failure.message));
        emit(const AuthUnauthenticated());
      },
      (user) => emit(AuthAuthenticated(user)),
    );
  }
}
