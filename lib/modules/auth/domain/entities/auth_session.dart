import 'package:equatable/equatable.dart';
import 'package:task_flow/modules/organization/domain/entities/organization_entity.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';
import 'package:task_flow/modules/organization/domain/entities/user_entity.dart';

/// Who is signed in, which organization they are acting inside, and what they
/// are allowed to do.
///
/// Note what is absent: no tokens. Those live in secure storage and are read
/// only by the interceptor. Nothing in the presentation layer can accidentally
/// render or log one.
class AuthSession extends Equatable {
  final UserEntity user;
  final OrganizationEntity organization;
  final OrgRole role;

  const AuthSession({
    required this.user,
    required this.organization,
    required this.role,
  });

  String get userId => user.id;
  String get orgId => organization.id;
  bool get isAdmin => role.isAdmin;

  @override
  List<Object?> get props => [user, organization, role];
}
