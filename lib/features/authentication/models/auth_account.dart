enum AuthRole { guest, customer, admin, unresolved }

class AuthAccount {
  const AuthAccount({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.emailVerified,
    required this.role,
  });

  final String uid;
  final String email;
  final String displayName;
  final bool emailVerified;
  final AuthRole role;

  bool get canAccessAdmin => role == AuthRole.admin && emailVerified;
}

class RegistrationOutcome {
  const RegistrationOutcome({
    required this.verificationEmailSent,
    this.displayNameSaved = true,
  });

  final bool verificationEmailSent;
  final bool displayNameSaved;
}

class AuthOperationException implements Exception {
  const AuthOperationException(this.message);
  final String message;

  @override
  String toString() => message;
}
