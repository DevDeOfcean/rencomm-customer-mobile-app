import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/models/country_config.dart';
import '../../../core/utils/locale_helper.dart';

// Events
abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

class SettingsThemeChanged extends SettingsEvent {
  final ThemeMode themeMode;
  const SettingsThemeChanged(this.themeMode);

  @override
  List<Object?> get props => [themeMode];
}

class SettingsLanguageChanged extends SettingsEvent {
  final Locale locale;
  const SettingsLanguageChanged(this.locale);

  @override
  List<Object?> get props => [locale];
}

class SettingsCountryChanged extends SettingsEvent {
  final CountryConfig country;
  const SettingsCountryChanged(this.country);

  @override
  List<Object?> get props => [country];
}

class SettingsNotificationToggle extends SettingsEvent {
  final bool? push;
  final bool? email;
  final bool? paymentReminders;
  final bool? repairUpdates;

  const SettingsNotificationToggle({
    this.push,
    this.email,
    this.paymentReminders,
    this.repairUpdates,
  });

  @override
  List<Object?> get props => [push, email, paymentReminders, repairUpdates];
}

class SettingsBiometricsToggle extends SettingsEvent {
  final bool enabled;
  const SettingsBiometricsToggle(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class SettingsLoad extends SettingsEvent {}

// State
class SettingsState extends Equatable {
  final ThemeMode themeMode;
  final Locale? locale;
  final CountryConfig country;
  final bool pushNotificationsEnabled;
  final bool emailNotificationsEnabled;
  final bool paymentRemindersEnabled;
  final bool repairUpdatesEnabled;
  final bool biometricsEnabled;

  const SettingsState({
    this.themeMode = ThemeMode.light,
    this.locale,
    this.country = CountryConfig.defaultCountry,
    this.pushNotificationsEnabled = true,
    this.emailNotificationsEnabled = true,
    this.paymentRemindersEnabled = true,
    this.repairUpdatesEnabled = true,
    this.biometricsEnabled = false,
  });

  SettingsState copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    CountryConfig? country,
    bool? pushNotificationsEnabled,
    bool? emailNotificationsEnabled,
    bool? paymentRemindersEnabled,
    bool? repairUpdatesEnabled,
    bool? biometricsEnabled,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      country: country ?? this.country,
      pushNotificationsEnabled:
          pushNotificationsEnabled ?? this.pushNotificationsEnabled,
      emailNotificationsEnabled:
          emailNotificationsEnabled ?? this.emailNotificationsEnabled,
      paymentRemindersEnabled:
          paymentRemindersEnabled ?? this.paymentRemindersEnabled,
      repairUpdatesEnabled:
          repairUpdatesEnabled ?? this.repairUpdatesEnabled,
      biometricsEnabled: biometricsEnabled ?? this.biometricsEnabled,
    );
  }

  @override
  List<Object?> get props => [
        themeMode,
        locale,
        country,
        pushNotificationsEnabled,
        emailNotificationsEnabled,
        paymentRemindersEnabled,
        repairUpdatesEnabled,
        biometricsEnabled,
      ];
}

// Bloc
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  static const String _keyCountryCode = 'selected_country_code';
  static const String _keyIsDark = 'isDark';
  static const String _keyPushNotif = 'push_notif_enabled';
  static const String _keyEmailNotif = 'email_notif_enabled';
  static const String _keyPaymentReminders = 'payment_reminders_enabled';
  static const String _keyRepairUpdates = 'repair_updates_enabled';
  static const String _keyBiometrics = 'biometrics_enabled';

  SettingsBloc() : super(const SettingsState()) {
    on<SettingsLoad>(_onLoad);
    on<SettingsThemeChanged>(_onThemeChanged);
    on<SettingsLanguageChanged>(_onLanguageChanged);
    on<SettingsCountryChanged>(_onCountryChanged);
    on<SettingsNotificationToggle>(_onNotificationToggle);
    on<SettingsBiometricsToggle>(_onBiometricsToggle);
    // Load saved settings on initialization
    add(SettingsLoad());
  }

  Future<void> _onLoad(SettingsLoad event, Emitter<SettingsState> emit) async {
    final savedLocaleCode = await LocaleHelper.getLocale();
    final locale = savedLocaleCode != null ? Locale(savedLocaleCode) : null;

    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool(_keyIsDark) ?? false;
    final cachedCountryCode = prefs.getString(_keyCountryCode) ?? 'AE';
    final country = CountryConfig.fromCode(cachedCountryCode);

    final pushNotif = prefs.getBool(_keyPushNotif) ?? true;
    final emailNotif = prefs.getBool(_keyEmailNotif) ?? true;
    final paymentReminders = prefs.getBool(_keyPaymentReminders) ?? true;
    final repairUpdates = prefs.getBool(_keyRepairUpdates) ?? true;
    final biometrics = prefs.getBool(_keyBiometrics) ?? false;

    emit(state.copyWith(
      locale: locale,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      country: country,
      pushNotificationsEnabled: pushNotif,
      emailNotificationsEnabled: emailNotif,
      paymentRemindersEnabled: paymentReminders,
      repairUpdatesEnabled: repairUpdates,
      biometricsEnabled: biometrics,
    ));
  }

  Future<void> _onThemeChanged(
      SettingsThemeChanged event, Emitter<SettingsState> emit) async {
    emit(state.copyWith(themeMode: event.themeMode));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsDark, event.themeMode == ThemeMode.dark);
  }

  Future<void> _onLanguageChanged(
      SettingsLanguageChanged event, Emitter<SettingsState> emit) async {
    await LocaleHelper.setLocale(event.locale.languageCode);
    emit(state.copyWith(locale: event.locale));
  }

  Future<void> _onCountryChanged(
      SettingsCountryChanged event, Emitter<SettingsState> emit) async {
    emit(state.copyWith(country: event.country));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCountryCode, event.country.code);
  }

  Future<void> _onNotificationToggle(
      SettingsNotificationToggle event, Emitter<SettingsState> emit) async {
    final prefs = await SharedPreferences.getInstance();
    if (event.push != null) {
      await prefs.setBool(_keyPushNotif, event.push!);
    }
    if (event.email != null) {
      await prefs.setBool(_keyEmailNotif, event.email!);
    }
    if (event.paymentReminders != null) {
      await prefs.setBool(_keyPaymentReminders, event.paymentReminders!);
    }
    if (event.repairUpdates != null) {
      await prefs.setBool(_keyRepairUpdates, event.repairUpdates!);
    }

    emit(state.copyWith(
      pushNotificationsEnabled: event.push ?? state.pushNotificationsEnabled,
      emailNotificationsEnabled: event.email ?? state.emailNotificationsEnabled,
      paymentRemindersEnabled:
          event.paymentReminders ?? state.paymentRemindersEnabled,
      repairUpdatesEnabled: event.repairUpdates ?? state.repairUpdatesEnabled,
    ));
  }

  Future<void> _onBiometricsToggle(
      SettingsBiometricsToggle event, Emitter<SettingsState> emit) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBiometrics, event.enabled);
    emit(state.copyWith(biometricsEnabled: event.enabled));
  }
}
