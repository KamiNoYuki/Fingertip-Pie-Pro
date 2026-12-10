// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cancellation_check.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CancellationCheck {

 List<dynamic> get messageList; bool get canCancel;
/// Create a copy of CancellationCheck
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CancellationCheckCopyWith<CancellationCheck> get copyWith => _$CancellationCheckCopyWithImpl<CancellationCheck>(this as CancellationCheck, _$identity);

  /// Serializes this CancellationCheck to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CancellationCheck;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CancellationCheck&&const DeepCollectionEquality().equals(other.messageList, _this.messageList)&&(identical(other.canCancel, _this.canCancel) || other.canCancel == _this.canCancel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CancellationCheck;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.messageList),_this.canCancel);
}

@override
String toString() {
  final _this = this as CancellationCheck;
  return 'CancellationCheck(messageList: ${_this.messageList}, canCancel: ${_this.canCancel})';
}


}

/// @nodoc
abstract mixin class $CancellationCheckCopyWith<$Res>  {
  factory $CancellationCheckCopyWith(CancellationCheck value, $Res Function(CancellationCheck) _then) = _$CancellationCheckCopyWithImpl;
@useResult
$Res call({
 List<dynamic> messageList, bool canCancel
});




}
/// @nodoc
class _$CancellationCheckCopyWithImpl<$Res>
    implements $CancellationCheckCopyWith<$Res> {
  _$CancellationCheckCopyWithImpl(this._self, this._then);

  final CancellationCheck _self;
  final $Res Function(CancellationCheck) _then;

/// Create a copy of CancellationCheck
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? messageList = null,Object? canCancel = null,}) {
  return _then(CancellationCheck(
messageList: null == messageList ? _self.messageList : messageList // ignore: cast_nullable_to_non_nullable
as List<dynamic>,canCancel: null == canCancel ? _self.canCancel : canCancel // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [CancellationCheck].
extension CancellationCheckPatterns on CancellationCheck {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CancellationCheck value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CancellationCheck() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CancellationCheck value)  $default,){
final _that = this;
switch (_that) {
case _CancellationCheck():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CancellationCheck value)?  $default,){
final _that = this;
switch (_that) {
case _CancellationCheck() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<dynamic> messageList,  bool canCancel)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CancellationCheck() when $default != null:
return $default(_that.messageList,_that.canCancel);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<dynamic> messageList,  bool canCancel)  $default,) {final _that = this;
switch (_that) {
case _CancellationCheck():
return $default(_that.messageList,_that.canCancel);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<dynamic> messageList,  bool canCancel)?  $default,) {final _that = this;
switch (_that) {
case _CancellationCheck() when $default != null:
return $default(_that.messageList,_that.canCancel);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CancellationCheck implements CancellationCheck {
  const _CancellationCheck({ List<dynamic> messageList = const <dynamic>[], this.canCancel = false}): _messageList = messageList;
  factory _CancellationCheck.fromJson(Map<String, dynamic> json) => _$CancellationCheckFromJson(json);

 final  List<dynamic> _messageList;
@override@JsonKey() List<dynamic> get messageList {
  if (_messageList is EqualUnmodifiableListView) return _messageList;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messageList);
}

@override@JsonKey() final  bool canCancel;

/// Create a copy of CancellationCheck
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CancellationCheckCopyWith<_CancellationCheck> get copyWith => __$CancellationCheckCopyWithImpl<_CancellationCheck>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CancellationCheckToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CancellationCheck&&const DeepCollectionEquality().equals(other.messageList, _messageList)&&(identical(other.canCancel, canCancel) || other.canCancel == canCancel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_messageList),canCancel);
}

@override
String toString() {
    return 'CancellationCheck(messageList: $messageList, canCancel: $canCancel)';
}


}

/// @nodoc
abstract mixin class _$CancellationCheckCopyWith<$Res> implements $CancellationCheckCopyWith<$Res> {
  factory _$CancellationCheckCopyWith(_CancellationCheck value, $Res Function(_CancellationCheck) _then) = __$CancellationCheckCopyWithImpl;
@override @useResult
$Res call({
 List<dynamic> messageList, bool canCancel
});




}
/// @nodoc
class __$CancellationCheckCopyWithImpl<$Res>
    implements _$CancellationCheckCopyWith<$Res> {
  __$CancellationCheckCopyWithImpl(this._self, this._then);

  final _CancellationCheck _self;
  final $Res Function(_CancellationCheck) _then;

/// Create a copy of CancellationCheck
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? messageList = null,Object? canCancel = null,}) {
  return _then(_CancellationCheck(
messageList: null == messageList ? _self._messageList : messageList // ignore: cast_nullable_to_non_nullable
as List<dynamic>,canCancel: null == canCancel ? _self.canCancel : canCancel // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
