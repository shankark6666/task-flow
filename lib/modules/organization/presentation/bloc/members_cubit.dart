import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/error/error_presenter.dart';
import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';
import 'package:task_flow/modules/organization/domain/entities/user_entity.dart';
import 'package:task_flow/modules/organization/domain/usecases/organization_usecases.dart';

class MembersState extends Equatable {
  final bool isLoading;
  final List<OrgMemberEntity> members;
  final String? error;
  final bool isFromCache;

  const MembersState({
    this.isLoading = false,
    this.members = const [],
    this.error,
    this.isFromCache = false,
  });

  /// Lookup by user id — every task row needs the assignee's name and avatar,
  /// and doing that with a list scan per row would be quadratic for no reason.
  Map<String, UserEntity> get usersById => {
        for (final member in members) member.user.id: member.user,
      };

  UserEntity? userFor(String? userId) =>
      userId == null ? null : usersById[userId];

  @override
  List<Object?> get props => [isLoading, members, error, isFromCache];
}

/// The organization's people, loaded once per screen that needs them: the task
/// list's assignee filter, the assignment sheet, the task form.
class MembersCubit extends Cubit<MembersState> {
  final GetOrgMembersUseCase _getMembers;

  MembersCubit(this._getMembers) : super(const MembersState());

  Future<void> load(String orgId) async {
    emit(const MembersState(isLoading: true));
    try {
      final snapshot = await _getMembers(orgId);
      emit(MembersState(
        members: snapshot.data,
        isFromCache: snapshot.isFromCache,
      ));
    } catch (error) {
      emit(MembersState(
        error: ErrorPresenter.message(toApiException(error)),
      ));
    }
  }
}
