import 'package:equatable/equatable.dart';

/// A one-shot message about something that just happened — "Project deleted",
/// "You do not have permission to do that".
///
/// It rides along on the list state rather than being its own state, because a
/// failed delete must not blank the list that is still perfectly good. The
/// [id] makes two identical messages distinct, so a second failure re-triggers
/// the listener instead of being swallowed by equality.
class ActionFeedback extends Equatable {
  final int id;
  final String message;
  final bool isError;

  const ActionFeedback({
    required this.id,
    required this.message,
    this.isError = false,
  });

  @override
  List<Object?> get props => [id, message, isError];
}
