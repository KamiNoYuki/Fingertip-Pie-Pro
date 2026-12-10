// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'enrollment_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$EnrollmentInfo {

 String? get approvalReason; dynamic get status; String? get statusName; dynamic get canceled; dynamic get captained; bool? get isEnroll; String? get isEnrollNotes; String? get releaseDate; String? get cancelStatus; String? get cancelReason;
/// Create a copy of EnrollmentInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EnrollmentInfoCopyWith<EnrollmentInfo> get copyWith => _$EnrollmentInfoCopyWithImpl<EnrollmentInfo>(this as EnrollmentInfo, _$identity);

  /// Serializes this EnrollmentInfo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as EnrollmentInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EnrollmentInfo&&(identical(other.approvalReason, _this.approvalReason) || other.approvalReason == _this.approvalReason)&&const DeepCollectionEquality().equals(other.status, _this.status)&&(identical(other.statusName, _this.statusName) || other.statusName == _this.statusName)&&const DeepCollectionEquality().equals(other.canceled, _this.canceled)&&const DeepCollectionEquality().equals(other.captained, _this.captained)&&(identical(other.isEnroll, _this.isEnroll) || other.isEnroll == _this.isEnroll)&&(identical(other.isEnrollNotes, _this.isEnrollNotes) || other.isEnrollNotes == _this.isEnrollNotes)&&(identical(other.releaseDate, _this.releaseDate) || other.releaseDate == _this.releaseDate)&&(identical(other.cancelStatus, _this.cancelStatus) || other.cancelStatus == _this.cancelStatus)&&(identical(other.cancelReason, _this.cancelReason) || other.cancelReason == _this.cancelReason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as EnrollmentInfo;
  return Object.hash(runtimeType,_this.approvalReason,const DeepCollectionEquality().hash(_this.status),_this.statusName,const DeepCollectionEquality().hash(_this.canceled),const DeepCollectionEquality().hash(_this.captained),_this.isEnroll,_this.isEnrollNotes,_this.releaseDate,_this.cancelStatus,_this.cancelReason);
}

@override
String toString() {
  final _this = this as EnrollmentInfo;
  return 'EnrollmentInfo(approvalReason: ${_this.approvalReason}, status: ${_this.status}, statusName: ${_this.statusName}, canceled: ${_this.canceled}, captained: ${_this.captained}, isEnroll: ${_this.isEnroll}, isEnrollNotes: ${_this.isEnrollNotes}, releaseDate: ${_this.releaseDate}, cancelStatus: ${_this.cancelStatus}, cancelReason: ${_this.cancelReason})';
}


}

/// @nodoc
abstract mixin class $EnrollmentInfoCopyWith<$Res>  {
  factory $EnrollmentInfoCopyWith(EnrollmentInfo value, $Res Function(EnrollmentInfo) _then) = _$EnrollmentInfoCopyWithImpl;
@useResult
$Res call({
 String? approvalReason, dynamic status, String? statusName, dynamic canceled, dynamic captained, bool? isEnroll, String? isEnrollNotes, String? releaseDate, String? cancelStatus, String? cancelReason
});




}
/// @nodoc
class _$EnrollmentInfoCopyWithImpl<$Res>
    implements $EnrollmentInfoCopyWith<$Res> {
  _$EnrollmentInfoCopyWithImpl(this._self, this._then);

  final EnrollmentInfo _self;
  final $Res Function(EnrollmentInfo) _then;

/// Create a copy of EnrollmentInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? approvalReason = freezed,Object? status = freezed,Object? statusName = freezed,Object? canceled = freezed,Object? captained = freezed,Object? isEnroll = freezed,Object? isEnrollNotes = freezed,Object? releaseDate = freezed,Object? cancelStatus = freezed,Object? cancelReason = freezed,}) {
  return _then(EnrollmentInfo(
approvalReason: freezed == approvalReason ? _self.approvalReason : approvalReason // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as dynamic,statusName: freezed == statusName ? _self.statusName : statusName // ignore: cast_nullable_to_non_nullable
as String?,canceled: freezed == canceled ? _self.canceled : canceled // ignore: cast_nullable_to_non_nullable
as dynamic,captained: freezed == captained ? _self.captained : captained // ignore: cast_nullable_to_non_nullable
as dynamic,isEnroll: freezed == isEnroll ? _self.isEnroll : isEnroll // ignore: cast_nullable_to_non_nullable
as bool?,isEnrollNotes: freezed == isEnrollNotes ? _self.isEnrollNotes : isEnrollNotes // ignore: cast_nullable_to_non_nullable
as String?,releaseDate: freezed == releaseDate ? _self.releaseDate : releaseDate // ignore: cast_nullable_to_non_nullable
as String?,cancelStatus: freezed == cancelStatus ? _self.cancelStatus : cancelStatus // ignore: cast_nullable_to_non_nullable
as String?,cancelReason: freezed == cancelReason ? _self.cancelReason : cancelReason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [EnrollmentInfo].
extension EnrollmentInfoPatterns on EnrollmentInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EnrollmentInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EnrollmentInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EnrollmentInfo value)  $default,){
final _that = this;
switch (_that) {
case _EnrollmentInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EnrollmentInfo value)?  $default,){
final _that = this;
switch (_that) {
case _EnrollmentInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? approvalReason,  dynamic status,  String? statusName,  dynamic canceled,  dynamic captained,  bool? isEnroll,  String? isEnrollNotes,  String? releaseDate,  String? cancelStatus,  String? cancelReason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EnrollmentInfo() when $default != null:
return $default(_that.approvalReason,_that.status,_that.statusName,_that.canceled,_that.captained,_that.isEnroll,_that.isEnrollNotes,_that.releaseDate,_that.cancelStatus,_that.cancelReason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? approvalReason,  dynamic status,  String? statusName,  dynamic canceled,  dynamic captained,  bool? isEnroll,  String? isEnrollNotes,  String? releaseDate,  String? cancelStatus,  String? cancelReason)  $default,) {final _that = this;
switch (_that) {
case _EnrollmentInfo():
return $default(_that.approvalReason,_that.status,_that.statusName,_that.canceled,_that.captained,_that.isEnroll,_that.isEnrollNotes,_that.releaseDate,_that.cancelStatus,_that.cancelReason);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? approvalReason,  dynamic status,  String? statusName,  dynamic canceled,  dynamic captained,  bool? isEnroll,  String? isEnrollNotes,  String? releaseDate,  String? cancelStatus,  String? cancelReason)?  $default,) {final _that = this;
switch (_that) {
case _EnrollmentInfo() when $default != null:
return $default(_that.approvalReason,_that.status,_that.statusName,_that.canceled,_that.captained,_that.isEnroll,_that.isEnrollNotes,_that.releaseDate,_that.cancelStatus,_that.cancelReason);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EnrollmentInfo implements EnrollmentInfo {
  const _EnrollmentInfo({this.approvalReason, this.status, this.statusName, this.canceled, this.captained, this.isEnroll, this.isEnrollNotes, this.releaseDate, this.cancelStatus, this.cancelReason});
  factory _EnrollmentInfo.fromJson(Map<String, dynamic> json) => _$EnrollmentInfoFromJson(json);

@override final  String? approvalReason;
@override final  dynamic status;
@override final  String? statusName;
@override final  dynamic canceled;
@override final  dynamic captained;
@override final  bool? isEnroll;
@override final  String? isEnrollNotes;
@override final  String? releaseDate;
@override final  String? cancelStatus;
@override final  String? cancelReason;

/// Create a copy of EnrollmentInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EnrollmentInfoCopyWith<_EnrollmentInfo> get copyWith => __$EnrollmentInfoCopyWithImpl<_EnrollmentInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EnrollmentInfoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EnrollmentInfo&&(identical(other.approvalReason, approvalReason) || other.approvalReason == approvalReason)&&const DeepCollectionEquality().equals(other.status, status)&&(identical(other.statusName, statusName) || other.statusName == statusName)&&const DeepCollectionEquality().equals(other.canceled, canceled)&&const DeepCollectionEquality().equals(other.captained, captained)&&(identical(other.isEnroll, isEnroll) || other.isEnroll == isEnroll)&&(identical(other.isEnrollNotes, isEnrollNotes) || other.isEnrollNotes == isEnrollNotes)&&(identical(other.releaseDate, releaseDate) || other.releaseDate == releaseDate)&&(identical(other.cancelStatus, cancelStatus) || other.cancelStatus == cancelStatus)&&(identical(other.cancelReason, cancelReason) || other.cancelReason == cancelReason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,approvalReason,const DeepCollectionEquality().hash(status),statusName,const DeepCollectionEquality().hash(canceled),const DeepCollectionEquality().hash(captained),isEnroll,isEnrollNotes,releaseDate,cancelStatus,cancelReason);
}

@override
String toString() {
    return 'EnrollmentInfo(approvalReason: $approvalReason, status: $status, statusName: $statusName, canceled: $canceled, captained: $captained, isEnroll: $isEnroll, isEnrollNotes: $isEnrollNotes, releaseDate: $releaseDate, cancelStatus: $cancelStatus, cancelReason: $cancelReason)';
}


}

/// @nodoc
abstract mixin class _$EnrollmentInfoCopyWith<$Res> implements $EnrollmentInfoCopyWith<$Res> {
  factory _$EnrollmentInfoCopyWith(_EnrollmentInfo value, $Res Function(_EnrollmentInfo) _then) = __$EnrollmentInfoCopyWithImpl;
@override @useResult
$Res call({
 String? approvalReason, dynamic status, String? statusName, dynamic canceled, dynamic captained, bool? isEnroll, String? isEnrollNotes, String? releaseDate, String? cancelStatus, String? cancelReason
});




}
/// @nodoc
class __$EnrollmentInfoCopyWithImpl<$Res>
    implements _$EnrollmentInfoCopyWith<$Res> {
  __$EnrollmentInfoCopyWithImpl(this._self, this._then);

  final _EnrollmentInfo _self;
  final $Res Function(_EnrollmentInfo) _then;

/// Create a copy of EnrollmentInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? approvalReason = freezed,Object? status = freezed,Object? statusName = freezed,Object? canceled = freezed,Object? captained = freezed,Object? isEnroll = freezed,Object? isEnrollNotes = freezed,Object? releaseDate = freezed,Object? cancelStatus = freezed,Object? cancelReason = freezed,}) {
  return _then(_EnrollmentInfo(
approvalReason: freezed == approvalReason ? _self.approvalReason : approvalReason // ignore: cast_nullable_to_non_nullable
as String?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as dynamic,statusName: freezed == statusName ? _self.statusName : statusName // ignore: cast_nullable_to_non_nullable
as String?,canceled: freezed == canceled ? _self.canceled : canceled // ignore: cast_nullable_to_non_nullable
as dynamic,captained: freezed == captained ? _self.captained : captained // ignore: cast_nullable_to_non_nullable
as dynamic,isEnroll: freezed == isEnroll ? _self.isEnroll : isEnroll // ignore: cast_nullable_to_non_nullable
as bool?,isEnrollNotes: freezed == isEnrollNotes ? _self.isEnrollNotes : isEnrollNotes // ignore: cast_nullable_to_non_nullable
as String?,releaseDate: freezed == releaseDate ? _self.releaseDate : releaseDate // ignore: cast_nullable_to_non_nullable
as String?,cancelStatus: freezed == cancelStatus ? _self.cancelStatus : cancelStatus // ignore: cast_nullable_to_non_nullable
as String?,cancelReason: freezed == cancelReason ? _self.cancelReason : cancelReason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
