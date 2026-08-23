/// A user's authority inside an organization.
///
/// The wire values match the fixture's `org_members.role`. Everything the role
/// is allowed to do is expressed here, so a screen never checks a raw string
/// and no permission rule is spelled twice.
enum OrgRole {
  orgAdmin('org_admin', 'Admin'),
  member('member', 'Member');

  final String wireValue;
  final String label;

  const OrgRole(this.wireValue, this.label);

  static OrgRole fromWire(String? value) => OrgRole.values.firstWhere(
        (role) => role.wireValue == value,
        orElse: () => OrgRole.member,
      );

  bool get isAdmin => this == OrgRole.orgAdmin;

  /// Deleting a project throws away everyone's tasks with it — admin only.
  bool get canDeleteProject => isAdmin;

  /// Adding, removing or re-roling members is an admin action.
  bool get canManageMembers => isAdmin;
}
