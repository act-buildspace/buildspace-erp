/// Access levels. `pending` users can only see the waiting screen.
enum Role {
  pending,
  member,
  lead,
  admin;

  static Role parse(Object? raw) {
    for (final r in Role.values) {
      if (r.name == raw) return r;
    }
    return Role.pending;
  }

  String get label => switch (this) {
    Role.pending => 'Pending',
    Role.member => 'Member',
    Role.lead => 'Project lead',
    Role.admin => 'Admin',
  };

  bool get isApproved => this != Role.pending;
  bool get isAdmin => this == Role.admin;
  bool get canManageProjects => this == Role.lead || this == Role.admin;
}

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.photoUrl,
    this.active = true,
  });

  final String uid;
  final String email;
  final String name;
  final String? photoUrl;
  final Role role;
  final bool active;

  /// A deactivated user is treated as pending, whatever role is stored.
  Role get effectiveRole => active ? role : Role.pending;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
