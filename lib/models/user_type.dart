enum UserType {
  employer,
  labourer,
  admin, // 👈 NEW
}

extension UserTypeExtension on UserType {
  String get displayName {
    switch (this) {
      case UserType.employer:
        return 'Employer';
      case UserType.labourer:
        return 'Labourer';
      case UserType.admin:
        return 'Admin';
    }
  }
}
