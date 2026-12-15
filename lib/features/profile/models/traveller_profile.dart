class TravellerProfile {
  const TravellerProfile({
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.homeCountry,
    required this.introduction,
    this.nationality = '',
    this.language = 'English',
  });

  final String fullName;
  final String email;
  final String phoneNumber;
  final String homeCountry;
  final String introduction;
  final String nationality, language;

  bool get hasValidRequiredFields {
    final name = fullName.trim();
    final email = emailAddress;
    return name.length >= 2 &&
        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
  }

  String get emailAddress => email.trim();

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  Map<String, Object?> toJson() => {
    'nationality': nationality,
    'language': language,
    'fullName': fullName,
    'email': email,
    'phoneNumber': phoneNumber,
    'homeCountry': homeCountry,
    'introduction': introduction,
  };

  factory TravellerProfile.fromJson(Map<String, Object?> json) =>
      TravellerProfile(
        nationality: _readString(json, 'nationality'),
        language: json.containsKey('language')
            ? _readString(json, 'language')
            : 'English',
        fullName: _readString(json, 'fullName'),
        email: _readString(json, 'email'),
        phoneNumber: _readString(json, 'phoneNumber'),
        homeCountry: _readString(json, 'homeCountry'),
        introduction: _readString(json, 'introduction'),
      );
}

String _readString(Map<String, Object?> json, String key) =>
    (json[key] is String ? json[key] as String : '').trim();
