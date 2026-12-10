// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'activity_team.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ActivityTeam {

 int get teamId; String get name; int? get memberNum; int? get boysNum; int? get girlsNum; int? get captainId; String? get captainName; String? get pictureUrl;
/// Create a copy of ActivityTeam
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivityTeamCopyWith<ActivityTeam> get copyWith => _$ActivityTeamCopyWithImpl<ActivityTeam>(this as ActivityTeam, _$identity);

  /// Serializes this ActivityTeam to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ActivityTeam;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActivityTeam&&(identical(other.teamId, _this.teamId) || other.teamId == _this.teamId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.memberNum, _this.memberNum) || other.memberNum == _this.memberNum)&&(identical(other.boysNum, _this.boysNum) || other.boysNum == _this.boysNum)&&(identical(other.girlsNum, _this.girlsNum) || other.girlsNum == _this.girlsNum)&&(identical(other.captainId, _this.captainId) || other.captainId == _this.captainId)&&(identical(other.captainName, _this.captainName) || other.captainName == _this.captainName)&&(identical(other.pictureUrl, _this.pictureUrl) || other.pictureUrl == _this.pictureUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ActivityTeam;
  return Object.hash(runtimeType,_this.teamId,_this.name,_this.memberNum,_this.boysNum,_this.girlsNum,_this.captainId,_this.captainName,_this.pictureUrl);
}

@override
String toString() {
  final _this = this as ActivityTeam;
  return 'ActivityTeam(teamId: ${_this.teamId}, name: ${_this.name}, memberNum: ${_this.memberNum}, boysNum: ${_this.boysNum}, girlsNum: ${_this.girlsNum}, captainId: ${_this.captainId}, captainName: ${_this.captainName}, pictureUrl: ${_this.pictureUrl})';
}


}

/// @nodoc
abstract mixin class $ActivityTeamCopyWith<$Res>  {
  factory $ActivityTeamCopyWith(ActivityTeam value, $Res Function(ActivityTeam) _then) = _$ActivityTeamCopyWithImpl;
@useResult
$Res call({
 int teamId, String name, int? memberNum, int? boysNum, int? girlsNum, int? captainId, String? captainName, String? pictureUrl
});




}
/// @nodoc
class _$ActivityTeamCopyWithImpl<$Res>
    implements $ActivityTeamCopyWith<$Res> {
  _$ActivityTeamCopyWithImpl(this._self, this._then);

  final ActivityTeam _self;
  final $Res Function(ActivityTeam) _then;

/// Create a copy of ActivityTeam
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? teamId = null,Object? name = null,Object? memberNum = freezed,Object? boysNum = freezed,Object? girlsNum = freezed,Object? captainId = freezed,Object? captainName = freezed,Object? pictureUrl = freezed,}) {
  return _then(ActivityTeam(
teamId: null == teamId ? _self.teamId : teamId // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,memberNum: freezed == memberNum ? _self.memberNum : memberNum // ignore: cast_nullable_to_non_nullable
as int?,boysNum: freezed == boysNum ? _self.boysNum : boysNum // ignore: cast_nullable_to_non_nullable
as int?,girlsNum: freezed == girlsNum ? _self.girlsNum : girlsNum // ignore: cast_nullable_to_non_nullable
as int?,captainId: freezed == captainId ? _self.captainId : captainId // ignore: cast_nullable_to_non_nullable
as int?,captainName: freezed == captainName ? _self.captainName : captainName // ignore: cast_nullable_to_non_nullable
as String?,pictureUrl: freezed == pictureUrl ? _self.pictureUrl : pictureUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ActivityTeam].
extension ActivityTeamPatterns on ActivityTeam {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActivityTeam value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActivityTeam() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActivityTeam value)  $default,){
final _that = this;
switch (_that) {
case _ActivityTeam():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActivityTeam value)?  $default,){
final _that = this;
switch (_that) {
case _ActivityTeam() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int teamId,  String name,  int? memberNum,  int? boysNum,  int? girlsNum,  int? captainId,  String? captainName,  String? pictureUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ActivityTeam() when $default != null:
return $default(_that.teamId,_that.name,_that.memberNum,_that.boysNum,_that.girlsNum,_that.captainId,_that.captainName,_that.pictureUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int teamId,  String name,  int? memberNum,  int? boysNum,  int? girlsNum,  int? captainId,  String? captainName,  String? pictureUrl)  $default,) {final _that = this;
switch (_that) {
case _ActivityTeam():
return $default(_that.teamId,_that.name,_that.memberNum,_that.boysNum,_that.girlsNum,_that.captainId,_that.captainName,_that.pictureUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int teamId,  String name,  int? memberNum,  int? boysNum,  int? girlsNum,  int? captainId,  String? captainName,  String? pictureUrl)?  $default,) {final _that = this;
switch (_that) {
case _ActivityTeam() when $default != null:
return $default(_that.teamId,_that.name,_that.memberNum,_that.boysNum,_that.girlsNum,_that.captainId,_that.captainName,_that.pictureUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ActivityTeam implements ActivityTeam {
  const _ActivityTeam({required this.teamId, required this.name, this.memberNum, this.boysNum, this.girlsNum, this.captainId, this.captainName, this.pictureUrl});
  factory _ActivityTeam.fromJson(Map<String, dynamic> json) => _$ActivityTeamFromJson(json);

@override final  int teamId;
@override final  String name;
@override final  int? memberNum;
@override final  int? boysNum;
@override final  int? girlsNum;
@override final  int? captainId;
@override final  String? captainName;
@override final  String? pictureUrl;

/// Create a copy of ActivityTeam
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActivityTeamCopyWith<_ActivityTeam> get copyWith => __$ActivityTeamCopyWithImpl<_ActivityTeam>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ActivityTeamToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActivityTeam&&(identical(other.teamId, teamId) || other.teamId == teamId)&&(identical(other.name, name) || other.name == name)&&(identical(other.memberNum, memberNum) || other.memberNum == memberNum)&&(identical(other.boysNum, boysNum) || other.boysNum == boysNum)&&(identical(other.girlsNum, girlsNum) || other.girlsNum == girlsNum)&&(identical(other.captainId, captainId) || other.captainId == captainId)&&(identical(other.captainName, captainName) || other.captainName == captainName)&&(identical(other.pictureUrl, pictureUrl) || other.pictureUrl == pictureUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,teamId,name,memberNum,boysNum,girlsNum,captainId,captainName,pictureUrl);
}

@override
String toString() {
    return 'ActivityTeam(teamId: $teamId, name: $name, memberNum: $memberNum, boysNum: $boysNum, girlsNum: $girlsNum, captainId: $captainId, captainName: $captainName, pictureUrl: $pictureUrl)';
}


}

/// @nodoc
abstract mixin class _$ActivityTeamCopyWith<$Res> implements $ActivityTeamCopyWith<$Res> {
  factory _$ActivityTeamCopyWith(_ActivityTeam value, $Res Function(_ActivityTeam) _then) = __$ActivityTeamCopyWithImpl;
@override @useResult
$Res call({
 int teamId, String name, int? memberNum, int? boysNum, int? girlsNum, int? captainId, String? captainName, String? pictureUrl
});




}
/// @nodoc
class __$ActivityTeamCopyWithImpl<$Res>
    implements _$ActivityTeamCopyWith<$Res> {
  __$ActivityTeamCopyWithImpl(this._self, this._then);

  final _ActivityTeam _self;
  final $Res Function(_ActivityTeam) _then;

/// Create a copy of ActivityTeam
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? teamId = null,Object? name = null,Object? memberNum = freezed,Object? boysNum = freezed,Object? girlsNum = freezed,Object? captainId = freezed,Object? captainName = freezed,Object? pictureUrl = freezed,}) {
  return _then(_ActivityTeam(
teamId: null == teamId ? _self.teamId : teamId // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,memberNum: freezed == memberNum ? _self.memberNum : memberNum // ignore: cast_nullable_to_non_nullable
as int?,boysNum: freezed == boysNum ? _self.boysNum : boysNum // ignore: cast_nullable_to_non_nullable
as int?,girlsNum: freezed == girlsNum ? _self.girlsNum : girlsNum // ignore: cast_nullable_to_non_nullable
as int?,captainId: freezed == captainId ? _self.captainId : captainId // ignore: cast_nullable_to_non_nullable
as int?,captainName: freezed == captainName ? _self.captainName : captainName // ignore: cast_nullable_to_non_nullable
as String?,pictureUrl: freezed == pictureUrl ? _self.pictureUrl : pictureUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
