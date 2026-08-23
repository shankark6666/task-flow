import 'package:equatable/equatable.dart';

enum ProjectStatus {
  active('active', 'Active'),
  archived('archived', 'Archived');

  final String wireValue;
  final String label;

  const ProjectStatus(this.wireValue, this.label);

  static ProjectStatus fromWire(String? value) => ProjectStatus.values
      .firstWhere((s) => s.wireValue == value, orElse: () => ProjectStatus.active);
}

class ProjectEntity extends Equatable {
  final String id;
  final String orgId;
  final String name;
  final String description;

  /// Reported by the backend rather than derived on the client — a project list
  /// should not have to load every task to show a count.
  final int taskCount;
  final ProjectStatus status;
  final DateTime createdAt;

  const ProjectEntity({
    required this.id,
    required this.orgId,
    required this.name,
    required this.description,
    required this.taskCount,
    required this.status,
    required this.createdAt,
  });

  @override
  List<Object?> get props =>
      [id, orgId, name, description, taskCount, status, createdAt];
}
