import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/network/api_request.dart';
import 'package:task_flow/core/network/api_routes.dart';
import 'package:task_flow/modules/organization/data/models/org_member_model.dart';

/// The organization endpoints, in the shape a Retrofit interface would take.
///
/// It knows paths, verbs and payload types — nothing else. Swapping the mock
/// client for a Dio-backed one changes the client, never this file.
abstract class OrganizationRemoteDataSource {
  Future<List<OrgMemberModel>> fetchMembers(String orgId);
}

class OrganizationApi implements OrganizationRemoteDataSource {
  final ApiClient _client;

  OrganizationApi(this._client);

  @override
  Future<List<OrgMemberModel>> fetchMembers(String orgId) async {
    final response = await _client.send(
      ApiRequest(method: HttpMethod.get, path: ApiRoutes.orgMembers(orgId)),
    );
    return response.asList.map(OrgMemberModel.fromJson).toList();
  }
}
