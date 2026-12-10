// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'enrollment_type.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$EnrollmentTypeInfo {

@JsonKey(fromJson: _nullableInt) int? get countNumber;@JsonKey(fromJson: _nullableInt) int? get personalNumber;@JsonKey(fromJson: _nullableInt) int? get teamTotalNumber;@JsonKey(fromJson: _nullableInt) int? get teamNumber;@JsonKey(fromJson: _nullableInt) int? get teamMemberNumber;@JsonKey(fromJson: _nullableInt) int? get attendNumber;@JsonKey(fromJson: _nullableInt) int? get viewNumber;@JsonKey(fromJson: _nullableInt) int? get maleNumber;@JsonKey(fromJson: _nullableInt) int? get femaleNumber; List<EnrollmentOption> get ruleVoList;@JsonKey(fromJson: _nullableInt) int? get examined;@JsonKey(fromJson: _nullableInt) int? get plate;
/// Create a copy of EnrollmentTypeInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EnrollmentTypeInfoCopyWith<EnrollmentTypeInfo> get copyWith => _$EnrollmentTypeInfoCopyWithImpl<EnrollmentTypeInfo>(this as EnrollmentTypeInfo, _$identity);

  /// Serializes this EnrollmentTypeInfo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as EnrollmentTypeInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EnrollmentTypeInfo&&(identical(other.countNumber, _this.countNumber) || other.countNumber == _this.countNumber)&&(identical(other.personalNumber, _this.personalNumber) || other.personalNumber == _this.personalNumber)&&(identical(other.teamTotalNumber, _this.teamTotalNumber) || other.teamTotalNumber == _this.teamTotalNumber)&&(identical(other.teamNumber, _this.teamNumber) || other.teamNumber == _this.teamNumber)&&(identical(other.teamMemberNumber, _this.teamMemberNumber) || other.teamMemberNumber == _this.teamMemberNumber)&&(identical(other.attendNumber, _this.attendNumber) || other.attendNumber == _this.attendNumber)&&(identical(other.viewNumber, _this.viewNumber) || other.viewNumber == _this.viewNumber)&&(identical(other.maleNumber, _this.maleNumber) || other.maleNumber == _this.maleNumber)&&(identical(other.femaleNumber, _this.femaleNumber) || other.femaleNumber == _this.femaleNumber)&&const DeepCollectionEquality().equals(other.ruleVoList, _this.ruleVoList)&&(identical(other.examined, _this.examined) || other.examined == _this.examined)&&(identical(other.plate, _this.plate) || other.plate == _this.plate));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as EnrollmentTypeInfo;
  return Object.hash(runtimeType,_this.countNumber,_this.personalNumber,_this.teamTotalNumber,_this.teamNumber,_this.teamMemberNumber,_this.attendNumber,_this.viewNumber,_this.maleNumber,_this.femaleNumber,const DeepCollectionEquality().hash(_this.ruleVoList),_this.examined,_this.plate);
}

@override
String toString() {
  final _this = this as EnrollmentTypeInfo;
  return 'EnrollmentTypeInfo(countNumber: ${_this.countNumber}, personalNumber: ${_this.personalNumber}, teamTotalNumber: ${_this.teamTotalNumber}, teamNumber: ${_this.teamNumber}, teamMemberNumber: ${_this.teamMemberNumber}, attendNumber: ${_this.attendNumber}, viewNumber: ${_this.viewNumber}, maleNumber: ${_this.maleNumber}, femaleNumber: ${_this.femaleNumber}, ruleVoList: ${_this.ruleVoList}, examined: ${_this.examined}, plate: ${_this.plate})';
}


}

/// @nodoc
abstract mixin class $EnrollmentTypeInfoCopyWith<$Res>  {
  factory $EnrollmentTypeInfoCopyWith(EnrollmentTypeInfo value, $Res Function(EnrollmentTypeInfo) _then) = _$EnrollmentTypeInfoCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _nullableInt) int? countNumber,@JsonKey(fromJson: _nullableInt) int? personalNumber,@JsonKey(fromJson: _nullableInt) int? teamTotalNumber,@JsonKey(fromJson: _nullableInt) int? teamNumber,@JsonKey(fromJson: _nullableInt) int? teamMemberNumber,@JsonKey(fromJson: _nullableInt) int? attendNumber,@JsonKey(fromJson: _nullableInt) int? viewNumber,@JsonKey(fromJson: _nullableInt) int? maleNumber,@JsonKey(fromJson: _nullableInt) int? femaleNumber, List<EnrollmentOption> ruleVoList,@JsonKey(fromJson: _nullableInt) int? examined,@JsonKey(fromJson: _nullableInt) int? plate
});




}
/// @nodoc
class _$EnrollmentTypeInfoCopyWithImpl<$Res>
    implements $EnrollmentTypeInfoCopyWith<$Res> {
  _$EnrollmentTypeInfoCopyWithImpl(this._self, this._then);

  final EnrollmentTypeInfo _self;
  final $Res Function(EnrollmentTypeInfo) _then;

/// Create a copy of EnrollmentTypeInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? countNumber = freezed,Object? personalNumber = freezed,Object? teamTotalNumber = freezed,Object? teamNumber = freezed,Object? teamMemberNumber = freezed,Object? attendNumber = freezed,Object? viewNumber = freezed,Object? maleNumber = freezed,Object? femaleNumber = freezed,Object? ruleVoList = null,Object? examined = freezed,Object? plate = freezed,}) {
  return _then(EnrollmentTypeInfo(
countNumber: freezed == countNumber ? _self.countNumber : countNumber // ignore: cast_nullable_to_non_nullable
as int?,personalNumber: freezed == personalNumber ? _self.personalNumber : personalNumber // ignore: cast_nullable_to_non_nullable
as int?,teamTotalNumber: freezed == teamTotalNumber ? _self.teamTotalNumber : teamTotalNumber // ignore: cast_nullable_to_non_nullable
as int?,teamNumber: freezed == teamNumber ? _self.teamNumber : teamNumber // ignore: cast_nullable_to_non_nullable
as int?,teamMemberNumber: freezed == teamMemberNumber ? _self.teamMemberNumber : teamMemberNumber // ignore: cast_nullable_to_non_nullable
as int?,attendNumber: freezed == attendNumber ? _self.attendNumber : attendNumber // ignore: cast_nullable_to_non_nullable
as int?,viewNumber: freezed == viewNumber ? _self.viewNumber : viewNumber // ignore: cast_nullable_to_non_nullable
as int?,maleNumber: freezed == maleNumber ? _self.maleNumber : maleNumber // ignore: cast_nullable_to_non_nullable
as int?,femaleNumber: freezed == femaleNumber ? _self.femaleNumber : femaleNumber // ignore: cast_nullable_to_non_nullable
as int?,ruleVoList: null == ruleVoList ? _self.ruleVoList : ruleVoList // ignore: cast_nullable_to_non_nullable
as List<EnrollmentOption>,examined: freezed == examined ? _self.examined : examined // ignore: cast_nullable_to_non_nullable
as int?,plate: freezed == plate ? _self.plate : plate // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [EnrollmentTypeInfo].
extension EnrollmentTypeInfoPatterns on EnrollmentTypeInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EnrollmentTypeInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EnrollmentTypeInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EnrollmentTypeInfo value)  $default,){
final _that = this;
switch (_that) {
case _EnrollmentTypeInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EnrollmentTypeInfo value)?  $default,){
final _that = this;
switch (_that) {
case _EnrollmentTypeInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _nullableInt)  int? countNumber, @JsonKey(fromJson: _nullableInt)  int? personalNumber, @JsonKey(fromJson: _nullableInt)  int? teamTotalNumber, @JsonKey(fromJson: _nullableInt)  int? teamNumber, @JsonKey(fromJson: _nullableInt)  int? teamMemberNumber, @JsonKey(fromJson: _nullableInt)  int? attendNumber, @JsonKey(fromJson: _nullableInt)  int? viewNumber, @JsonKey(fromJson: _nullableInt)  int? maleNumber, @JsonKey(fromJson: _nullableInt)  int? femaleNumber,  List<EnrollmentOption> ruleVoList, @JsonKey(fromJson: _nullableInt)  int? examined, @JsonKey(fromJson: _nullableInt)  int? plate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EnrollmentTypeInfo() when $default != null:
return $default(_that.countNumber,_that.personalNumber,_that.teamTotalNumber,_that.teamNumber,_that.teamMemberNumber,_that.attendNumber,_that.viewNumber,_that.maleNumber,_that.femaleNumber,_that.ruleVoList,_that.examined,_that.plate);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _nullableInt)  int? countNumber, @JsonKey(fromJson: _nullableInt)  int? personalNumber, @JsonKey(fromJson: _nullableInt)  int? teamTotalNumber, @JsonKey(fromJson: _nullableInt)  int? teamNumber, @JsonKey(fromJson: _nullableInt)  int? teamMemberNumber, @JsonKey(fromJson: _nullableInt)  int? attendNumber, @JsonKey(fromJson: _nullableInt)  int? viewNumber, @JsonKey(fromJson: _nullableInt)  int? maleNumber, @JsonKey(fromJson: _nullableInt)  int? femaleNumber,  List<EnrollmentOption> ruleVoList, @JsonKey(fromJson: _nullableInt)  int? examined, @JsonKey(fromJson: _nullableInt)  int? plate)  $default,) {final _that = this;
switch (_that) {
case _EnrollmentTypeInfo():
return $default(_that.countNumber,_that.personalNumber,_that.teamTotalNumber,_that.teamNumber,_that.teamMemberNumber,_that.attendNumber,_that.viewNumber,_that.maleNumber,_that.femaleNumber,_that.ruleVoList,_that.examined,_that.plate);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: _nullableInt)  int? countNumber, @JsonKey(fromJson: _nullableInt)  int? personalNumber, @JsonKey(fromJson: _nullableInt)  int? teamTotalNumber, @JsonKey(fromJson: _nullableInt)  int? teamNumber, @JsonKey(fromJson: _nullableInt)  int? teamMemberNumber, @JsonKey(fromJson: _nullableInt)  int? attendNumber, @JsonKey(fromJson: _nullableInt)  int? viewNumber, @JsonKey(fromJson: _nullableInt)  int? maleNumber, @JsonKey(fromJson: _nullableInt)  int? femaleNumber,  List<EnrollmentOption> ruleVoList, @JsonKey(fromJson: _nullableInt)  int? examined, @JsonKey(fromJson: _nullableInt)  int? plate)?  $default,) {final _that = this;
switch (_that) {
case _EnrollmentTypeInfo() when $default != null:
return $default(_that.countNumber,_that.personalNumber,_that.teamTotalNumber,_that.teamNumber,_that.teamMemberNumber,_that.attendNumber,_that.viewNumber,_that.maleNumber,_that.femaleNumber,_that.ruleVoList,_that.examined,_that.plate);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EnrollmentTypeInfo implements EnrollmentTypeInfo {
  const _EnrollmentTypeInfo({@JsonKey(fromJson: _nullableInt) this.countNumber, @JsonKey(fromJson: _nullableInt) this.personalNumber, @JsonKey(fromJson: _nullableInt) this.teamTotalNumber, @JsonKey(fromJson: _nullableInt) this.teamNumber, @JsonKey(fromJson: _nullableInt) this.teamMemberNumber, @JsonKey(fromJson: _nullableInt) this.attendNumber, @JsonKey(fromJson: _nullableInt) this.viewNumber, @JsonKey(fromJson: _nullableInt) this.maleNumber, @JsonKey(fromJson: _nullableInt) this.femaleNumber,  List<EnrollmentOption> ruleVoList = const <EnrollmentOption>[], @JsonKey(fromJson: _nullableInt) this.examined, @JsonKey(fromJson: _nullableInt) this.plate}): _ruleVoList = ruleVoList;
  factory _EnrollmentTypeInfo.fromJson(Map<String, dynamic> json) => _$EnrollmentTypeInfoFromJson(json);

@override@JsonKey(fromJson: _nullableInt) final  int? countNumber;
@override@JsonKey(fromJson: _nullableInt) final  int? personalNumber;
@override@JsonKey(fromJson: _nullableInt) final  int? teamTotalNumber;
@override@JsonKey(fromJson: _nullableInt) final  int? teamNumber;
@override@JsonKey(fromJson: _nullableInt) final  int? teamMemberNumber;
@override@JsonKey(fromJson: _nullableInt) final  int? attendNumber;
@override@JsonKey(fromJson: _nullableInt) final  int? viewNumber;
@override@JsonKey(fromJson: _nullableInt) final  int? maleNumber;
@override@JsonKey(fromJson: _nullableInt) final  int? femaleNumber;
 final  List<EnrollmentOption> _ruleVoList;
@override@JsonKey() List<EnrollmentOption> get ruleVoList {
  if (_ruleVoList is EqualUnmodifiableListView) return _ruleVoList;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_ruleVoList);
}

@override@JsonKey(fromJson: _nullableInt) final  int? examined;
@override@JsonKey(fromJson: _nullableInt) final  int? plate;

/// Create a copy of EnrollmentTypeInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EnrollmentTypeInfoCopyWith<_EnrollmentTypeInfo> get copyWith => __$EnrollmentTypeInfoCopyWithImpl<_EnrollmentTypeInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EnrollmentTypeInfoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EnrollmentTypeInfo&&(identical(other.countNumber, countNumber) || other.countNumber == countNumber)&&(identical(other.personalNumber, personalNumber) || other.personalNumber == personalNumber)&&(identical(other.teamTotalNumber, teamTotalNumber) || other.teamTotalNumber == teamTotalNumber)&&(identical(other.teamNumber, teamNumber) || other.teamNumber == teamNumber)&&(identical(other.teamMemberNumber, teamMemberNumber) || other.teamMemberNumber == teamMemberNumber)&&(identical(other.attendNumber, attendNumber) || other.attendNumber == attendNumber)&&(identical(other.viewNumber, viewNumber) || other.viewNumber == viewNumber)&&(identical(other.maleNumber, maleNumber) || other.maleNumber == maleNumber)&&(identical(other.femaleNumber, femaleNumber) || other.femaleNumber == femaleNumber)&&const DeepCollectionEquality().equals(other.ruleVoList, _ruleVoList)&&(identical(other.examined, examined) || other.examined == examined)&&(identical(other.plate, plate) || other.plate == plate));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,countNumber,personalNumber,teamTotalNumber,teamNumber,teamMemberNumber,attendNumber,viewNumber,maleNumber,femaleNumber,const DeepCollectionEquality().hash(_ruleVoList),examined,plate);
}

@override
String toString() {
    return 'EnrollmentTypeInfo(countNumber: $countNumber, personalNumber: $personalNumber, teamTotalNumber: $teamTotalNumber, teamNumber: $teamNumber, teamMemberNumber: $teamMemberNumber, attendNumber: $attendNumber, viewNumber: $viewNumber, maleNumber: $maleNumber, femaleNumber: $femaleNumber, ruleVoList: $ruleVoList, examined: $examined, plate: $plate)';
}


}

/// @nodoc
abstract mixin class _$EnrollmentTypeInfoCopyWith<$Res> implements $EnrollmentTypeInfoCopyWith<$Res> {
  factory _$EnrollmentTypeInfoCopyWith(_EnrollmentTypeInfo value, $Res Function(_EnrollmentTypeInfo) _then) = __$EnrollmentTypeInfoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _nullableInt) int? countNumber,@JsonKey(fromJson: _nullableInt) int? personalNumber,@JsonKey(fromJson: _nullableInt) int? teamTotalNumber,@JsonKey(fromJson: _nullableInt) int? teamNumber,@JsonKey(fromJson: _nullableInt) int? teamMemberNumber,@JsonKey(fromJson: _nullableInt) int? attendNumber,@JsonKey(fromJson: _nullableInt) int? viewNumber,@JsonKey(fromJson: _nullableInt) int? maleNumber,@JsonKey(fromJson: _nullableInt) int? femaleNumber, List<EnrollmentOption> ruleVoList,@JsonKey(fromJson: _nullableInt) int? examined,@JsonKey(fromJson: _nullableInt) int? plate
});




}
/// @nodoc
class __$EnrollmentTypeInfoCopyWithImpl<$Res>
    implements _$EnrollmentTypeInfoCopyWith<$Res> {
  __$EnrollmentTypeInfoCopyWithImpl(this._self, this._then);

  final _EnrollmentTypeInfo _self;
  final $Res Function(_EnrollmentTypeInfo) _then;

/// Create a copy of EnrollmentTypeInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? countNumber = freezed,Object? personalNumber = freezed,Object? teamTotalNumber = freezed,Object? teamNumber = freezed,Object? teamMemberNumber = freezed,Object? attendNumber = freezed,Object? viewNumber = freezed,Object? maleNumber = freezed,Object? femaleNumber = freezed,Object? ruleVoList = null,Object? examined = freezed,Object? plate = freezed,}) {
  return _then(_EnrollmentTypeInfo(
countNumber: freezed == countNumber ? _self.countNumber : countNumber // ignore: cast_nullable_to_non_nullable
as int?,personalNumber: freezed == personalNumber ? _self.personalNumber : personalNumber // ignore: cast_nullable_to_non_nullable
as int?,teamTotalNumber: freezed == teamTotalNumber ? _self.teamTotalNumber : teamTotalNumber // ignore: cast_nullable_to_non_nullable
as int?,teamNumber: freezed == teamNumber ? _self.teamNumber : teamNumber // ignore: cast_nullable_to_non_nullable
as int?,teamMemberNumber: freezed == teamMemberNumber ? _self.teamMemberNumber : teamMemberNumber // ignore: cast_nullable_to_non_nullable
as int?,attendNumber: freezed == attendNumber ? _self.attendNumber : attendNumber // ignore: cast_nullable_to_non_nullable
as int?,viewNumber: freezed == viewNumber ? _self.viewNumber : viewNumber // ignore: cast_nullable_to_non_nullable
as int?,maleNumber: freezed == maleNumber ? _self.maleNumber : maleNumber // ignore: cast_nullable_to_non_nullable
as int?,femaleNumber: freezed == femaleNumber ? _self.femaleNumber : femaleNumber // ignore: cast_nullable_to_non_nullable
as int?,ruleVoList: null == ruleVoList ? _self._ruleVoList : ruleVoList // ignore: cast_nullable_to_non_nullable
as List<EnrollmentOption>,examined: freezed == examined ? _self.examined : examined // ignore: cast_nullable_to_non_nullable
as int?,plate: freezed == plate ? _self.plate : plate // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$EnrollmentOption {

@JsonKey(fromJson: _nullableInt) int? get activityId;@JsonKey(fromJson: _requiredInt) int get role;@JsonKey(fromJson: _requiredInt) int get type;@JsonKey(fromJson: _nullableInt) int? get enrolled;@JsonKey(fromJson: _nullableInt) int? get totalNumber;@JsonKey(fromJson: _nullableInt) int? get teamSize;
/// Create a copy of EnrollmentOption
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EnrollmentOptionCopyWith<EnrollmentOption> get copyWith => _$EnrollmentOptionCopyWithImpl<EnrollmentOption>(this as EnrollmentOption, _$identity);

  /// Serializes this EnrollmentOption to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as EnrollmentOption;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EnrollmentOption&&(identical(other.activityId, _this.activityId) || other.activityId == _this.activityId)&&(identical(other.role, _this.role) || other.role == _this.role)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.enrolled, _this.enrolled) || other.enrolled == _this.enrolled)&&(identical(other.totalNumber, _this.totalNumber) || other.totalNumber == _this.totalNumber)&&(identical(other.teamSize, _this.teamSize) || other.teamSize == _this.teamSize));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as EnrollmentOption;
  return Object.hash(runtimeType,_this.activityId,_this.role,_this.type,_this.enrolled,_this.totalNumber,_this.teamSize);
}

@override
String toString() {
  final _this = this as EnrollmentOption;
  return 'EnrollmentOption(activityId: ${_this.activityId}, role: ${_this.role}, type: ${_this.type}, enrolled: ${_this.enrolled}, totalNumber: ${_this.totalNumber}, teamSize: ${_this.teamSize})';
}


}

/// @nodoc
abstract mixin class $EnrollmentOptionCopyWith<$Res>  {
  factory $EnrollmentOptionCopyWith(EnrollmentOption value, $Res Function(EnrollmentOption) _then) = _$EnrollmentOptionCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _nullableInt) int? activityId,@JsonKey(fromJson: _requiredInt) int role,@JsonKey(fromJson: _requiredInt) int type,@JsonKey(fromJson: _nullableInt) int? enrolled,@JsonKey(fromJson: _nullableInt) int? totalNumber,@JsonKey(fromJson: _nullableInt) int? teamSize
});




}
/// @nodoc
class _$EnrollmentOptionCopyWithImpl<$Res>
    implements $EnrollmentOptionCopyWith<$Res> {
  _$EnrollmentOptionCopyWithImpl(this._self, this._then);

  final EnrollmentOption _self;
  final $Res Function(EnrollmentOption) _then;

/// Create a copy of EnrollmentOption
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? activityId = freezed,Object? role = null,Object? type = null,Object? enrolled = freezed,Object? totalNumber = freezed,Object? teamSize = freezed,}) {
  return _then(EnrollmentOption(
activityId: freezed == activityId ? _self.activityId : activityId // ignore: cast_nullable_to_non_nullable
as int?,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as int,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as int,enrolled: freezed == enrolled ? _self.enrolled : enrolled // ignore: cast_nullable_to_non_nullable
as int?,totalNumber: freezed == totalNumber ? _self.totalNumber : totalNumber // ignore: cast_nullable_to_non_nullable
as int?,teamSize: freezed == teamSize ? _self.teamSize : teamSize // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [EnrollmentOption].
extension EnrollmentOptionPatterns on EnrollmentOption {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EnrollmentOption value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EnrollmentOption() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EnrollmentOption value)  $default,){
final _that = this;
switch (_that) {
case _EnrollmentOption():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EnrollmentOption value)?  $default,){
final _that = this;
switch (_that) {
case _EnrollmentOption() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _nullableInt)  int? activityId, @JsonKey(fromJson: _requiredInt)  int role, @JsonKey(fromJson: _requiredInt)  int type, @JsonKey(fromJson: _nullableInt)  int? enrolled, @JsonKey(fromJson: _nullableInt)  int? totalNumber, @JsonKey(fromJson: _nullableInt)  int? teamSize)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EnrollmentOption() when $default != null:
return $default(_that.activityId,_that.role,_that.type,_that.enrolled,_that.totalNumber,_that.teamSize);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _nullableInt)  int? activityId, @JsonKey(fromJson: _requiredInt)  int role, @JsonKey(fromJson: _requiredInt)  int type, @JsonKey(fromJson: _nullableInt)  int? enrolled, @JsonKey(fromJson: _nullableInt)  int? totalNumber, @JsonKey(fromJson: _nullableInt)  int? teamSize)  $default,) {final _that = this;
switch (_that) {
case _EnrollmentOption():
return $default(_that.activityId,_that.role,_that.type,_that.enrolled,_that.totalNumber,_that.teamSize);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: _nullableInt)  int? activityId, @JsonKey(fromJson: _requiredInt)  int role, @JsonKey(fromJson: _requiredInt)  int type, @JsonKey(fromJson: _nullableInt)  int? enrolled, @JsonKey(fromJson: _nullableInt)  int? totalNumber, @JsonKey(fromJson: _nullableInt)  int? teamSize)?  $default,) {final _that = this;
switch (_that) {
case _EnrollmentOption() when $default != null:
return $default(_that.activityId,_that.role,_that.type,_that.enrolled,_that.totalNumber,_that.teamSize);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EnrollmentOption implements EnrollmentOption {
  const _EnrollmentOption({@JsonKey(fromJson: _nullableInt) this.activityId, @JsonKey(fromJson: _requiredInt) required this.role, @JsonKey(fromJson: _requiredInt) required this.type, @JsonKey(fromJson: _nullableInt) this.enrolled, @JsonKey(fromJson: _nullableInt) this.totalNumber, @JsonKey(fromJson: _nullableInt) this.teamSize});
  factory _EnrollmentOption.fromJson(Map<String, dynamic> json) => _$EnrollmentOptionFromJson(json);

@override@JsonKey(fromJson: _nullableInt) final  int? activityId;
@override@JsonKey(fromJson: _requiredInt) final  int role;
@override@JsonKey(fromJson: _requiredInt) final  int type;
@override@JsonKey(fromJson: _nullableInt) final  int? enrolled;
@override@JsonKey(fromJson: _nullableInt) final  int? totalNumber;
@override@JsonKey(fromJson: _nullableInt) final  int? teamSize;

/// Create a copy of EnrollmentOption
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EnrollmentOptionCopyWith<_EnrollmentOption> get copyWith => __$EnrollmentOptionCopyWithImpl<_EnrollmentOption>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EnrollmentOptionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EnrollmentOption&&(identical(other.activityId, activityId) || other.activityId == activityId)&&(identical(other.role, role) || other.role == role)&&(identical(other.type, type) || other.type == type)&&(identical(other.enrolled, enrolled) || other.enrolled == enrolled)&&(identical(other.totalNumber, totalNumber) || other.totalNumber == totalNumber)&&(identical(other.teamSize, teamSize) || other.teamSize == teamSize));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,activityId,role,type,enrolled,totalNumber,teamSize);
}

@override
String toString() {
    return 'EnrollmentOption(activityId: $activityId, role: $role, type: $type, enrolled: $enrolled, totalNumber: $totalNumber, teamSize: $teamSize)';
}


}

/// @nodoc
abstract mixin class _$EnrollmentOptionCopyWith<$Res> implements $EnrollmentOptionCopyWith<$Res> {
  factory _$EnrollmentOptionCopyWith(_EnrollmentOption value, $Res Function(_EnrollmentOption) _then) = __$EnrollmentOptionCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _nullableInt) int? activityId,@JsonKey(fromJson: _requiredInt) int role,@JsonKey(fromJson: _requiredInt) int type,@JsonKey(fromJson: _nullableInt) int? enrolled,@JsonKey(fromJson: _nullableInt) int? totalNumber,@JsonKey(fromJson: _nullableInt) int? teamSize
});




}
/// @nodoc
class __$EnrollmentOptionCopyWithImpl<$Res>
    implements _$EnrollmentOptionCopyWith<$Res> {
  __$EnrollmentOptionCopyWithImpl(this._self, this._then);

  final _EnrollmentOption _self;
  final $Res Function(_EnrollmentOption) _then;

/// Create a copy of EnrollmentOption
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? activityId = freezed,Object? role = null,Object? type = null,Object? enrolled = freezed,Object? totalNumber = freezed,Object? teamSize = freezed,}) {
  return _then(_EnrollmentOption(
activityId: freezed == activityId ? _self.activityId : activityId // ignore: cast_nullable_to_non_nullable
as int?,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as int,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as int,enrolled: freezed == enrolled ? _self.enrolled : enrolled // ignore: cast_nullable_to_non_nullable
as int?,totalNumber: freezed == totalNumber ? _self.totalNumber : totalNumber // ignore: cast_nullable_to_non_nullable
as int?,teamSize: freezed == teamSize ? _self.teamSize : teamSize // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
