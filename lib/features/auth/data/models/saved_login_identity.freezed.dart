// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'saved_login_identity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SavedLoginIdentity {

 String get openId; String get littleOpenId; String get password;
/// Create a copy of SavedLoginIdentity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SavedLoginIdentityCopyWith<SavedLoginIdentity> get copyWith => _$SavedLoginIdentityCopyWithImpl<SavedLoginIdentity>(this as SavedLoginIdentity, _$identity);

  /// Serializes this SavedLoginIdentity to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SavedLoginIdentity;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SavedLoginIdentity&&(identical(other.openId, _this.openId) || other.openId == _this.openId)&&(identical(other.littleOpenId, _this.littleOpenId) || other.littleOpenId == _this.littleOpenId)&&(identical(other.password, _this.password) || other.password == _this.password));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SavedLoginIdentity;
  return Object.hash(runtimeType,_this.openId,_this.littleOpenId,_this.password);
}



}

/// @nodoc
abstract mixin class $SavedLoginIdentityCopyWith<$Res>  {
  factory $SavedLoginIdentityCopyWith(SavedLoginIdentity value, $Res Function(SavedLoginIdentity) _then) = _$SavedLoginIdentityCopyWithImpl;
@useResult
$Res call({
 String openId, String littleOpenId, String password
});




}
/// @nodoc
class _$SavedLoginIdentityCopyWithImpl<$Res>
    implements $SavedLoginIdentityCopyWith<$Res> {
  _$SavedLoginIdentityCopyWithImpl(this._self, this._then);

  final SavedLoginIdentity _self;
  final $Res Function(SavedLoginIdentity) _then;

/// Create a copy of SavedLoginIdentity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? openId = null,Object? littleOpenId = null,Object? password = null,}) {
  return _then(SavedLoginIdentity(
openId: null == openId ? _self.openId : openId // ignore: cast_nullable_to_non_nullable
as String,littleOpenId: null == littleOpenId ? _self.littleOpenId : littleOpenId // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SavedLoginIdentity].
extension SavedLoginIdentityPatterns on SavedLoginIdentity {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SavedLoginIdentity value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SavedLoginIdentity() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SavedLoginIdentity value)  $default,){
final _that = this;
switch (_that) {
case _SavedLoginIdentity():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SavedLoginIdentity value)?  $default,){
final _that = this;
switch (_that) {
case _SavedLoginIdentity() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String openId,  String littleOpenId,  String password)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SavedLoginIdentity() when $default != null:
return $default(_that.openId,_that.littleOpenId,_that.password);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String openId,  String littleOpenId,  String password)  $default,) {final _that = this;
switch (_that) {
case _SavedLoginIdentity():
return $default(_that.openId,_that.littleOpenId,_that.password);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String openId,  String littleOpenId,  String password)?  $default,) {final _that = this;
switch (_that) {
case _SavedLoginIdentity() when $default != null:
return $default(_that.openId,_that.littleOpenId,_that.password);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SavedLoginIdentity extends SavedLoginIdentity {
  const _SavedLoginIdentity({required this.openId, required this.littleOpenId, this.password = ''}): super._();
  factory _SavedLoginIdentity.fromJson(Map<String, dynamic> json) => _$SavedLoginIdentityFromJson(json);

@override final  String openId;
@override final  String littleOpenId;
@override@JsonKey() final  String password;

/// Create a copy of SavedLoginIdentity
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SavedLoginIdentityCopyWith<_SavedLoginIdentity> get copyWith => __$SavedLoginIdentityCopyWithImpl<_SavedLoginIdentity>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SavedLoginIdentityToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SavedLoginIdentity&&(identical(other.openId, openId) || other.openId == openId)&&(identical(other.littleOpenId, littleOpenId) || other.littleOpenId == littleOpenId)&&(identical(other.password, password) || other.password == password));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,openId,littleOpenId,password);
}



}

/// @nodoc
abstract mixin class _$SavedLoginIdentityCopyWith<$Res> implements $SavedLoginIdentityCopyWith<$Res> {
  factory _$SavedLoginIdentityCopyWith(_SavedLoginIdentity value, $Res Function(_SavedLoginIdentity) _then) = __$SavedLoginIdentityCopyWithImpl;
@override @useResult
$Res call({
 String openId, String littleOpenId, String password
});




}
/// @nodoc
class __$SavedLoginIdentityCopyWithImpl<$Res>
    implements _$SavedLoginIdentityCopyWith<$Res> {
  __$SavedLoginIdentityCopyWithImpl(this._self, this._then);

  final _SavedLoginIdentity _self;
  final $Res Function(_SavedLoginIdentity) _then;

/// Create a copy of SavedLoginIdentity
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? openId = null,Object? littleOpenId = null,Object? password = null,}) {
  return _then(_SavedLoginIdentity(
openId: null == openId ? _self.openId : openId // ignore: cast_nullable_to_non_nullable
as String,littleOpenId: null == littleOpenId ? _self.littleOpenId : littleOpenId // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
