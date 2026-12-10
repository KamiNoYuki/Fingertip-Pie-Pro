// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'network_request_record.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$NetworkPayload {

 NetworkPayloadType get type; String get content; bool get truncated; int get size;
/// Create a copy of NetworkPayload
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NetworkPayloadCopyWith<NetworkPayload> get copyWith => _$NetworkPayloadCopyWithImpl<NetworkPayload>(this as NetworkPayload, _$identity);

  /// Serializes this NetworkPayload to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as NetworkPayload;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NetworkPayload&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.content, _this.content) || other.content == _this.content)&&(identical(other.truncated, _this.truncated) || other.truncated == _this.truncated)&&(identical(other.size, _this.size) || other.size == _this.size));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as NetworkPayload;
  return Object.hash(runtimeType,_this.type,_this.content,_this.truncated,_this.size);
}



}

/// @nodoc
abstract mixin class $NetworkPayloadCopyWith<$Res>  {
  factory $NetworkPayloadCopyWith(NetworkPayload value, $Res Function(NetworkPayload) _then) = _$NetworkPayloadCopyWithImpl;
@useResult
$Res call({
 NetworkPayloadType type, String content, bool truncated, int size
});




}
/// @nodoc
class _$NetworkPayloadCopyWithImpl<$Res>
    implements $NetworkPayloadCopyWith<$Res> {
  _$NetworkPayloadCopyWithImpl(this._self, this._then);

  final NetworkPayload _self;
  final $Res Function(NetworkPayload) _then;

/// Create a copy of NetworkPayload
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = null,Object? content = null,Object? truncated = null,Object? size = null,}) {
  return _then(NetworkPayload(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as NetworkPayloadType,content: null == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String,truncated: null == truncated ? _self.truncated : truncated // ignore: cast_nullable_to_non_nullable
as bool,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [NetworkPayload].
extension NetworkPayloadPatterns on NetworkPayload {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NetworkPayload value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NetworkPayload() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NetworkPayload value)  $default,){
final _that = this;
switch (_that) {
case _NetworkPayload():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NetworkPayload value)?  $default,){
final _that = this;
switch (_that) {
case _NetworkPayload() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( NetworkPayloadType type,  String content,  bool truncated,  int size)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NetworkPayload() when $default != null:
return $default(_that.type,_that.content,_that.truncated,_that.size);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( NetworkPayloadType type,  String content,  bool truncated,  int size)  $default,) {final _that = this;
switch (_that) {
case _NetworkPayload():
return $default(_that.type,_that.content,_that.truncated,_that.size);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( NetworkPayloadType type,  String content,  bool truncated,  int size)?  $default,) {final _that = this;
switch (_that) {
case _NetworkPayload() when $default != null:
return $default(_that.type,_that.content,_that.truncated,_that.size);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NetworkPayload implements NetworkPayload {
  const _NetworkPayload({required this.type, this.content = '', this.truncated = false, this.size = 0});
  factory _NetworkPayload.fromJson(Map<String, dynamic> json) => _$NetworkPayloadFromJson(json);

@override final  NetworkPayloadType type;
@override@JsonKey() final  String content;
@override@JsonKey() final  bool truncated;
@override@JsonKey() final  int size;

/// Create a copy of NetworkPayload
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NetworkPayloadCopyWith<_NetworkPayload> get copyWith => __$NetworkPayloadCopyWithImpl<_NetworkPayload>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NetworkPayloadToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NetworkPayload&&(identical(other.type, type) || other.type == type)&&(identical(other.content, content) || other.content == content)&&(identical(other.truncated, truncated) || other.truncated == truncated)&&(identical(other.size, size) || other.size == size));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,content,truncated,size);
}



}

/// @nodoc
abstract mixin class _$NetworkPayloadCopyWith<$Res> implements $NetworkPayloadCopyWith<$Res> {
  factory _$NetworkPayloadCopyWith(_NetworkPayload value, $Res Function(_NetworkPayload) _then) = __$NetworkPayloadCopyWithImpl;
@override @useResult
$Res call({
 NetworkPayloadType type, String content, bool truncated, int size
});




}
/// @nodoc
class __$NetworkPayloadCopyWithImpl<$Res>
    implements _$NetworkPayloadCopyWith<$Res> {
  __$NetworkPayloadCopyWithImpl(this._self, this._then);

  final _NetworkPayload _self;
  final $Res Function(_NetworkPayload) _then;

/// Create a copy of NetworkPayload
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = null,Object? content = null,Object? truncated = null,Object? size = null,}) {
  return _then(_NetworkPayload(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as NetworkPayloadType,content: null == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String,truncated: null == truncated ? _self.truncated : truncated // ignore: cast_nullable_to_non_nullable
as bool,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$NetworkRequestRecord {

 String get id; String get method; String get url; String get host; String get path; Map<String, Object?> get queryParameters; Map<String, String> get requestHeaders; NetworkPayload get requestBody; Map<String, String> get responseHeaders; NetworkPayload get responseBody; NetworkRequestStatus get status; DateTime get startedAt; DateTime? get completedAt; int? get statusCode; bool get success; int get requestSize; int get responseSize; String? get error; String? get errorType; String? get contentType;
/// Create a copy of NetworkRequestRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NetworkRequestRecordCopyWith<NetworkRequestRecord> get copyWith => _$NetworkRequestRecordCopyWithImpl<NetworkRequestRecord>(this as NetworkRequestRecord, _$identity);

  /// Serializes this NetworkRequestRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as NetworkRequestRecord;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NetworkRequestRecord&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.method, _this.method) || other.method == _this.method)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.host, _this.host) || other.host == _this.host)&&(identical(other.path, _this.path) || other.path == _this.path)&&const DeepCollectionEquality().equals(other.queryParameters, _this.queryParameters)&&const DeepCollectionEquality().equals(other.requestHeaders, _this.requestHeaders)&&(identical(other.requestBody, _this.requestBody) || other.requestBody == _this.requestBody)&&const DeepCollectionEquality().equals(other.responseHeaders, _this.responseHeaders)&&(identical(other.responseBody, _this.responseBody) || other.responseBody == _this.responseBody)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt)&&(identical(other.statusCode, _this.statusCode) || other.statusCode == _this.statusCode)&&(identical(other.success, _this.success) || other.success == _this.success)&&(identical(other.requestSize, _this.requestSize) || other.requestSize == _this.requestSize)&&(identical(other.responseSize, _this.responseSize) || other.responseSize == _this.responseSize)&&(identical(other.error, _this.error) || other.error == _this.error)&&(identical(other.errorType, _this.errorType) || other.errorType == _this.errorType)&&(identical(other.contentType, _this.contentType) || other.contentType == _this.contentType));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as NetworkRequestRecord;
  return Object.hashAll([runtimeType,_this.id,_this.method,_this.url,_this.host,_this.path,const DeepCollectionEquality().hash(_this.queryParameters),const DeepCollectionEquality().hash(_this.requestHeaders),_this.requestBody,const DeepCollectionEquality().hash(_this.responseHeaders),_this.responseBody,_this.status,_this.startedAt,_this.completedAt,_this.statusCode,_this.success,_this.requestSize,_this.responseSize,_this.error,_this.errorType,_this.contentType]);
}



}

/// @nodoc
abstract mixin class $NetworkRequestRecordCopyWith<$Res>  {
  factory $NetworkRequestRecordCopyWith(NetworkRequestRecord value, $Res Function(NetworkRequestRecord) _then) = _$NetworkRequestRecordCopyWithImpl;
@useResult
$Res call({
 String id, String method, String url, String host, String path, Map<String, Object?> queryParameters, Map<String, String> requestHeaders, NetworkPayload requestBody, Map<String, String> responseHeaders, NetworkPayload responseBody, NetworkRequestStatus status, DateTime startedAt, DateTime? completedAt, int? statusCode, bool success, int requestSize, int responseSize, String? error, String? errorType, String? contentType
});


$NetworkPayloadCopyWith<$Res> get requestBody;$NetworkPayloadCopyWith<$Res> get responseBody;

}
/// @nodoc
class _$NetworkRequestRecordCopyWithImpl<$Res>
    implements $NetworkRequestRecordCopyWith<$Res> {
  _$NetworkRequestRecordCopyWithImpl(this._self, this._then);

  final NetworkRequestRecord _self;
  final $Res Function(NetworkRequestRecord) _then;

/// Create a copy of NetworkRequestRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? method = null,Object? url = null,Object? host = null,Object? path = null,Object? queryParameters = null,Object? requestHeaders = null,Object? requestBody = null,Object? responseHeaders = null,Object? responseBody = null,Object? status = null,Object? startedAt = null,Object? completedAt = freezed,Object? statusCode = freezed,Object? success = null,Object? requestSize = null,Object? responseSize = null,Object? error = freezed,Object? errorType = freezed,Object? contentType = freezed,}) {
  return _then(NetworkRequestRecord(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,queryParameters: null == queryParameters ? _self.queryParameters : queryParameters // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,requestHeaders: null == requestHeaders ? _self.requestHeaders : requestHeaders // ignore: cast_nullable_to_non_nullable
as Map<String, String>,requestBody: null == requestBody ? _self.requestBody : requestBody // ignore: cast_nullable_to_non_nullable
as NetworkPayload,responseHeaders: null == responseHeaders ? _self.responseHeaders : responseHeaders // ignore: cast_nullable_to_non_nullable
as Map<String, String>,responseBody: null == responseBody ? _self.responseBody : responseBody // ignore: cast_nullable_to_non_nullable
as NetworkPayload,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as NetworkRequestStatus,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,statusCode: freezed == statusCode ? _self.statusCode : statusCode // ignore: cast_nullable_to_non_nullable
as int?,success: null == success ? _self.success : success // ignore: cast_nullable_to_non_nullable
as bool,requestSize: null == requestSize ? _self.requestSize : requestSize // ignore: cast_nullable_to_non_nullable
as int,responseSize: null == responseSize ? _self.responseSize : responseSize // ignore: cast_nullable_to_non_nullable
as int,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,errorType: freezed == errorType ? _self.errorType : errorType // ignore: cast_nullable_to_non_nullable
as String?,contentType: freezed == contentType ? _self.contentType : contentType // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of NetworkRequestRecord
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NetworkPayloadCopyWith<$Res> get requestBody {
  
  return $NetworkPayloadCopyWith<$Res>(_self.requestBody, (value) {
    return _then(_self.copyWith(requestBody: value));
  });
}/// Create a copy of NetworkRequestRecord
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NetworkPayloadCopyWith<$Res> get responseBody {
  
  return $NetworkPayloadCopyWith<$Res>(_self.responseBody, (value) {
    return _then(_self.copyWith(responseBody: value));
  });
}
}


/// Adds pattern-matching-related methods to [NetworkRequestRecord].
extension NetworkRequestRecordPatterns on NetworkRequestRecord {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NetworkRequestRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NetworkRequestRecord() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NetworkRequestRecord value)  $default,){
final _that = this;
switch (_that) {
case _NetworkRequestRecord():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NetworkRequestRecord value)?  $default,){
final _that = this;
switch (_that) {
case _NetworkRequestRecord() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String method,  String url,  String host,  String path,  Map<String, Object?> queryParameters,  Map<String, String> requestHeaders,  NetworkPayload requestBody,  Map<String, String> responseHeaders,  NetworkPayload responseBody,  NetworkRequestStatus status,  DateTime startedAt,  DateTime? completedAt,  int? statusCode,  bool success,  int requestSize,  int responseSize,  String? error,  String? errorType,  String? contentType)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NetworkRequestRecord() when $default != null:
return $default(_that.id,_that.method,_that.url,_that.host,_that.path,_that.queryParameters,_that.requestHeaders,_that.requestBody,_that.responseHeaders,_that.responseBody,_that.status,_that.startedAt,_that.completedAt,_that.statusCode,_that.success,_that.requestSize,_that.responseSize,_that.error,_that.errorType,_that.contentType);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String method,  String url,  String host,  String path,  Map<String, Object?> queryParameters,  Map<String, String> requestHeaders,  NetworkPayload requestBody,  Map<String, String> responseHeaders,  NetworkPayload responseBody,  NetworkRequestStatus status,  DateTime startedAt,  DateTime? completedAt,  int? statusCode,  bool success,  int requestSize,  int responseSize,  String? error,  String? errorType,  String? contentType)  $default,) {final _that = this;
switch (_that) {
case _NetworkRequestRecord():
return $default(_that.id,_that.method,_that.url,_that.host,_that.path,_that.queryParameters,_that.requestHeaders,_that.requestBody,_that.responseHeaders,_that.responseBody,_that.status,_that.startedAt,_that.completedAt,_that.statusCode,_that.success,_that.requestSize,_that.responseSize,_that.error,_that.errorType,_that.contentType);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String method,  String url,  String host,  String path,  Map<String, Object?> queryParameters,  Map<String, String> requestHeaders,  NetworkPayload requestBody,  Map<String, String> responseHeaders,  NetworkPayload responseBody,  NetworkRequestStatus status,  DateTime startedAt,  DateTime? completedAt,  int? statusCode,  bool success,  int requestSize,  int responseSize,  String? error,  String? errorType,  String? contentType)?  $default,) {final _that = this;
switch (_that) {
case _NetworkRequestRecord() when $default != null:
return $default(_that.id,_that.method,_that.url,_that.host,_that.path,_that.queryParameters,_that.requestHeaders,_that.requestBody,_that.responseHeaders,_that.responseBody,_that.status,_that.startedAt,_that.completedAt,_that.statusCode,_that.success,_that.requestSize,_that.responseSize,_that.error,_that.errorType,_that.contentType);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NetworkRequestRecord extends NetworkRequestRecord {
  const _NetworkRequestRecord({required this.id, required this.method, required this.url, required this.host, required this.path, required  Map<String, Object?> queryParameters, required  Map<String, String> requestHeaders, required this.requestBody, required  Map<String, String> responseHeaders, required this.responseBody, required this.status, required this.startedAt, this.completedAt, this.statusCode, this.success = false, this.requestSize = 0, this.responseSize = 0, this.error, this.errorType, this.contentType}): _queryParameters = queryParameters,_requestHeaders = requestHeaders,_responseHeaders = responseHeaders,super._();
  factory _NetworkRequestRecord.fromJson(Map<String, dynamic> json) => _$NetworkRequestRecordFromJson(json);

@override final  String id;
@override final  String method;
@override final  String url;
@override final  String host;
@override final  String path;
 final  Map<String, Object?> _queryParameters;
@override Map<String, Object?> get queryParameters {
  if (_queryParameters is EqualUnmodifiableMapView) return _queryParameters;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_queryParameters);
}

 final  Map<String, String> _requestHeaders;
@override Map<String, String> get requestHeaders {
  if (_requestHeaders is EqualUnmodifiableMapView) return _requestHeaders;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_requestHeaders);
}

@override final  NetworkPayload requestBody;
 final  Map<String, String> _responseHeaders;
@override Map<String, String> get responseHeaders {
  if (_responseHeaders is EqualUnmodifiableMapView) return _responseHeaders;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_responseHeaders);
}

@override final  NetworkPayload responseBody;
@override final  NetworkRequestStatus status;
@override final  DateTime startedAt;
@override final  DateTime? completedAt;
@override final  int? statusCode;
@override@JsonKey() final  bool success;
@override@JsonKey() final  int requestSize;
@override@JsonKey() final  int responseSize;
@override final  String? error;
@override final  String? errorType;
@override final  String? contentType;

/// Create a copy of NetworkRequestRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NetworkRequestRecordCopyWith<_NetworkRequestRecord> get copyWith => __$NetworkRequestRecordCopyWithImpl<_NetworkRequestRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NetworkRequestRecordToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NetworkRequestRecord&&(identical(other.id, id) || other.id == id)&&(identical(other.method, method) || other.method == method)&&(identical(other.url, url) || other.url == url)&&(identical(other.host, host) || other.host == host)&&(identical(other.path, path) || other.path == path)&&const DeepCollectionEquality().equals(other.queryParameters, _queryParameters)&&const DeepCollectionEquality().equals(other.requestHeaders, _requestHeaders)&&(identical(other.requestBody, requestBody) || other.requestBody == requestBody)&&const DeepCollectionEquality().equals(other.responseHeaders, _responseHeaders)&&(identical(other.responseBody, responseBody) || other.responseBody == responseBody)&&(identical(other.status, status) || other.status == status)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.statusCode, statusCode) || other.statusCode == statusCode)&&(identical(other.success, success) || other.success == success)&&(identical(other.requestSize, requestSize) || other.requestSize == requestSize)&&(identical(other.responseSize, responseSize) || other.responseSize == responseSize)&&(identical(other.error, error) || other.error == error)&&(identical(other.errorType, errorType) || other.errorType == errorType)&&(identical(other.contentType, contentType) || other.contentType == contentType));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,method,url,host,path,const DeepCollectionEquality().hash(_queryParameters),const DeepCollectionEquality().hash(_requestHeaders),requestBody,const DeepCollectionEquality().hash(_responseHeaders),responseBody,status,startedAt,completedAt,statusCode,success,requestSize,responseSize,error,errorType,contentType]);
}



}

/// @nodoc
abstract mixin class _$NetworkRequestRecordCopyWith<$Res> implements $NetworkRequestRecordCopyWith<$Res> {
  factory _$NetworkRequestRecordCopyWith(_NetworkRequestRecord value, $Res Function(_NetworkRequestRecord) _then) = __$NetworkRequestRecordCopyWithImpl;
@override @useResult
$Res call({
 String id, String method, String url, String host, String path, Map<String, Object?> queryParameters, Map<String, String> requestHeaders, NetworkPayload requestBody, Map<String, String> responseHeaders, NetworkPayload responseBody, NetworkRequestStatus status, DateTime startedAt, DateTime? completedAt, int? statusCode, bool success, int requestSize, int responseSize, String? error, String? errorType, String? contentType
});


@override $NetworkPayloadCopyWith<$Res> get requestBody;@override $NetworkPayloadCopyWith<$Res> get responseBody;

}
/// @nodoc
class __$NetworkRequestRecordCopyWithImpl<$Res>
    implements _$NetworkRequestRecordCopyWith<$Res> {
  __$NetworkRequestRecordCopyWithImpl(this._self, this._then);

  final _NetworkRequestRecord _self;
  final $Res Function(_NetworkRequestRecord) _then;

/// Create a copy of NetworkRequestRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? method = null,Object? url = null,Object? host = null,Object? path = null,Object? queryParameters = null,Object? requestHeaders = null,Object? requestBody = null,Object? responseHeaders = null,Object? responseBody = null,Object? status = null,Object? startedAt = null,Object? completedAt = freezed,Object? statusCode = freezed,Object? success = null,Object? requestSize = null,Object? responseSize = null,Object? error = freezed,Object? errorType = freezed,Object? contentType = freezed,}) {
  return _then(_NetworkRequestRecord(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,queryParameters: null == queryParameters ? _self._queryParameters : queryParameters // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,requestHeaders: null == requestHeaders ? _self._requestHeaders : requestHeaders // ignore: cast_nullable_to_non_nullable
as Map<String, String>,requestBody: null == requestBody ? _self.requestBody : requestBody // ignore: cast_nullable_to_non_nullable
as NetworkPayload,responseHeaders: null == responseHeaders ? _self._responseHeaders : responseHeaders // ignore: cast_nullable_to_non_nullable
as Map<String, String>,responseBody: null == responseBody ? _self.responseBody : responseBody // ignore: cast_nullable_to_non_nullable
as NetworkPayload,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as NetworkRequestStatus,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,statusCode: freezed == statusCode ? _self.statusCode : statusCode // ignore: cast_nullable_to_non_nullable
as int?,success: null == success ? _self.success : success // ignore: cast_nullable_to_non_nullable
as bool,requestSize: null == requestSize ? _self.requestSize : requestSize // ignore: cast_nullable_to_non_nullable
as int,responseSize: null == responseSize ? _self.responseSize : responseSize // ignore: cast_nullable_to_non_nullable
as int,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,errorType: freezed == errorType ? _self.errorType : errorType // ignore: cast_nullable_to_non_nullable
as String?,contentType: freezed == contentType ? _self.contentType : contentType // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of NetworkRequestRecord
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NetworkPayloadCopyWith<$Res> get requestBody {
  
  return $NetworkPayloadCopyWith<$Res>(_self.requestBody, (value) {
    return _then(_self.copyWith(requestBody: value));
  });
}/// Create a copy of NetworkRequestRecord
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NetworkPayloadCopyWith<$Res> get responseBody {
  
  return $NetworkPayloadCopyWith<$Res>(_self.responseBody, (value) {
    return _then(_self.copyWith(responseBody: value));
  });
}
}

// dart format on
