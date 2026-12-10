// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_identity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserIdentity {

 String get openId; String get littleOpenId; String get displayName;
/// Create a copy of UserIdentity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserIdentityCopyWith<UserIdentity> get copyWith => _$UserIdentityCopyWithImpl<UserIdentity>(this as UserIdentity, _$identity);

  /// Serializes this UserIdentity to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserIdentity;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserIdentity&&(identical(other.openId, _this.openId) || other.openId == _this.openId)&&(identical(other.littleOpenId, _this.littleOpenId) || other.littleOpenId == _this.littleOpenId)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserIdentity;
  return Object.hash(runtimeType,_this.openId,_this.littleOpenId,_this.displayName);
}



}

/// @nodoc
abstract mixin class $UserIdentityCopyWith<$Res>  {
  factory $UserIdentityCopyWith(UserIdentity value, $Res Function(UserIdentity) _then) = _$UserIdentityCopyWithImpl;
@useResult
$Res call({
 String openId, String littleOpenId, String displayName
});




}
/// @nodoc
class _$UserIdentityCopyWithImpl<$Res>
    implements $UserIdentityCopyWith<$Res> {
  _$UserIdentityCopyWithImpl(this._self, this._then);

  final UserIdentity _self;
  final $Res Function(UserIdentity) _then;

/// Create a copy of UserIdentity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? openId = null,Object? littleOpenId = null,Object? displayName = null,}) {
  return _then(UserIdentity(
openId: null == openId ? _self.openId : openId // ignore: cast_nullable_to_non_nullable
as String,littleOpenId: null == littleOpenId ? _self.littleOpenId : littleOpenId // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [UserIdentity].
extension UserIdentityPatterns on UserIdentity {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserIdentity value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserIdentity() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserIdentity value)  $default,){
final _that = this;
switch (_that) {
case _UserIdentity():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserIdentity value)?  $default,){
final _that = this;
switch (_that) {
case _UserIdentity() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String openId,  String littleOpenId,  String displayName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserIdentity() when $default != null:
return $default(_that.openId,_that.littleOpenId,_that.displayName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String openId,  String littleOpenId,  String displayName)  $default,) {final _that = this;
switch (_that) {
case _UserIdentity():
return $default(_that.openId,_that.littleOpenId,_that.displayName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String openId,  String littleOpenId,  String displayName)?  $default,) {final _that = this;
switch (_that) {
case _UserIdentity() when $default != null:
return $default(_that.openId,_that.littleOpenId,_that.displayName);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserIdentity implements UserIdentity {
  const _UserIdentity({required this.openId, required this.littleOpenId, this.displayName = '校园探索者'});
  factory _UserIdentity.fromJson(Map<String, dynamic> json) => _$UserIdentityFromJson(json);

@override final  String openId;
@override final  String littleOpenId;
@override@JsonKey() final  String displayName;

/// Create a copy of UserIdentity
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserIdentityCopyWith<_UserIdentity> get copyWith => __$UserIdentityCopyWithImpl<_UserIdentity>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserIdentityToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserIdentity&&(identical(other.openId, openId) || other.openId == openId)&&(identical(other.littleOpenId, littleOpenId) || other.littleOpenId == littleOpenId)&&(identical(other.displayName, displayName) || other.displayName == displayName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,openId,littleOpenId,displayName);
}



}

/// @nodoc
abstract mixin class _$UserIdentityCopyWith<$Res> implements $UserIdentityCopyWith<$Res> {
  factory _$UserIdentityCopyWith(_UserIdentity value, $Res Function(_UserIdentity) _then) = __$UserIdentityCopyWithImpl;
@override @useResult
$Res call({
 String openId, String littleOpenId, String displayName
});




}
/// @nodoc
class __$UserIdentityCopyWithImpl<$Res>
    implements _$UserIdentityCopyWith<$Res> {
  __$UserIdentityCopyWithImpl(this._self, this._then);

  final _UserIdentity _self;
  final $Res Function(_UserIdentity) _then;

/// Create a copy of UserIdentity
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? openId = null,Object? littleOpenId = null,Object? displayName = null,}) {
  return _then(_UserIdentity(
openId: null == openId ? _self.openId : openId // ignore: cast_nullable_to_non_nullable
as String,littleOpenId: null == littleOpenId ? _self.littleOpenId : littleOpenId // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
