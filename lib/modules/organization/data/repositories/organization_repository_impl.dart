import 'package:task_flow/core/cache/local_cache_service.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/organization/data/models/org_member_model.dart';
import 'package:task_flow/modules/organization/data/sources/remote/organization_api.dart';
import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';
import 'package:task_flow/modules/organization/domain/repositories/organization_repository.dart';

class OrganizationRepositoryImpl implements OrganizationRepository {
  final OrganizationRemoteDataSource _remote;
  final LocalCacheService _cache;

  OrganizationRepositoryImpl(this._remote, this._cache);

  @override
  Future<DataSnapshot<List<OrgMemberEntity>>> getMembers(String orgId) async {
    final cacheKey = LocalCacheService.members(orgId);
    try {
      final members = await _remote.fetchMembers(orgId);
      await _cache.write(cacheKey, members.map((m) => m.toJson()).toList());
      return DataSnapshot.fresh(
        members.map((m) => m.toEntity()).toList(),
      );
    } on NetworkException {
      // Offline is not an error if we can answer from the last good response.
      final entry = _cache.read(cacheKey);
      if (entry == null) rethrow;
      final rows = (entry.payload as List).cast<Map<String, dynamic>>();
      return DataSnapshot(
        data: rows.map(OrgMemberModel.fromJson).map((m) => m.toEntity()).toList(),
        isFromCache: true,
        cachedAt: entry.cachedAt,
      );
    }
  }
}
