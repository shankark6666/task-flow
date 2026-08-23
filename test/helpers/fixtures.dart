import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';
import 'package:task_flow/modules/organization/domain/entities/user_entity.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';

/// Entity builders with sensible defaults, so a test only states the fields it
/// actually cares about.
UserEntity buildUser({
  String id = 'user_002',
  String name = 'Marcus Lee',
  String email = 'marcus.member@nimbusdigital.test',
}) =>
    UserEntity(id: id, name: name, email: email);

OrgMemberEntity buildMember({
  String orgId = 'org_a1b2c3',
  UserEntity? user,
  OrgRole role = OrgRole.member,
}) =>
    OrgMemberEntity(orgId: orgId, user: user ?? buildUser(), role: role);

ProjectEntity buildProject({
  String id = 'proj_1001',
  String orgId = 'org_a1b2c3',
  String name = 'Website Relaunch',
  String description = 'Rebuild the marketing site',
  int taskCount = 6,
  ProjectStatus status = ProjectStatus.active,
  DateTime? createdAt,
}) =>
    ProjectEntity(
      id: id,
      orgId: orgId,
      name: name,
      description: description,
      taskCount: taskCount,
      status: status,
      createdAt: createdAt ?? DateTime(2025, 12),
    );

TaskEntity buildTask({
  String id = 'task_2002',
  String projectId = 'proj_1001',
  String title = 'Build responsive nav component',
  String description = 'Header navigation with a mobile drawer',
  TaskStatus status = TaskStatus.todo,
  TaskPriority priority = TaskPriority.medium,
  String? assigneeId,
  DateTime? dueDate,
  DateTime? createdAt,
}) =>
    TaskEntity(
      id: id,
      projectId: projectId,
      title: title,
      description: description,
      status: status,
      priority: priority,
      assigneeId: assigneeId,
      dueDate: dueDate,
      createdAt: createdAt ?? DateTime(2025, 12, 5),
    );
