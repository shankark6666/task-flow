/// The verbs the data sources use. Mirrors HTTP so the call sites read the same
/// whether they hit the mock backend or a real one.
enum HttpMethod { get, post, put, patch, delete }

/// A request as the data layer describes it — path, query, body, headers.
///
/// Data sources build these; the client decides how they travel. Today that
/// means an in-memory router; tomorrow it could mean Dio. Neither the data
/// sources nor anything above them would change.
class ApiRequest {
  final HttpMethod method;
  final String path;
  final Map<String, String> query;
  final Object? body;
  final Map<String, String> headers;

  const ApiRequest({
    required this.method,
    required this.path,
    this.query = const {},
    this.body,
    this.headers = const {},
  });

  ApiRequest copyWith({
    Map<String, String>? headers,
    Object? body,
  }) =>
      ApiRequest(
        method: method,
        path: path,
        query: query,
        body: body ?? this.body,
        headers: headers ?? this.headers,
      );

  @override
  String toString() => '${method.name.toUpperCase()} $path';
}

/// A decoded response. [data] is whatever `jsonDecode` would have produced.
class ApiResponse {
  final int statusCode;
  final Object? data;

  const ApiResponse({this.statusCode = 200, this.data});

  Map<String, dynamic> get asMap => (data as Map).cast<String, dynamic>();

  List<Map<String, dynamic>> get asList => (data as List)
      .map((e) => (e as Map).cast<String, dynamic>())
      .toList(growable: false);
}
