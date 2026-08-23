import 'package:json_annotation/json_annotation.dart';
import 'package:task_flow/modules/organization/domain/entities/organization_entity.dart';

part 'organization_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class OrganizationModel {
  final String id;
  final String name;
  final DateTime createdAt;

  const OrganizationModel({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  factory OrganizationModel.fromJson(Map<String, dynamic> json) =>
      _$OrganizationModelFromJson(json);

  Map<String, dynamic> toJson() => _$OrganizationModelToJson(this);

  OrganizationEntity toEntity() => OrganizationEntity(
        id: id,
        name: name,
        createdAt: createdAt,
      );
}
