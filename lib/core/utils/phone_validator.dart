/// Country Phone Validation & Normalization Module for StudioPass Flutter App
/// Single source of truth matching Backend and Dashboard rules.

class CountryPhoneRule {
  final String iso;
  final String name;
  final String dialCode; // e.g. "+880"
  final String dialDigits; // e.g. "880"
  final int expectedLength; // e.g. 10
  final RegExp regex;
  final String example;
  final String formatDescription;

  const CountryPhoneRule({
    required this.iso,
    required this.name,
    required this.dialCode,
    required this.dialDigits,
    required this.expectedLength,
    required this.regex,
    required this.example,
    required this.formatDescription,
  });
}

class PhoneValidationResult {
  final bool isValid;
  final String? cleanNational; // e.g. "1712345678"
  final String? fullPhone; // e.g. "+8801712345678"
  final String? countryIso;
  final String? dialCode;
  final String? error;

  const PhoneValidationResult({
    required this.isValid,
    this.cleanNational,
    this.fullPhone,
    this.countryIso,
    this.dialCode,
    this.error,
  });
}

class PhoneValidator {
  static final Map<String, CountryPhoneRule> countryPhoneRules = {
    'BD': CountryPhoneRule(
      iso: 'BD',
      name: 'Bangladesh',
      dialCode: '+880',
      dialDigits: '880',
      expectedLength: 10,
      regex: RegExp(r'^1[3-9]\d{8}$'),
      example: '01712345678',
      formatDescription: '10 digits starting with 1 (e.g. 017... or 17...)',
    ),
    'KE': CountryPhoneRule(
      iso: 'KE',
      name: 'Kenya',
      dialCode: '+254',
      dialDigits: '254',
      expectedLength: 9,
      regex: RegExp(r'^[17]\d{8}$'),
      example: '0712345678',
      formatDescription: '9 digits starting with 7 or 1 (e.g. 07... or 7...)',
    ),
    'UG': CountryPhoneRule(
      iso: 'UG',
      name: 'Uganda',
      dialCode: '+256',
      dialDigits: '256',
      expectedLength: 9,
      regex: RegExp(r'^7\d{8}$'),
      example: '0771234567',
      formatDescription: '9 digits starting with 7 (e.g. 07... or 7...)',
    ),
    'NG': CountryPhoneRule(
      iso: 'NG',
      name: 'Nigeria',
      dialCode: '+234',
      dialDigits: '234',
      expectedLength: 10,
      regex: RegExp(r'^[789]\d{9}$'),
      example: '08012345678',
      formatDescription: '10 digits starting with 7, 8, or 9 (e.g. 080... or 80...)',
    ),
    'TZ': CountryPhoneRule(
      iso: 'TZ',
      name: 'Tanzania',
      dialCode: '+255',
      dialDigits: '255',
      expectedLength: 9,
      regex: RegExp(r'^[67]\d{8}$'),
      example: '0712345678',
      formatDescription: '9 digits starting with 6 or 7 (e.g. 07... or 7...)',
    ),
    'GH': CountryPhoneRule(
      iso: 'GH',
      name: 'Ghana',
      dialCode: '+233',
      dialDigits: '233',
      expectedLength: 9,
      regex: RegExp(r'^[25]\d{8}$'),
      example: '0241234567',
      formatDescription: '9 digits starting with 2 or 5 (e.g. 024... or 24...)',
    ),
    'IN': CountryPhoneRule(
      iso: 'IN',
      name: 'India',
      dialCode: '+91',
      dialDigits: '91',
      expectedLength: 10,
      regex: RegExp(r'^[6789]\d{9}$'),
      example: '09812345678',
      formatDescription: '10 digits starting with 6, 7, 8, or 9',
    ),
    'PK': CountryPhoneRule(
      iso: 'PK',
      name: 'Pakistan',
      dialCode: '+92',
      dialDigits: '92',
      expectedLength: 10,
      regex: RegExp(r'^3\d{9}$'),
      example: '03001234567',
      formatDescription: '10 digits starting with 3 (e.g. 030... or 30...)',
    ),
    'ZA': CountryPhoneRule(
      iso: 'ZA',
      name: 'South Africa',
      dialCode: '+27',
      dialDigits: '27',
      expectedLength: 9,
      regex: RegExp(r'^[678]\d{8}$'),
      example: '0721234567',
      formatDescription: '9 digits starting with 6, 7, or 8',
    ),
    'EG': CountryPhoneRule(
      iso: 'EG',
      name: 'Egypt',
      dialCode: '+20',
      dialDigits: '20',
      expectedLength: 10,
      regex: RegExp(r'^1[0125]\d{8}$'),
      example: '01012345678',
      formatDescription: '10 digits starting with 10, 11, 12, or 15',
    ),
    'US': CountryPhoneRule(
      iso: 'US',
      name: 'United States',
      dialCode: '+1',
      dialDigits: '1',
      expectedLength: 10,
      regex: RegExp(r'^[2-9]\d{9}$'),
      example: '2025550123',
      formatDescription: '10 digits (area code cannot start with 0 or 1)',
    ),
    'CA': CountryPhoneRule(
      iso: 'CA',
      name: 'Canada',
      dialCode: '+1',
      dialDigits: '1',
      expectedLength: 10,
      regex: RegExp(r'^[2-9]\d{9}$'),
      example: '4165550123',
      formatDescription: '10 digits (area code cannot start with 0 or 1)',
    ),
    'GB': CountryPhoneRule(
      iso: 'GB',
      name: 'United Kingdom',
      dialCode: '+44',
      dialDigits: '44',
      expectedLength: 10,
      regex: RegExp(r'^7\d{9}$'),
      example: '07911123456',
      formatDescription: '10 digits starting with 7',
    ),
  };

  /// Resolve country phone rule by ISO code first (preferred), with dial code fallback.
  static CountryPhoneRule? getRuleByIsoOrDialCode({
    String? iso,
    String? dialCode,
  }) {
    if (iso != null && iso.trim().isNotEmpty) {
      final upperIso = iso.trim().toUpperCase();
      if (countryPhoneRules.containsKey(upperIso)) {
        return countryPhoneRules[upperIso];
      }
    }
    if (dialCode != null && dialCode.trim().isNotEmpty) {
      final cleanDial = dialCode.replaceAll(RegExp(r'\D'), '');
      if (cleanDial.isNotEmpty) {
        for (final rule in countryPhoneRules.values) {
          if (rule.dialDigits == cleanDial) {
            return rule;
          }
        }
      }
    }
    return null;
  }

  /// Universal 4-step Phone Number Normalizer and Validator
  static PhoneValidationResult validatePhoneNumber(
    String rawInput, {
    String? iso,
    String? dialCode,
    String? countryName,
  }) {
    if (rawInput.trim().isEmpty) {
      return const PhoneValidationResult(
        isValid: false,
        error: 'Please enter your mobile number',
      );
    }

    // Step 1: Sanitize to digits only
    String cleanDigits = rawInput.replaceAll(RegExp(r'\D'), '');
    if (cleanDigits.isEmpty) {
      return const PhoneValidationResult(
        isValid: false,
        error: 'Please enter a valid phone number containing digits',
      );
    }

    final rule = getRuleByIsoOrDialCode(iso: iso, dialCode: dialCode);
    final dialDigits = rule != null
        ? rule.dialDigits
        : (dialCode != null ? dialCode.replaceAll(RegExp(r'\D'), '') : '');

    // Step 2: Strip accidental pasted dial code if present
    if (dialDigits.isNotEmpty && cleanDigits.startsWith(dialDigits)) {
      if (rule != null) {
        if (cleanDigits.length > rule.expectedLength) {
          cleanDigits = cleanDigits.substring(dialDigits.length);
        }
      } else {
        // Fallback: only strip dial code if remaining length is within valid E.164 range (7..15)
        final remainingLength = cleanDigits.length - dialDigits.length;
        if (remainingLength >= 7 && remainingLength <= 15) {
          cleanDigits = cleanDigits.substring(dialDigits.length);
        }
      }
    }

    // Step 3: Strip leading domestic trunk "0"
    if (cleanDigits.startsWith('0')) {
      cleanDigits = cleanDigits.substring(1);
    }

    // Step 4: Validate and format E.164
    if (rule != null) {
      if (cleanDigits.length != rule.expectedLength) {
        return PhoneValidationResult(
          isValid: false,
          error: 'Invalid phone number for ${rule.name}. Expected ${rule.formatDescription}.',
        );
      }
      if (!rule.regex.hasMatch(cleanDigits)) {
        return PhoneValidationResult(
          isValid: false,
          error: 'Invalid mobile prefix for ${rule.name}. Must be ${rule.formatDescription}.',
        );
      }
      final fullPhone = '+${rule.dialDigits}$cleanDigits';
      return PhoneValidationResult(
        isValid: true,
        cleanNational: cleanDigits,
        fullPhone: fullPhone,
        countryIso: rule.iso,
        dialCode: rule.dialCode,
      );
    }

    // Fallback (unlisted country) validation: ITU-T E.164 7-15 digits
    if (cleanDigits.length < 7 || cleanDigits.length > 15) {
      return const PhoneValidationResult(
        isValid: false,
        error: 'Phone number must be between 7 and 15 digits.',
      );
    }

    final fullPhone = dialDigits.isNotEmpty
        ? '+$dialDigits$cleanDigits'
        : '+$cleanDigits';

    return PhoneValidationResult(
      isValid: true,
      cleanNational: cleanDigits,
      fullPhone: fullPhone,
      dialCode: dialDigits.isNotEmpty ? '+$dialDigits' : null,
    );
  }
}
