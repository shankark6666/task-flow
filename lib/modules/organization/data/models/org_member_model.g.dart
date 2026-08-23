// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'org_member_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrgMemberModel _$OrgMemberModelFromJson(Map<String, dynamic> json) =>
    OrgMemberModel(
      orgId: json['org_id'] as String,
      role: json['role'] as String,
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$OrgMemberModelToJson(OrgMemberModel instance) =>
    <String, dynamic>{
      'org_id': instance.orgId,
      'role': instance.role,
      'user': instance.user,
    };
