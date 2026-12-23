class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
    this.errorCode,
    this.errors,
    this.traceId,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object?) decodeData,
  ) {
    final success = json['success'] as bool;
    final errors = json['errors'] as Map<String, dynamic>?;
    return ApiResponse(
      success: success,
      message: json['message'] as String,
      data: success && json['data'] != null ? decodeData(json['data']) : null,
      errorCode: json['errorCode'] as String?,
      errors: errors?.map(
        (field, messages) =>
            MapEntry(field, List<String>.from(messages as List)),
      ),
      traceId: json['traceId'] as String?,
    );
  }

  final bool success;
  final String message;
  final T? data;
  final String? errorCode;
  final Map<String, List<String>>? errors;
  final String? traceId;
}
