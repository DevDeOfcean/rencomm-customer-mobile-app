import 'package:admin_mobile_app/l10n/app_localizations.dart';
// ignore: implementation_imports
import 'package:flutter/src/widgets/framework.dart';

class Validators {
  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return AppLocalizations.of(value as BuildContext)!.emailIsRequired;
    }
    if (!value.contains('@') || !value.contains('.')) {
      return AppLocalizations.of(value as BuildContext)!.enterValidEmail;
    }
    return null;
  }

  static String? required(String? value, {String? fieldName}) {
    if (value == null || value.isEmpty) {
      return '${fieldName ?? AppLocalizations.of(value as BuildContext)!.thisField} ${AppLocalizations.of(value as BuildContext)!.isRequired}';
    }
    return null;
  }

  static String? minLength(String? value, int minLength, {String? fieldName}) {
    if (value == null || value.length < minLength) {
      return '${fieldName ?? AppLocalizations.of(value as BuildContext)!.thisField} ${AppLocalizations.of(value as BuildContext)!.mustBeAtleast} $minLength ${AppLocalizations.of(value as BuildContext)!.characters}';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.isEmpty) {
      return AppLocalizations.of(value as BuildContext)!.phoneNumberIsRequired;
    }
    // Basic phone validation - adjust regex as needed
    final phoneRegex = RegExp(r'^[0-9]{10,}$');
    if (!phoneRegex.hasMatch(value.replaceAll(RegExp(r'[\s\-\(\)]'), ''))) {
      return AppLocalizations.of(value as BuildContext)!.enterValidPhoneNumber;
    }
    return null;
  }
}
