import 'package:json_annotation/json_annotation.dart';
import 'package:task_flow/modules/tasks/domain/entities/comment_entity.dart';

part 'comment_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class CommentModel {
  final String id;
  final String taskId;
  final String authorId;
  final String body;
  final DateTime createdAt;

  const CommentModel({
    required this.id,
    required this.taskId,
    required this.authorId,
    required this.body,
    required this.createdAt,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) =>
      _$CommentModelFromJson(json);

  Map<String, dynamic> toJson() => _$CommentModelToJson(this);

  CommentEntity toEntity() => CommentEntity(
        id: id,
        taskId: taskId,
        authorId: authorId,
        body: body,
        createdAt: createdAt,
      );
}
