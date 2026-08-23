import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';
import 'package:task_flow/modules/organization/domain/repositories/organization_repository.dart';

/// The members of the current organization — the pool a task can be assigned
/// from. Scoping is the backend's job; this is the read.
class GetOrgMembersUseCase {
  final OrganizationRepository _repository;

  GetOrgMembersUseCase(this._repository);

  Future<DataSnapshot<List<OrgMemberEntity>>> call(String orgId) =>
      _repository.getMembers(orgId);
}
