// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'schedule_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TermInfo {

@JsonKey(name: 'school_year_info') String get schoolYear;@JsonKey(name: 'school_year_term') int get term;@JsonKey(name: 'class_schedule_start_time') String get startDate;
/// Create a copy of TermInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TermInfoCopyWith<TermInfo> get copyWith => _$TermInfoCopyWithImpl<TermInfo>(this as TermInfo, _$identity);

  /// Serializes this TermInfo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TermInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TermInfo&&(identical(other.schoolYear, _this.schoolYear) || other.schoolYear == _this.schoolYear)&&(identical(other.term, _this.term) || other.term == _this.term)&&(identical(other.startDate, _this.startDate) || other.startDate == _this.startDate));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TermInfo;
  return Object.hash(runtimeType,_this.schoolYear,_this.term,_this.startDate);
}

@override
String toString() {
  final _this = this as TermInfo;
  return 'TermInfo(schoolYear: ${_this.schoolYear}, term: ${_this.term}, startDate: ${_this.startDate})';
}


}

/// @nodoc
abstract mixin class $TermInfoCopyWith<$Res>  {
  factory $TermInfoCopyWith(TermInfo value, $Res Function(TermInfo) _then) = _$TermInfoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'school_year_info') String schoolYear,@JsonKey(name: 'school_year_term') int term,@JsonKey(name: 'class_schedule_start_time') String startDate
});




}
/// @nodoc
class _$TermInfoCopyWithImpl<$Res>
    implements $TermInfoCopyWith<$Res> {
  _$TermInfoCopyWithImpl(this._self, this._then);

  final TermInfo _self;
  final $Res Function(TermInfo) _then;

/// Create a copy of TermInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? schoolYear = null,Object? term = null,Object? startDate = null,}) {
  return _then(TermInfo(
schoolYear: null == schoolYear ? _self.schoolYear : schoolYear // ignore: cast_nullable_to_non_nullable
as String,term: null == term ? _self.term : term // ignore: cast_nullable_to_non_nullable
as int,startDate: null == startDate ? _self.startDate : startDate // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [TermInfo].
extension TermInfoPatterns on TermInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TermInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TermInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TermInfo value)  $default,){
final _that = this;
switch (_that) {
case _TermInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TermInfo value)?  $default,){
final _that = this;
switch (_that) {
case _TermInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'school_year_info')  String schoolYear, @JsonKey(name: 'school_year_term')  int term, @JsonKey(name: 'class_schedule_start_time')  String startDate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TermInfo() when $default != null:
return $default(_that.schoolYear,_that.term,_that.startDate);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'school_year_info')  String schoolYear, @JsonKey(name: 'school_year_term')  int term, @JsonKey(name: 'class_schedule_start_time')  String startDate)  $default,) {final _that = this;
switch (_that) {
case _TermInfo():
return $default(_that.schoolYear,_that.term,_that.startDate);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'school_year_info')  String schoolYear, @JsonKey(name: 'school_year_term')  int term, @JsonKey(name: 'class_schedule_start_time')  String startDate)?  $default,) {final _that = this;
switch (_that) {
case _TermInfo() when $default != null:
return $default(_that.schoolYear,_that.term,_that.startDate);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TermInfo implements TermInfo {
  const _TermInfo({@JsonKey(name: 'school_year_info') required this.schoolYear, @JsonKey(name: 'school_year_term') required this.term, @JsonKey(name: 'class_schedule_start_time') required this.startDate});
  factory _TermInfo.fromJson(Map<String, dynamic> json) => _$TermInfoFromJson(json);

@override@JsonKey(name: 'school_year_info') final  String schoolYear;
@override@JsonKey(name: 'school_year_term') final  int term;
@override@JsonKey(name: 'class_schedule_start_time') final  String startDate;

/// Create a copy of TermInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TermInfoCopyWith<_TermInfo> get copyWith => __$TermInfoCopyWithImpl<_TermInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TermInfoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TermInfo&&(identical(other.schoolYear, schoolYear) || other.schoolYear == schoolYear)&&(identical(other.term, term) || other.term == term)&&(identical(other.startDate, startDate) || other.startDate == startDate));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,schoolYear,term,startDate);
}

@override
String toString() {
    return 'TermInfo(schoolYear: $schoolYear, term: $term, startDate: $startDate)';
}


}

/// @nodoc
abstract mixin class _$TermInfoCopyWith<$Res> implements $TermInfoCopyWith<$Res> {
  factory _$TermInfoCopyWith(_TermInfo value, $Res Function(_TermInfo) _then) = __$TermInfoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'school_year_info') String schoolYear,@JsonKey(name: 'school_year_term') int term,@JsonKey(name: 'class_schedule_start_time') String startDate
});




}
/// @nodoc
class __$TermInfoCopyWithImpl<$Res>
    implements _$TermInfoCopyWith<$Res> {
  __$TermInfoCopyWithImpl(this._self, this._then);

  final _TermInfo _self;
  final $Res Function(_TermInfo) _then;

/// Create a copy of TermInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? schoolYear = null,Object? term = null,Object? startDate = null,}) {
  return _then(_TermInfo(
schoolYear: null == schoolYear ? _self.schoolYear : schoolYear // ignore: cast_nullable_to_non_nullable
as String,term: null == term ? _self.term : term // ignore: cast_nullable_to_non_nullable
as int,startDate: null == startDate ? _self.startDate : startDate // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SchoolCourse {

@JsonKey(name: 'course_name') String get name;@JsonKey(name: 'class_location') String get location;@JsonKey(name: 'teacher_name') String get teacher;@JsonKey(name: 'class_collection_name') String get classes; int get x; int get y; List<int> get z;
/// Create a copy of SchoolCourse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SchoolCourseCopyWith<SchoolCourse> get copyWith => _$SchoolCourseCopyWithImpl<SchoolCourse>(this as SchoolCourse, _$identity);

  /// Serializes this SchoolCourse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SchoolCourse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SchoolCourse&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.location, _this.location) || other.location == _this.location)&&(identical(other.teacher, _this.teacher) || other.teacher == _this.teacher)&&(identical(other.classes, _this.classes) || other.classes == _this.classes)&&(identical(other.x, _this.x) || other.x == _this.x)&&(identical(other.y, _this.y) || other.y == _this.y)&&const DeepCollectionEquality().equals(other.z, _this.z));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SchoolCourse;
  return Object.hash(runtimeType,_this.name,_this.location,_this.teacher,_this.classes,_this.x,_this.y,const DeepCollectionEquality().hash(_this.z));
}

@override
String toString() {
  final _this = this as SchoolCourse;
  return 'SchoolCourse(name: ${_this.name}, location: ${_this.location}, teacher: ${_this.teacher}, classes: ${_this.classes}, x: ${_this.x}, y: ${_this.y}, z: ${_this.z})';
}


}

/// @nodoc
abstract mixin class $SchoolCourseCopyWith<$Res>  {
  factory $SchoolCourseCopyWith(SchoolCourse value, $Res Function(SchoolCourse) _then) = _$SchoolCourseCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'course_name') String name,@JsonKey(name: 'class_location') String location,@JsonKey(name: 'teacher_name') String teacher,@JsonKey(name: 'class_collection_name') String classes, int x, int y, List<int> z
});




}
/// @nodoc
class _$SchoolCourseCopyWithImpl<$Res>
    implements $SchoolCourseCopyWith<$Res> {
  _$SchoolCourseCopyWithImpl(this._self, this._then);

  final SchoolCourse _self;
  final $Res Function(SchoolCourse) _then;

/// Create a copy of SchoolCourse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? location = null,Object? teacher = null,Object? classes = null,Object? x = null,Object? y = null,Object? z = null,}) {
  return _then(SchoolCourse(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String,teacher: null == teacher ? _self.teacher : teacher // ignore: cast_nullable_to_non_nullable
as String,classes: null == classes ? _self.classes : classes // ignore: cast_nullable_to_non_nullable
as String,x: null == x ? _self.x : x // ignore: cast_nullable_to_non_nullable
as int,y: null == y ? _self.y : y // ignore: cast_nullable_to_non_nullable
as int,z: null == z ? _self.z : z // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}

}


/// Adds pattern-matching-related methods to [SchoolCourse].
extension SchoolCoursePatterns on SchoolCourse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SchoolCourse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SchoolCourse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SchoolCourse value)  $default,){
final _that = this;
switch (_that) {
case _SchoolCourse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SchoolCourse value)?  $default,){
final _that = this;
switch (_that) {
case _SchoolCourse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'course_name')  String name, @JsonKey(name: 'class_location')  String location, @JsonKey(name: 'teacher_name')  String teacher, @JsonKey(name: 'class_collection_name')  String classes,  int x,  int y,  List<int> z)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SchoolCourse() when $default != null:
return $default(_that.name,_that.location,_that.teacher,_that.classes,_that.x,_that.y,_that.z);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'course_name')  String name, @JsonKey(name: 'class_location')  String location, @JsonKey(name: 'teacher_name')  String teacher, @JsonKey(name: 'class_collection_name')  String classes,  int x,  int y,  List<int> z)  $default,) {final _that = this;
switch (_that) {
case _SchoolCourse():
return $default(_that.name,_that.location,_that.teacher,_that.classes,_that.x,_that.y,_that.z);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'course_name')  String name, @JsonKey(name: 'class_location')  String location, @JsonKey(name: 'teacher_name')  String teacher, @JsonKey(name: 'class_collection_name')  String classes,  int x,  int y,  List<int> z)?  $default,) {final _that = this;
switch (_that) {
case _SchoolCourse() when $default != null:
return $default(_that.name,_that.location,_that.teacher,_that.classes,_that.x,_that.y,_that.z);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SchoolCourse implements SchoolCourse {
  const _SchoolCourse({@JsonKey(name: 'course_name') required this.name, @JsonKey(name: 'class_location') required this.location, @JsonKey(name: 'teacher_name') required this.teacher, @JsonKey(name: 'class_collection_name') required this.classes, required this.x, required this.y, required  List<int> z}): _z = z;
  factory _SchoolCourse.fromJson(Map<String, dynamic> json) => _$SchoolCourseFromJson(json);

@override@JsonKey(name: 'course_name') final  String name;
@override@JsonKey(name: 'class_location') final  String location;
@override@JsonKey(name: 'teacher_name') final  String teacher;
@override@JsonKey(name: 'class_collection_name') final  String classes;
@override final  int x;
@override final  int y;
 final  List<int> _z;
@override List<int> get z {
  if (_z is EqualUnmodifiableListView) return _z;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_z);
}


/// Create a copy of SchoolCourse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SchoolCourseCopyWith<_SchoolCourse> get copyWith => __$SchoolCourseCopyWithImpl<_SchoolCourse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SchoolCourseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SchoolCourse&&(identical(other.name, name) || other.name == name)&&(identical(other.location, location) || other.location == location)&&(identical(other.teacher, teacher) || other.teacher == teacher)&&(identical(other.classes, classes) || other.classes == classes)&&(identical(other.x, x) || other.x == x)&&(identical(other.y, y) || other.y == y)&&const DeepCollectionEquality().equals(other.z, _z));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,location,teacher,classes,x,y,const DeepCollectionEquality().hash(_z));
}

@override
String toString() {
    return 'SchoolCourse(name: $name, location: $location, teacher: $teacher, classes: $classes, x: $x, y: $y, z: $z)';
}


}

/// @nodoc
abstract mixin class _$SchoolCourseCopyWith<$Res> implements $SchoolCourseCopyWith<$Res> {
  factory _$SchoolCourseCopyWith(_SchoolCourse value, $Res Function(_SchoolCourse) _then) = __$SchoolCourseCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'course_name') String name,@JsonKey(name: 'class_location') String location,@JsonKey(name: 'teacher_name') String teacher,@JsonKey(name: 'class_collection_name') String classes, int x, int y, List<int> z
});




}
/// @nodoc
class __$SchoolCourseCopyWithImpl<$Res>
    implements _$SchoolCourseCopyWith<$Res> {
  __$SchoolCourseCopyWithImpl(this._self, this._then);

  final _SchoolCourse _self;
  final $Res Function(_SchoolCourse) _then;

/// Create a copy of SchoolCourse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? location = null,Object? teacher = null,Object? classes = null,Object? x = null,Object? y = null,Object? z = null,}) {
  return _then(_SchoolCourse(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String,teacher: null == teacher ? _self.teacher : teacher // ignore: cast_nullable_to_non_nullable
as String,classes: null == classes ? _self.classes : classes // ignore: cast_nullable_to_non_nullable
as String,x: null == x ? _self.x : x // ignore: cast_nullable_to_non_nullable
as int,y: null == y ? _self.y : y // ignore: cast_nullable_to_non_nullable
as int,z: null == z ? _self._z : z // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}


}


/// @nodoc
mixin _$UserSchedule {

@JsonKey(name: 'schedule_id') int get id; String get title; String get location; String get details; int get x; int get y; List<int> get z;
/// Create a copy of UserSchedule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserScheduleCopyWith<UserSchedule> get copyWith => _$UserScheduleCopyWithImpl<UserSchedule>(this as UserSchedule, _$identity);

  /// Serializes this UserSchedule to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserSchedule;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserSchedule&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.location, _this.location) || other.location == _this.location)&&(identical(other.details, _this.details) || other.details == _this.details)&&(identical(other.x, _this.x) || other.x == _this.x)&&(identical(other.y, _this.y) || other.y == _this.y)&&const DeepCollectionEquality().equals(other.z, _this.z));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserSchedule;
  return Object.hash(runtimeType,_this.id,_this.title,_this.location,_this.details,_this.x,_this.y,const DeepCollectionEquality().hash(_this.z));
}

@override
String toString() {
  final _this = this as UserSchedule;
  return 'UserSchedule(id: ${_this.id}, title: ${_this.title}, location: ${_this.location}, details: ${_this.details}, x: ${_this.x}, y: ${_this.y}, z: ${_this.z})';
}


}

/// @nodoc
abstract mixin class $UserScheduleCopyWith<$Res>  {
  factory $UserScheduleCopyWith(UserSchedule value, $Res Function(UserSchedule) _then) = _$UserScheduleCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'schedule_id') int id, String title, String location, String details, int x, int y, List<int> z
});




}
/// @nodoc
class _$UserScheduleCopyWithImpl<$Res>
    implements $UserScheduleCopyWith<$Res> {
  _$UserScheduleCopyWithImpl(this._self, this._then);

  final UserSchedule _self;
  final $Res Function(UserSchedule) _then;

/// Create a copy of UserSchedule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? location = null,Object? details = null,Object? x = null,Object? y = null,Object? z = null,}) {
  return _then(UserSchedule(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String,details: null == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String,x: null == x ? _self.x : x // ignore: cast_nullable_to_non_nullable
as int,y: null == y ? _self.y : y // ignore: cast_nullable_to_non_nullable
as int,z: null == z ? _self.z : z // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}

}


/// Adds pattern-matching-related methods to [UserSchedule].
extension UserSchedulePatterns on UserSchedule {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserSchedule value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserSchedule() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserSchedule value)  $default,){
final _that = this;
switch (_that) {
case _UserSchedule():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserSchedule value)?  $default,){
final _that = this;
switch (_that) {
case _UserSchedule() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'schedule_id')  int id,  String title,  String location,  String details,  int x,  int y,  List<int> z)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserSchedule() when $default != null:
return $default(_that.id,_that.title,_that.location,_that.details,_that.x,_that.y,_that.z);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'schedule_id')  int id,  String title,  String location,  String details,  int x,  int y,  List<int> z)  $default,) {final _that = this;
switch (_that) {
case _UserSchedule():
return $default(_that.id,_that.title,_that.location,_that.details,_that.x,_that.y,_that.z);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'schedule_id')  int id,  String title,  String location,  String details,  int x,  int y,  List<int> z)?  $default,) {final _that = this;
switch (_that) {
case _UserSchedule() when $default != null:
return $default(_that.id,_that.title,_that.location,_that.details,_that.x,_that.y,_that.z);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserSchedule implements UserSchedule {
  const _UserSchedule({@JsonKey(name: 'schedule_id') required this.id, required this.title, required this.location, required this.details, required this.x, required this.y, required  List<int> z}): _z = z;
  factory _UserSchedule.fromJson(Map<String, dynamic> json) => _$UserScheduleFromJson(json);

@override@JsonKey(name: 'schedule_id') final  int id;
@override final  String title;
@override final  String location;
@override final  String details;
@override final  int x;
@override final  int y;
 final  List<int> _z;
@override List<int> get z {
  if (_z is EqualUnmodifiableListView) return _z;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_z);
}


/// Create a copy of UserSchedule
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserScheduleCopyWith<_UserSchedule> get copyWith => __$UserScheduleCopyWithImpl<_UserSchedule>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserScheduleToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserSchedule&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.location, location) || other.location == location)&&(identical(other.details, details) || other.details == details)&&(identical(other.x, x) || other.x == x)&&(identical(other.y, y) || other.y == y)&&const DeepCollectionEquality().equals(other.z, _z));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,location,details,x,y,const DeepCollectionEquality().hash(_z));
}

@override
String toString() {
    return 'UserSchedule(id: $id, title: $title, location: $location, details: $details, x: $x, y: $y, z: $z)';
}


}

/// @nodoc
abstract mixin class _$UserScheduleCopyWith<$Res> implements $UserScheduleCopyWith<$Res> {
  factory _$UserScheduleCopyWith(_UserSchedule value, $Res Function(_UserSchedule) _then) = __$UserScheduleCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'schedule_id') int id, String title, String location, String details, int x, int y, List<int> z
});




}
/// @nodoc
class __$UserScheduleCopyWithImpl<$Res>
    implements _$UserScheduleCopyWith<$Res> {
  __$UserScheduleCopyWithImpl(this._self, this._then);

  final _UserSchedule _self;
  final $Res Function(_UserSchedule) _then;

/// Create a copy of UserSchedule
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? location = null,Object? details = null,Object? x = null,Object? y = null,Object? z = null,}) {
  return _then(_UserSchedule(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String,details: null == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String,x: null == x ? _self.x : x // ignore: cast_nullable_to_non_nullable
as int,y: null == y ? _self.y : y // ignore: cast_nullable_to_non_nullable
as int,z: null == z ? _self._z : z // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}


}

// dart format on
