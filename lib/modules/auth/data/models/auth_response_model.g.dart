// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_response_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TokenPairModel _$TokenPairModelFromJson(Map<String, dynamic> json) =>
    TokenPairModel(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      accessTokenExpiresInSeconds:
          (json['access_token_expires_in_seconds'] as num).toInt(),
      refreshTokenExpiresInSeconds:
          (json['refresh_token_expires_in_seconds'] as num).toInt(),
    );

Map<String, dynamic> _$TokenPairModelToJson(TokenPairModel instance) =>
    <String, dynamic>{
      'access_token': instance.accessToken,
      'refresh_token': instance.refreshToken,
      'access_token_expires_in_seconds': instance.accessTokenExpiresInSeconds,
      'refresh_token_expires_in_seconds': instance.refreshTokenExpiresInSeconds,
    };

AuthResponseModel _$AuthResponseModelFromJson(Map<String, dynamic> json) =>
    AuthResponseModel(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      accessTokenExpiresInSeconds:
          (json['access_token_expires_in_seconds'] as num).toInt(),
      refreshTokenExpiresInSeconds:
          (json['refresh_token_expires_in_seconds'] as num).toInt(),
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
      organization: OrganizationModel.fromJson(
        json['organization'] as Map<String, dynamic>,
      ),
      role: json['role'] as String,
    );

Map<String, dynamic> _$AuthResponseModelToJson(AuthResponseModel instance) =>
    <String, dynamic>{
      'access_token': instance.accessToken,
      'refresh_token': instance.refreshToken,
      'access_token_expires_in_seconds': instance.accessTokenExpiresInSeconds,
      'refresh_token_expires_in_seconds': instance.refreshTokenExpiresInSeconds,
      'user': instance.user,
      'organization': instance.organization,
      'role': instance.role,
    };

SessionIdentityModel _$SessionIdentityModelFromJson(
  Map<String, dynamic> json,
) => SessionIdentityModel(
  user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
  organization: OrganizationModel.fromJson(
    json['organization'] as Map<String, dynamic>,
  ),
  role: json['role'] as String,
);

Map<String, dynamic> _$SessionIdentityModelToJson(
  SessionIdentityModel instance,
) => <String, dynamic>{
  'user': instance.user,
  'organization': instance.organization,
  'role': instance.role,
};
