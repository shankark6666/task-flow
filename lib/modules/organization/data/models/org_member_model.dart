import 'package:json_annotation/json_annotation.dart';
import 'package:task_flow/modules/organization/data/models/user_model.dart';
import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';

part 'org_member_model.g.dart';

/// The joined shape the members endpoint returns: the membership row with its
/// user inlined, so a member list is one call rather than N+1.
@JsonSerializable(fieldRename: FieldRename.snake)
class OrgMemberModel {
  final String orgId;
  final String role;
  final UserModel user;

  const OrgMemberModel({
    required this.orgId,
    required this.role,
    required this.user,
  });

  factory OrgMemberModel.fromJson(Map<String, dynamic> json) =>
      _$OrgMemberModelFromJson(json);

  Map<String, dynamic> toJson() => _$OrgMemberModelToJson(this);

  OrgMemberEntity toEntity() => OrgMemberEntity(
        orgId: orgId,
        user: user.toEntity(),
        role: OrgRole.fromWire(role),
      );
}
