/// The four AFRIQ account types.
///
/// Authentication is deliberately the last slice to be built, so nothing
/// enforces these yet â€” [UserRole] exists now so that every feature written
/// before auth already reasons in terms of roles instead of being retrofitted
/// later. Until auth lands the app runs as [UserRole.student].
enum UserRole {
  /// Full control, including creating and demoting admins.
  superAdmin('super_admin', 'Super admin'),

  /// Curates the past-questions bank and official content.
  admin('admin', 'Admin'),

  /// Studies: owns notebooks, sources and generated material.
  student('student', 'Student'),

  /// Read-only visibility into a linked student's progress.
  parent('parent', 'Parent');

  const UserRole(this.wireName, this.label);

  /// Stable identifier persisted locally and, later, in Supabase.
  /// Never persist [Enum.name] directly â€” renaming a Dart enum value would
  /// silently invalidate stored rows.
  final String wireName;

  /// Human-readable name for UI.
  final String label;

  static UserRole fromWire(String value) => UserRole.values.firstWhere(
        (r) => r.wireName == value,
        orElse: () => UserRole.student,
      );

  /// Can this role publish official past questions and answers?
  bool get canManageContent => this == admin || this == superAdmin;

  /// Can this role manage other accounts?
  bool get canManageUsers => this == superAdmin;

  /// Does this role study â€” i.e. own notebooks and generated material?
  bool get studies => this == student;

  /// Does this role only observe someone else's progress?
  bool get isObserver => this == parent;
}
