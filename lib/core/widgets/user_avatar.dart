import 'package:flutter/material.dart';
import 'package:task_flow/modules/organization/domain/entities/user_entity.dart';

/// Initials by default; the remote image only if one is available and loads.
///
/// The fixture points at an external avatar service, which is exactly the sort
/// of thing that is unreachable in a demo or a test — so initials are the
/// baseline and the image is the enhancement, never the other way round.
class UserAvatar extends StatelessWidget {
  final UserEntity? user;
  final double size;

  const UserAvatar({super.key, required this.user, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final person = user;

    if (person == null) {
      return Container(
        height: size,
        width: size,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          shape: BoxShape.circle,
          border: Border.all(color: theme.colorScheme.outline),
        ),
        child: Icon(
          Icons.person_outline_rounded,
          size: size * 0.5,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    return Container(
      height: size,
      width: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Text(
              person.initials,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
                fontSize: size * 0.36,
              ),
            ),
          ),
          if (person.avatarUrl != null)
            Image.network(
              person.avatarUrl!,
              fit: BoxFit.cover,
              // No error widget: the initials underneath are the fallback.
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }
}

/// Overlapping avatars for a member list preview.
class AvatarStack extends StatelessWidget {
  final List<UserEntity> users;
  final int max;
  final double size;

  const AvatarStack({
    super.key,
    required this.users,
    this.max = 4,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = users.take(max).toList();
    final overflow = users.length - shown.length;

    return SizedBox(
      height: size,
      width: shown.isEmpty
          ? 0
          : size + (shown.length - 1) * (size * 0.65) + (overflow > 0 ? size * 0.65 : 0),
      child: Stack(
        children: [
          for (var index = 0; index < shown.length; index++)
            Positioned(
              left: index * (size * 0.65),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colorScheme.surface, width: 2),
                ),
                child: UserAvatar(user: shown[index], size: size),
              ),
            ),
          if (overflow > 0)
            Positioned(
              left: shown.length * (size * 0.65),
              child: Container(
                height: size,
                width: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colorScheme.surface, width: 2),
                ),
                child: Text(
                  '+$overflow',
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
