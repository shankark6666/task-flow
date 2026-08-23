import 'package:json_annotation/json_annotation.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/organization/data/models/organization_model.dart';
import 'package:task_flow/modules/organization/data/models/user_model.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';

part 'auth_response_model.g.dart';

/// The token half of an auth response. Split out because `/auth/refresh`
/// returns only this, while `/auth/login` returns this plus an identity.
@JsonSerializable(fieldRename: FieldRename.snake)
class TokenPairModel {
  final String accessToken;
  final String refreshToken;
  final int accessTokenExpiresInSeconds;
  final int refreshTokenExpiresInSeconds;

  const TokenPairModel({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresInSeconds,
    required this.refreshTokenExpiresInSeconds,
  });

  factory TokenPairModel.fromJson(Map<String, dynamic> json) =>
      _$TokenPairModelFromJson(json);

  Map<String, dynamic> toJson() => _$TokenPairModelToJson(this);

  DateTime get accessTokenExpiresAt =>
      DateTime.now().add(Duration(seconds: accessTokenExpiresInSeconds));

  DateTime get refreshTokenExpiresAt =>
      DateTime.now().add(Duration(seconds: refreshTokenExpiresInSeconds));
}

/// Everything `/auth/login` and `/auth/register` return.
@JsonSerializable(fieldRename: FieldRename.snake)
class AuthResponseModel {
  final String accessToken;
  final String refreshToken;
  final int accessTokenExpiresInSeconds;
  final int refreshTokenExpiresInSeconds;
  final UserModel user;
  final OrganizationModel organization;
  final String role;

  const AuthResponseModel({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresInSeconds,
    required this.refreshTokenExpiresInSeconds,
    required this.user,
    required this.organization,
    required this.role,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) =>
      _$AuthResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$AuthResponseModelToJson(this);

  TokenPairModel get tokens => TokenPairModel(
        accessToken: accessToken,
        refreshToken: refreshToken,
        accessTokenExpiresInSeconds: accessTokenExpiresInSeconds,
        refreshTokenExpiresInSeconds: refreshTokenExpiresInSeconds,
      );

  AuthSession toSession() => AuthSession(
        user: user.toEntity(),
        organization: organization.toEntity(),
        role: OrgRole.fromWire(role),
      );
}

/// The identity cached in secure storage so a returning user lands on their
/// dashboard without a round trip.
@JsonSerializable(fieldRename: FieldRename.snake)
class SessionIdentityModel {
  final UserModel user;
  final OrganizationModel organization;
  final String role;

  const SessionIdentityModel({
    required this.user,
    required this.organization,
    required this.role,
  });

  factory SessionIdentityModel.fromJson(Map<String, dynamic> json) =>
      _$SessionIdentityModelFromJson(json);

  Map<String, dynamic> toJson() => _$SessionIdentityModelToJson(this);

  AuthSession toSession() => AuthSession(
        user: user.toEntity(),
        organization: organization.toEntity(),
        role: OrgRole.fromWire(role),
      );
}
