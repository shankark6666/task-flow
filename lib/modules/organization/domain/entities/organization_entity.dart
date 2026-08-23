import 'package:equatable/equatable.dart';

class OrganizationEntity extends Equatable {
  final String id;
  final String name;
  final DateTime createdAt;

  const OrganizationEntity({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, name, createdAt];
}
