// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'enrollment_verification.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$EnrollmentVerification {

 num? get expectedScore; num? get expectedReduceScore; num? get standardScore; String? get roleName; List<dynamic> get userRuleVoList;
/// Create a copy of EnrollmentVerification
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EnrollmentVerificationCopyWith<EnrollmentVerification> get copyWith => _$EnrollmentVerificationCopyWithImpl<EnrollmentVerification>(this as EnrollmentVerification, _$identity);

  /// Serializes this EnrollmentVerification to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as EnrollmentVerification;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EnrollmentVerification&&(identical(other.expectedScore, _this.expectedScore) || other.expectedScore == _this.expectedScore)&&(identical(other.expectedReduceScore, _this.expectedReduceScore) || other.expectedReduceScore == _this.expectedReduceScore)&&(identical(other.standardScore, _this.standardScore) || other.standardScore == _this.standardScore)&&(identical(other.roleName, _this.roleName) || other.roleName == _this.roleName)&&const DeepCollectionEquality().equals(other.userRuleVoList, _this.userRuleVoList));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as EnrollmentVerification;
  return Object.hash(runtimeType,_this.expectedScore,_this.expectedReduceScore,_this.standardScore,_this.roleName,const DeepCollectionEquality().hash(_this.userRuleVoList));
}

@override
String toString() {
  final _this = this as EnrollmentVerification;
  return 'EnrollmentVerification(expectedScore: ${_this.expectedScore}, expectedReduceScore: ${_this.expectedReduceScore}, standardScore: ${_this.standardScore}, roleName: ${_this.roleName}, userRuleVoList: ${_this.userRuleVoList})';
}


}

/// @nodoc
abstract mixin class $EnrollmentVerificationCopyWith<$Res>  {
  factory $EnrollmentVerificationCopyWith(EnrollmentVerification value, $Res Function(EnrollmentVerification) _then) = _$EnrollmentVerificationCopyWithImpl;
@useResult
$Res call({
 num? expectedScore, num? expectedReduceScore, num? standardScore, String? roleName, List<dynamic> userRuleVoList
});




}
/// @nodoc
class _$EnrollmentVerificationCopyWithImpl<$Res>
    implements $EnrollmentVerificationCopyWith<$Res> {
  _$EnrollmentVerificationCopyWithImpl(this._self, this._then);

  final EnrollmentVerification _self;
  final $Res Function(EnrollmentVerification) _then;

/// Create a copy of EnrollmentVerification
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? expectedScore = freezed,Object? expectedReduceScore = freezed,Object? standardScore = freezed,Object? roleName = freezed,Object? userRuleVoList = null,}) {
  return _then(EnrollmentVerification(
expectedScore: freezed == expectedScore ? _self.expectedScore : expectedScore // ignore: cast_nullable_to_non_nullable
as num?,expectedReduceScore: freezed == expectedReduceScore ? _self.expectedReduceScore : expectedReduceScore // ignore: cast_nullable_to_non_nullable
as num?,standardScore: freezed == standardScore ? _self.standardScore : standardScore // ignore: cast_nullable_to_non_nullable
as num?,roleName: freezed == roleName ? _self.roleName : roleName // ignore: cast_nullable_to_non_nullable
as String?,userRuleVoList: null == userRuleVoList ? _self.userRuleVoList : userRuleVoList // ignore: cast_nullable_to_non_nullable
as List<dynamic>,
  ));
}

}


/// Adds pattern-matching-related methods to [EnrollmentVerification].
extension EnrollmentVerificationPatterns on EnrollmentVerification {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EnrollmentVerification value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EnrollmentVerification() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EnrollmentVerification value)  $default,){
final _that = this;
switch (_that) {
case _EnrollmentVerification():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EnrollmentVerification value)?  $default,){
final _that = this;
switch (_that) {
case _EnrollmentVerification() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( num? expectedScore,  num? expectedReduceScore,  num? standardScore,  String? roleName,  List<dynamic> userRuleVoList)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EnrollmentVerification() when $default != null:
return $default(_that.expectedScore,_that.expectedReduceScore,_that.standardScore,_that.roleName,_that.userRuleVoList);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( num? expectedScore,  num? expectedReduceScore,  num? standardScore,  String? roleName,  List<dynamic> userRuleVoList)  $default,) {final _that = this;
switch (_that) {
case _EnrollmentVerification():
return $default(_that.expectedScore,_that.expectedReduceScore,_that.standardScore,_that.roleName,_that.userRuleVoList);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( num? expectedScore,  num? expectedReduceScore,  num? standardScore,  String? roleName,  List<dynamic> userRuleVoList)?  $default,) {final _that = this;
switch (_that) {
case _EnrollmentVerification() when $default != null:
return $default(_that.expectedScore,_that.expectedReduceScore,_that.standardScore,_that.roleName,_that.userRuleVoList);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EnrollmentVerification implements EnrollmentVerification {
  const _EnrollmentVerification({this.expectedScore, this.expectedReduceScore, this.standardScore, this.roleName,  List<dynamic> userRuleVoList = const <dynamic>[]}): _userRuleVoList = userRuleVoList;
  factory _EnrollmentVerification.fromJson(Map<String, dynamic> json) => _$EnrollmentVerificationFromJson(json);

@override final  num? expectedScore;
@override final  num? expectedReduceScore;
@override final  num? standardScore;
@override final  String? roleName;
 final  List<dynamic> _userRuleVoList;
@override@JsonKey() List<dynamic> get userRuleVoList {
  if (_userRuleVoList is EqualUnmodifiableListView) return _userRuleVoList;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_userRuleVoList);
}


/// Create a copy of EnrollmentVerification
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EnrollmentVerificationCopyWith<_EnrollmentVerification> get copyWith => __$EnrollmentVerificationCopyWithImpl<_EnrollmentVerification>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EnrollmentVerificationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EnrollmentVerification&&(identical(other.expectedScore, expectedScore) || other.expectedScore == expectedScore)&&(identical(other.expectedReduceScore, expectedReduceScore) || other.expectedReduceScore == expectedReduceScore)&&(identical(other.standardScore, standardScore) || other.standardScore == standardScore)&&(identical(other.roleName, roleName) || other.roleName == roleName)&&const DeepCollectionEquality().equals(other.userRuleVoList, _userRuleVoList));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,expectedScore,expectedReduceScore,standardScore,roleName,const DeepCollectionEquality().hash(_userRuleVoList));
}

@override
String toString() {
    return 'EnrollmentVerification(expectedScore: $expectedScore, expectedReduceScore: $expectedReduceScore, standardScore: $standardScore, roleName: $roleName, userRuleVoList: $userRuleVoList)';
}


}

/// @nodoc
abstract mixin class _$EnrollmentVerificationCopyWith<$Res> implements $EnrollmentVerificationCopyWith<$Res> {
  factory _$EnrollmentVerificationCopyWith(_EnrollmentVerification value, $Res Function(_EnrollmentVerification) _then) = __$EnrollmentVerificationCopyWithImpl;
@override @useResult
$Res call({
 num? expectedScore, num? expectedReduceScore, num? standardScore, String? roleName, List<dynamic> userRuleVoList
});




}
/// @nodoc
class __$EnrollmentVerificationCopyWithImpl<$Res>
    implements _$EnrollmentVerificationCopyWith<$Res> {
  __$EnrollmentVerificationCopyWithImpl(this._self, this._then);

  final _EnrollmentVerification _self;
  final $Res Function(_EnrollmentVerification) _then;

/// Create a copy of EnrollmentVerification
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? expectedScore = freezed,Object? expectedReduceScore = freezed,Object? standardScore = freezed,Object? roleName = freezed,Object? userRuleVoList = null,}) {
  return _then(_EnrollmentVerification(
expectedScore: freezed == expectedScore ? _self.expectedScore : expectedScore // ignore: cast_nullable_to_non_nullable
as num?,expectedReduceScore: freezed == expectedReduceScore ? _self.expectedReduceScore : expectedReduceScore // ignore: cast_nullable_to_non_nullable
as num?,standardScore: freezed == standardScore ? _self.standardScore : standardScore // ignore: cast_nullable_to_non_nullable
as num?,roleName: freezed == roleName ? _self.roleName : roleName // ignore: cast_nullable_to_non_nullable
as String?,userRuleVoList: null == userRuleVoList ? _self._userRuleVoList : userRuleVoList // ignore: cast_nullable_to_non_nullable
as List<dynamic>,
  ));
}


}

// dart format on
