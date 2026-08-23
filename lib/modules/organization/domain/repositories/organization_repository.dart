import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';

/// What the domain needs from the organization data, stated without reference
/// to JSON, HTTP or caching. The implementation may serve this from the network
/// or from local storage; callers only learn which from [DataSnapshot].
abstract class OrganizationRepository {
  Future<DataSnapshot<List<OrgMemberEntity>>> getMembers(String orgId);
}
