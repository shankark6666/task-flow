import 'package:json_annotation/json_annotation.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';

part 'project_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class ProjectModel {
  final String id;
  final String orgId;
  final String name;
  final String description;
  final int taskCount;
  final String status;
  final DateTime createdAt;

  const ProjectModel({
    required this.id,
    required this.orgId,
    required this.name,
    required this.description,
    required this.taskCount,
    required this.status,
    required this.createdAt,
  });

  factory ProjectModel.fromJson(Map<String, dynamic> json) =>
      _$ProjectModelFromJson(json);

  Map<String, dynamic> toJson() => _$ProjectModelToJson(this);

  ProjectEntity toEntity() => ProjectEntity(
        id: id,
        orgId: orgId,
        name: name,
        description: description,
        taskCount: taskCount,
        status: ProjectStatus.fromWire(status),
        createdAt: createdAt,
      );
}

@JsonSerializable(fieldRename: FieldRename.snake, createFactory: false)
class SaveProjectRequest {
  final String name;
  final String description;

  const SaveProjectRequest({required this.name, required this.description});

  Map<String, dynamic> toJson() => _$SaveProjectRequestToJson(this);
}
