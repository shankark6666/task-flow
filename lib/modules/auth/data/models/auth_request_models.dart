import 'package:json_annotation/json_annotation.dart';

part 'auth_request_models.g.dart';

/// Request bodies are modelled too, even though no socket is involved. It keeps
/// the call sites honest about what an endpoint accepts, and the day these
/// travel over HTTP nothing about them has to change.
@JsonSerializable(fieldRename: FieldRename.snake, createFactory: false)
class LoginRequest {
  final String email;
  final String password;

  const LoginRequest({required this.email, required this.password});

  Map<String, dynamic> toJson() => _$LoginRequestToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake, createFactory: false)
class RegisterRequest {
  final String name;
  final String email;
  final String password;

  const RegisterRequest({
    required this.name,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() => _$RegisterRequestToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake, createFactory: false)
class RefreshTokenRequest {
  final String refreshToken;

  const RefreshTokenRequest({required this.refreshToken});

  Map<String, dynamic> toJson() => _$RefreshTokenRequestToJson(this);
}
