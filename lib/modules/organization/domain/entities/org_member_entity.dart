import 'package:equatable/equatable.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';
import 'package:task_flow/modules/organization/domain/entities/user_entity.dart';

/// A user together with the role they hold in one organization.
class OrgMemberEntity extends Equatable {
  final String orgId;
  final UserEntity user;
  final OrgRole role;

  const OrgMemberEntity({
    required this.orgId,
    required this.user,
    required this.role,
  });

  String get id => user.id;

  @override
  List<Object?> get props => [orgId, user, role];
}
