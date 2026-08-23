import 'package:json_annotation/json_annotation.dart';
import 'package:task_flow/modules/organization/domain/entities/user_entity.dart';

part 'user_model.g.dart';

/// Wire shape of a row in `users`.
///
/// Models mirror the payload; entities are what the rest of the app reasons
/// about. Keeping them apart means a field rename on the server is a change to
/// one `fromJson` and nothing else.
@JsonSerializable(fieldRename: FieldRename.snake)
class UserModel {
  final String id;
  final String name;
  final String email;
  final String? avatarUrl;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);

  Map<String, dynamic> toJson() => _$UserModelToJson(this);

  UserEntity toEntity() => UserEntity(
        id: id,
        name: name,
        email: email,
        avatarUrl: avatarUrl,
      );
}
