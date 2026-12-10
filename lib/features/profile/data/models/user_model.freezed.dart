// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserLabel {

 int? get id; String? get name; String? get businessId;
/// Create a copy of UserLabel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserLabelCopyWith<UserLabel> get copyWith => _$UserLabelCopyWithImpl<UserLabel>(this as UserLabel, _$identity);

  /// Serializes this UserLabel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserLabel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserLabel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.businessId, _this.businessId) || other.businessId == _this.businessId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserLabel;
  return Object.hash(runtimeType,_this.id,_this.name,_this.businessId);
}

@override
String toString() {
  final _this = this as UserLabel;
  return 'UserLabel(id: ${_this.id}, name: ${_this.name}, businessId: ${_this.businessId})';
}


}

/// @nodoc
abstract mixin class $UserLabelCopyWith<$Res>  {
  factory $UserLabelCopyWith(UserLabel value, $Res Function(UserLabel) _then) = _$UserLabelCopyWithImpl;
@useResult
$Res call({
 int? id, String? name, String? businessId
});




}
/// @nodoc
class _$UserLabelCopyWithImpl<$Res>
    implements $UserLabelCopyWith<$Res> {
  _$UserLabelCopyWithImpl(this._self, this._then);

  final UserLabel _self;
  final $Res Function(UserLabel) _then;

/// Create a copy of UserLabel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = freezed,Object? businessId = freezed,}) {
  return _then(UserLabel(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,businessId: freezed == businessId ? _self.businessId : businessId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [UserLabel].
extension UserLabelPatterns on UserLabel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserLabel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserLabel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserLabel value)  $default,){
final _that = this;
switch (_that) {
case _UserLabel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserLabel value)?  $default,){
final _that = this;
switch (_that) {
case _UserLabel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  String? name,  String? businessId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserLabel() when $default != null:
return $default(_that.id,_that.name,_that.businessId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  String? name,  String? businessId)  $default,) {final _that = this;
switch (_that) {
case _UserLabel():
return $default(_that.id,_that.name,_that.businessId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  String? name,  String? businessId)?  $default,) {final _that = this;
switch (_that) {
case _UserLabel() when $default != null:
return $default(_that.id,_that.name,_that.businessId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserLabel implements UserLabel {
  const _UserLabel({this.id, this.name, this.businessId});
  factory _UserLabel.fromJson(Map<String, dynamic> json) => _$UserLabelFromJson(json);

@override final  int? id;
@override final  String? name;
@override final  String? businessId;

/// Create a copy of UserLabel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserLabelCopyWith<_UserLabel> get copyWith => __$UserLabelCopyWithImpl<_UserLabel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserLabelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserLabel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.businessId, businessId) || other.businessId == businessId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,businessId);
}

@override
String toString() {
    return 'UserLabel(id: $id, name: $name, businessId: $businessId)';
}


}

/// @nodoc
abstract mixin class _$UserLabelCopyWith<$Res> implements $UserLabelCopyWith<$Res> {
  factory _$UserLabelCopyWith(_UserLabel value, $Res Function(_UserLabel) _then) = __$UserLabelCopyWithImpl;
@override @useResult
$Res call({
 int? id, String? name, String? businessId
});




}
/// @nodoc
class __$UserLabelCopyWithImpl<$Res>
    implements _$UserLabelCopyWith<$Res> {
  __$UserLabelCopyWithImpl(this._self, this._then);

  final _UserLabel _self;
  final $Res Function(_UserLabel) _then;

/// Create a copy of UserLabel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? name = freezed,Object? businessId = freezed,}) {
  return _then(_UserLabel(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,businessId: freezed == businessId ? _self.businessId : businessId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$UserModel {

 String? get avatar; int? get binded; int? get classId; String? get className; int? get collegeId; String? get collegeName; String? get email; int? get id; int? get majorId; String? get majorName; String? get name; String? get openId; String? get maskedPhoneNumber; String? get encryptedPhoneNumber; int? get schoolId; String? get schoolName; int? get startYear; String? get studyNumber; String? get takeJob; String? get teacherId; String? get teacherName; int? get type; int? get userId; String? get userName; String? get workNumber; int? get sex; String? get birthday; int? get education; String? get educationName; bool? get isSetPassword; List<UserLabel> get labelList; String? get academyName; List<dynamic> get roles; int? get isGraduated;
/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserModelCopyWith<UserModel> get copyWith => _$UserModelCopyWithImpl<UserModel>(this as UserModel, _$identity);

  /// Serializes this UserModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserModel&&(identical(other.avatar, _this.avatar) || other.avatar == _this.avatar)&&(identical(other.binded, _this.binded) || other.binded == _this.binded)&&(identical(other.classId, _this.classId) || other.classId == _this.classId)&&(identical(other.className, _this.className) || other.className == _this.className)&&(identical(other.collegeId, _this.collegeId) || other.collegeId == _this.collegeId)&&(identical(other.collegeName, _this.collegeName) || other.collegeName == _this.collegeName)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.majorId, _this.majorId) || other.majorId == _this.majorId)&&(identical(other.majorName, _this.majorName) || other.majorName == _this.majorName)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.openId, _this.openId) || other.openId == _this.openId)&&(identical(other.maskedPhoneNumber, _this.maskedPhoneNumber) || other.maskedPhoneNumber == _this.maskedPhoneNumber)&&(identical(other.encryptedPhoneNumber, _this.encryptedPhoneNumber) || other.encryptedPhoneNumber == _this.encryptedPhoneNumber)&&(identical(other.schoolId, _this.schoolId) || other.schoolId == _this.schoolId)&&(identical(other.schoolName, _this.schoolName) || other.schoolName == _this.schoolName)&&(identical(other.startYear, _this.startYear) || other.startYear == _this.startYear)&&(identical(other.studyNumber, _this.studyNumber) || other.studyNumber == _this.studyNumber)&&(identical(other.takeJob, _this.takeJob) || other.takeJob == _this.takeJob)&&(identical(other.teacherId, _this.teacherId) || other.teacherId == _this.teacherId)&&(identical(other.teacherName, _this.teacherName) || other.teacherName == _this.teacherName)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.userName, _this.userName) || other.userName == _this.userName)&&(identical(other.workNumber, _this.workNumber) || other.workNumber == _this.workNumber)&&(identical(other.sex, _this.sex) || other.sex == _this.sex)&&(identical(other.birthday, _this.birthday) || other.birthday == _this.birthday)&&(identical(other.education, _this.education) || other.education == _this.education)&&(identical(other.educationName, _this.educationName) || other.educationName == _this.educationName)&&(identical(other.isSetPassword, _this.isSetPassword) || other.isSetPassword == _this.isSetPassword)&&const DeepCollectionEquality().equals(other.labelList, _this.labelList)&&(identical(other.academyName, _this.academyName) || other.academyName == _this.academyName)&&const DeepCollectionEquality().equals(other.roles, _this.roles)&&(identical(other.isGraduated, _this.isGraduated) || other.isGraduated == _this.isGraduated));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserModel;
  return Object.hashAll([runtimeType,_this.avatar,_this.binded,_this.classId,_this.className,_this.collegeId,_this.collegeName,_this.email,_this.id,_this.majorId,_this.majorName,_this.name,_this.openId,_this.maskedPhoneNumber,_this.encryptedPhoneNumber,_this.schoolId,_this.schoolName,_this.startYear,_this.studyNumber,_this.takeJob,_this.teacherId,_this.teacherName,_this.type,_this.userId,_this.userName,_this.workNumber,_this.sex,_this.birthday,_this.education,_this.educationName,_this.isSetPassword,const DeepCollectionEquality().hash(_this.labelList),_this.academyName,const DeepCollectionEquality().hash(_this.roles),_this.isGraduated]);
}

@override
String toString() {
  final _this = this as UserModel;
  return 'UserModel(avatar: ${_this.avatar}, binded: ${_this.binded}, classId: ${_this.classId}, className: ${_this.className}, collegeId: ${_this.collegeId}, collegeName: ${_this.collegeName}, email: ${_this.email}, id: ${_this.id}, majorId: ${_this.majorId}, majorName: ${_this.majorName}, name: ${_this.name}, openId: ${_this.openId}, maskedPhoneNumber: ${_this.maskedPhoneNumber}, encryptedPhoneNumber: ${_this.encryptedPhoneNumber}, schoolId: ${_this.schoolId}, schoolName: ${_this.schoolName}, startYear: ${_this.startYear}, studyNumber: ${_this.studyNumber}, takeJob: ${_this.takeJob}, teacherId: ${_this.teacherId}, teacherName: ${_this.teacherName}, type: ${_this.type}, userId: ${_this.userId}, userName: ${_this.userName}, workNumber: ${_this.workNumber}, sex: ${_this.sex}, birthday: ${_this.birthday}, education: ${_this.education}, educationName: ${_this.educationName}, isSetPassword: ${_this.isSetPassword}, labelList: ${_this.labelList}, academyName: ${_this.academyName}, roles: ${_this.roles}, isGraduated: ${_this.isGraduated})';
}


}

/// @nodoc
abstract mixin class $UserModelCopyWith<$Res>  {
  factory $UserModelCopyWith(UserModel value, $Res Function(UserModel) _then) = _$UserModelCopyWithImpl;
@useResult
$Res call({
 String? avatar, int? binded, int? classId, String? className, int? collegeId, String? collegeName, String? email, int? id, int? majorId, String? majorName, String? name, String? openId, String? maskedPhoneNumber, String? encryptedPhoneNumber, int? schoolId, String? schoolName, int? startYear, String? studyNumber, String? takeJob, String? teacherId, String? teacherName, int? type, int? userId, String? userName, String? workNumber, int? sex, String? birthday, int? education, String? educationName, bool? isSetPassword, List<UserLabel> labelList, String? academyName, List<dynamic> roles, int? isGraduated
});




}
/// @nodoc
class _$UserModelCopyWithImpl<$Res>
    implements $UserModelCopyWith<$Res> {
  _$UserModelCopyWithImpl(this._self, this._then);

  final UserModel _self;
  final $Res Function(UserModel) _then;

/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? avatar = freezed,Object? binded = freezed,Object? classId = freezed,Object? className = freezed,Object? collegeId = freezed,Object? collegeName = freezed,Object? email = freezed,Object? id = freezed,Object? majorId = freezed,Object? majorName = freezed,Object? name = freezed,Object? openId = freezed,Object? maskedPhoneNumber = freezed,Object? encryptedPhoneNumber = freezed,Object? schoolId = freezed,Object? schoolName = freezed,Object? startYear = freezed,Object? studyNumber = freezed,Object? takeJob = freezed,Object? teacherId = freezed,Object? teacherName = freezed,Object? type = freezed,Object? userId = freezed,Object? userName = freezed,Object? workNumber = freezed,Object? sex = freezed,Object? birthday = freezed,Object? education = freezed,Object? educationName = freezed,Object? isSetPassword = freezed,Object? labelList = null,Object? academyName = freezed,Object? roles = null,Object? isGraduated = freezed,}) {
  return _then(UserModel(
avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,binded: freezed == binded ? _self.binded : binded // ignore: cast_nullable_to_non_nullable
as int?,classId: freezed == classId ? _self.classId : classId // ignore: cast_nullable_to_non_nullable
as int?,className: freezed == className ? _self.className : className // ignore: cast_nullable_to_non_nullable
as String?,collegeId: freezed == collegeId ? _self.collegeId : collegeId // ignore: cast_nullable_to_non_nullable
as int?,collegeName: freezed == collegeName ? _self.collegeName : collegeName // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,majorId: freezed == majorId ? _self.majorId : majorId // ignore: cast_nullable_to_non_nullable
as int?,majorName: freezed == majorName ? _self.majorName : majorName // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,openId: freezed == openId ? _self.openId : openId // ignore: cast_nullable_to_non_nullable
as String?,maskedPhoneNumber: freezed == maskedPhoneNumber ? _self.maskedPhoneNumber : maskedPhoneNumber // ignore: cast_nullable_to_non_nullable
as String?,encryptedPhoneNumber: freezed == encryptedPhoneNumber ? _self.encryptedPhoneNumber : encryptedPhoneNumber // ignore: cast_nullable_to_non_nullable
as String?,schoolId: freezed == schoolId ? _self.schoolId : schoolId // ignore: cast_nullable_to_non_nullable
as int?,schoolName: freezed == schoolName ? _self.schoolName : schoolName // ignore: cast_nullable_to_non_nullable
as String?,startYear: freezed == startYear ? _self.startYear : startYear // ignore: cast_nullable_to_non_nullable
as int?,studyNumber: freezed == studyNumber ? _self.studyNumber : studyNumber // ignore: cast_nullable_to_non_nullable
as String?,takeJob: freezed == takeJob ? _self.takeJob : takeJob // ignore: cast_nullable_to_non_nullable
as String?,teacherId: freezed == teacherId ? _self.teacherId : teacherId // ignore: cast_nullable_to_non_nullable
as String?,teacherName: freezed == teacherName ? _self.teacherName : teacherName // ignore: cast_nullable_to_non_nullable
as String?,type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as int?,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as int?,userName: freezed == userName ? _self.userName : userName // ignore: cast_nullable_to_non_nullable
as String?,workNumber: freezed == workNumber ? _self.workNumber : workNumber // ignore: cast_nullable_to_non_nullable
as String?,sex: freezed == sex ? _self.sex : sex // ignore: cast_nullable_to_non_nullable
as int?,birthday: freezed == birthday ? _self.birthday : birthday // ignore: cast_nullable_to_non_nullable
as String?,education: freezed == education ? _self.education : education // ignore: cast_nullable_to_non_nullable
as int?,educationName: freezed == educationName ? _self.educationName : educationName // ignore: cast_nullable_to_non_nullable
as String?,isSetPassword: freezed == isSetPassword ? _self.isSetPassword : isSetPassword // ignore: cast_nullable_to_non_nullable
as bool?,labelList: null == labelList ? _self.labelList : labelList // ignore: cast_nullable_to_non_nullable
as List<UserLabel>,academyName: freezed == academyName ? _self.academyName : academyName // ignore: cast_nullable_to_non_nullable
as String?,roles: null == roles ? _self.roles : roles // ignore: cast_nullable_to_non_nullable
as List<dynamic>,isGraduated: freezed == isGraduated ? _self.isGraduated : isGraduated // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [UserModel].
extension UserModelPatterns on UserModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserModel value)  $default,){
final _that = this;
switch (_that) {
case _UserModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserModel value)?  $default,){
final _that = this;
switch (_that) {
case _UserModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? avatar,  int? binded,  int? classId,  String? className,  int? collegeId,  String? collegeName,  String? email,  int? id,  int? majorId,  String? majorName,  String? name,  String? openId,  String? maskedPhoneNumber,  String? encryptedPhoneNumber,  int? schoolId,  String? schoolName,  int? startYear,  String? studyNumber,  String? takeJob,  String? teacherId,  String? teacherName,  int? type,  int? userId,  String? userName,  String? workNumber,  int? sex,  String? birthday,  int? education,  String? educationName,  bool? isSetPassword,  List<UserLabel> labelList,  String? academyName,  List<dynamic> roles,  int? isGraduated)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserModel() when $default != null:
return $default(_that.avatar,_that.binded,_that.classId,_that.className,_that.collegeId,_that.collegeName,_that.email,_that.id,_that.majorId,_that.majorName,_that.name,_that.openId,_that.maskedPhoneNumber,_that.encryptedPhoneNumber,_that.schoolId,_that.schoolName,_that.startYear,_that.studyNumber,_that.takeJob,_that.teacherId,_that.teacherName,_that.type,_that.userId,_that.userName,_that.workNumber,_that.sex,_that.birthday,_that.education,_that.educationName,_that.isSetPassword,_that.labelList,_that.academyName,_that.roles,_that.isGraduated);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? avatar,  int? binded,  int? classId,  String? className,  int? collegeId,  String? collegeName,  String? email,  int? id,  int? majorId,  String? majorName,  String? name,  String? openId,  String? maskedPhoneNumber,  String? encryptedPhoneNumber,  int? schoolId,  String? schoolName,  int? startYear,  String? studyNumber,  String? takeJob,  String? teacherId,  String? teacherName,  int? type,  int? userId,  String? userName,  String? workNumber,  int? sex,  String? birthday,  int? education,  String? educationName,  bool? isSetPassword,  List<UserLabel> labelList,  String? academyName,  List<dynamic> roles,  int? isGraduated)  $default,) {final _that = this;
switch (_that) {
case _UserModel():
return $default(_that.avatar,_that.binded,_that.classId,_that.className,_that.collegeId,_that.collegeName,_that.email,_that.id,_that.majorId,_that.majorName,_that.name,_that.openId,_that.maskedPhoneNumber,_that.encryptedPhoneNumber,_that.schoolId,_that.schoolName,_that.startYear,_that.studyNumber,_that.takeJob,_that.teacherId,_that.teacherName,_that.type,_that.userId,_that.userName,_that.workNumber,_that.sex,_that.birthday,_that.education,_that.educationName,_that.isSetPassword,_that.labelList,_that.academyName,_that.roles,_that.isGraduated);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? avatar,  int? binded,  int? classId,  String? className,  int? collegeId,  String? collegeName,  String? email,  int? id,  int? majorId,  String? majorName,  String? name,  String? openId,  String? maskedPhoneNumber,  String? encryptedPhoneNumber,  int? schoolId,  String? schoolName,  int? startYear,  String? studyNumber,  String? takeJob,  String? teacherId,  String? teacherName,  int? type,  int? userId,  String? userName,  String? workNumber,  int? sex,  String? birthday,  int? education,  String? educationName,  bool? isSetPassword,  List<UserLabel> labelList,  String? academyName,  List<dynamic> roles,  int? isGraduated)?  $default,) {final _that = this;
switch (_that) {
case _UserModel() when $default != null:
return $default(_that.avatar,_that.binded,_that.classId,_that.className,_that.collegeId,_that.collegeName,_that.email,_that.id,_that.majorId,_that.majorName,_that.name,_that.openId,_that.maskedPhoneNumber,_that.encryptedPhoneNumber,_that.schoolId,_that.schoolName,_that.startYear,_that.studyNumber,_that.takeJob,_that.teacherId,_that.teacherName,_that.type,_that.userId,_that.userName,_that.workNumber,_that.sex,_that.birthday,_that.education,_that.educationName,_that.isSetPassword,_that.labelList,_that.academyName,_that.roles,_that.isGraduated);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserModel implements UserModel {
  const _UserModel({this.avatar, this.binded, this.classId, this.className, this.collegeId, this.collegeName, this.email, this.id, this.majorId, this.majorName, this.name, this.openId, this.maskedPhoneNumber, this.encryptedPhoneNumber, this.schoolId, this.schoolName, this.startYear, this.studyNumber, this.takeJob, this.teacherId, this.teacherName, this.type, this.userId, this.userName, this.workNumber, this.sex, this.birthday, this.education, this.educationName, this.isSetPassword,  List<UserLabel> labelList = const <UserLabel>[], this.academyName,  List<dynamic> roles = const <dynamic>[], this.isGraduated}): _labelList = labelList,_roles = roles;
  factory _UserModel.fromJson(Map<String, dynamic> json) => _$UserModelFromJson(json);

@override final  String? avatar;
@override final  int? binded;
@override final  int? classId;
@override final  String? className;
@override final  int? collegeId;
@override final  String? collegeName;
@override final  String? email;
@override final  int? id;
@override final  int? majorId;
@override final  String? majorName;
@override final  String? name;
@override final  String? openId;
@override final  String? maskedPhoneNumber;
@override final  String? encryptedPhoneNumber;
@override final  int? schoolId;
@override final  String? schoolName;
@override final  int? startYear;
@override final  String? studyNumber;
@override final  String? takeJob;
@override final  String? teacherId;
@override final  String? teacherName;
@override final  int? type;
@override final  int? userId;
@override final  String? userName;
@override final  String? workNumber;
@override final  int? sex;
@override final  String? birthday;
@override final  int? education;
@override final  String? educationName;
@override final  bool? isSetPassword;
 final  List<UserLabel> _labelList;
@override@JsonKey() List<UserLabel> get labelList {
  if (_labelList is EqualUnmodifiableListView) return _labelList;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_labelList);
}

@override final  String? academyName;
 final  List<dynamic> _roles;
@override@JsonKey() List<dynamic> get roles {
  if (_roles is EqualUnmodifiableListView) return _roles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_roles);
}

@override final  int? isGraduated;

/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserModelCopyWith<_UserModel> get copyWith => __$UserModelCopyWithImpl<_UserModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserModel&&(identical(other.avatar, avatar) || other.avatar == avatar)&&(identical(other.binded, binded) || other.binded == binded)&&(identical(other.classId, classId) || other.classId == classId)&&(identical(other.className, className) || other.className == className)&&(identical(other.collegeId, collegeId) || other.collegeId == collegeId)&&(identical(other.collegeName, collegeName) || other.collegeName == collegeName)&&(identical(other.email, email) || other.email == email)&&(identical(other.id, id) || other.id == id)&&(identical(other.majorId, majorId) || other.majorId == majorId)&&(identical(other.majorName, majorName) || other.majorName == majorName)&&(identical(other.name, name) || other.name == name)&&(identical(other.openId, openId) || other.openId == openId)&&(identical(other.maskedPhoneNumber, maskedPhoneNumber) || other.maskedPhoneNumber == maskedPhoneNumber)&&(identical(other.encryptedPhoneNumber, encryptedPhoneNumber) || other.encryptedPhoneNumber == encryptedPhoneNumber)&&(identical(other.schoolId, schoolId) || other.schoolId == schoolId)&&(identical(other.schoolName, schoolName) || other.schoolName == schoolName)&&(identical(other.startYear, startYear) || other.startYear == startYear)&&(identical(other.studyNumber, studyNumber) || other.studyNumber == studyNumber)&&(identical(other.takeJob, takeJob) || other.takeJob == takeJob)&&(identical(other.teacherId, teacherId) || other.teacherId == teacherId)&&(identical(other.teacherName, teacherName) || other.teacherName == teacherName)&&(identical(other.type, type) || other.type == type)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.userName, userName) || other.userName == userName)&&(identical(other.workNumber, workNumber) || other.workNumber == workNumber)&&(identical(other.sex, sex) || other.sex == sex)&&(identical(other.birthday, birthday) || other.birthday == birthday)&&(identical(other.education, education) || other.education == education)&&(identical(other.educationName, educationName) || other.educationName == educationName)&&(identical(other.isSetPassword, isSetPassword) || other.isSetPassword == isSetPassword)&&const DeepCollectionEquality().equals(other.labelList, _labelList)&&(identical(other.academyName, academyName) || other.academyName == academyName)&&const DeepCollectionEquality().equals(other.roles, _roles)&&(identical(other.isGraduated, isGraduated) || other.isGraduated == isGraduated));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,avatar,binded,classId,className,collegeId,collegeName,email,id,majorId,majorName,name,openId,maskedPhoneNumber,encryptedPhoneNumber,schoolId,schoolName,startYear,studyNumber,takeJob,teacherId,teacherName,type,userId,userName,workNumber,sex,birthday,education,educationName,isSetPassword,const DeepCollectionEquality().hash(_labelList),academyName,const DeepCollectionEquality().hash(_roles),isGraduated]);
}

@override
String toString() {
    return 'UserModel(avatar: $avatar, binded: $binded, classId: $classId, className: $className, collegeId: $collegeId, collegeName: $collegeName, email: $email, id: $id, majorId: $majorId, majorName: $majorName, name: $name, openId: $openId, maskedPhoneNumber: $maskedPhoneNumber, encryptedPhoneNumber: $encryptedPhoneNumber, schoolId: $schoolId, schoolName: $schoolName, startYear: $startYear, studyNumber: $studyNumber, takeJob: $takeJob, teacherId: $teacherId, teacherName: $teacherName, type: $type, userId: $userId, userName: $userName, workNumber: $workNumber, sex: $sex, birthday: $birthday, education: $education, educationName: $educationName, isSetPassword: $isSetPassword, labelList: $labelList, academyName: $academyName, roles: $roles, isGraduated: $isGraduated)';
}


}

/// @nodoc
abstract mixin class _$UserModelCopyWith<$Res> implements $UserModelCopyWith<$Res> {
  factory _$UserModelCopyWith(_UserModel value, $Res Function(_UserModel) _then) = __$UserModelCopyWithImpl;
@override @useResult
$Res call({
 String? avatar, int? binded, int? classId, String? className, int? collegeId, String? collegeName, String? email, int? id, int? majorId, String? majorName, String? name, String? openId, String? maskedPhoneNumber, String? encryptedPhoneNumber, int? schoolId, String? schoolName, int? startYear, String? studyNumber, String? takeJob, String? teacherId, String? teacherName, int? type, int? userId, String? userName, String? workNumber, int? sex, String? birthday, int? education, String? educationName, bool? isSetPassword, List<UserLabel> labelList, String? academyName, List<dynamic> roles, int? isGraduated
});




}
/// @nodoc
class __$UserModelCopyWithImpl<$Res>
    implements _$UserModelCopyWith<$Res> {
  __$UserModelCopyWithImpl(this._self, this._then);

  final _UserModel _self;
  final $Res Function(_UserModel) _then;

/// Create a copy of UserModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? avatar = freezed,Object? binded = freezed,Object? classId = freezed,Object? className = freezed,Object? collegeId = freezed,Object? collegeName = freezed,Object? email = freezed,Object? id = freezed,Object? majorId = freezed,Object? majorName = freezed,Object? name = freezed,Object? openId = freezed,Object? maskedPhoneNumber = freezed,Object? encryptedPhoneNumber = freezed,Object? schoolId = freezed,Object? schoolName = freezed,Object? startYear = freezed,Object? studyNumber = freezed,Object? takeJob = freezed,Object? teacherId = freezed,Object? teacherName = freezed,Object? type = freezed,Object? userId = freezed,Object? userName = freezed,Object? workNumber = freezed,Object? sex = freezed,Object? birthday = freezed,Object? education = freezed,Object? educationName = freezed,Object? isSetPassword = freezed,Object? labelList = null,Object? academyName = freezed,Object? roles = null,Object? isGraduated = freezed,}) {
  return _then(_UserModel(
avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,binded: freezed == binded ? _self.binded : binded // ignore: cast_nullable_to_non_nullable
as int?,classId: freezed == classId ? _self.classId : classId // ignore: cast_nullable_to_non_nullable
as int?,className: freezed == className ? _self.className : className // ignore: cast_nullable_to_non_nullable
as String?,collegeId: freezed == collegeId ? _self.collegeId : collegeId // ignore: cast_nullable_to_non_nullable
as int?,collegeName: freezed == collegeName ? _self.collegeName : collegeName // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,majorId: freezed == majorId ? _self.majorId : majorId // ignore: cast_nullable_to_non_nullable
as int?,majorName: freezed == majorName ? _self.majorName : majorName // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,openId: freezed == openId ? _self.openId : openId // ignore: cast_nullable_to_non_nullable
as String?,maskedPhoneNumber: freezed == maskedPhoneNumber ? _self.maskedPhoneNumber : maskedPhoneNumber // ignore: cast_nullable_to_non_nullable
as String?,encryptedPhoneNumber: freezed == encryptedPhoneNumber ? _self.encryptedPhoneNumber : encryptedPhoneNumber // ignore: cast_nullable_to_non_nullable
as String?,schoolId: freezed == schoolId ? _self.schoolId : schoolId // ignore: cast_nullable_to_non_nullable
as int?,schoolName: freezed == schoolName ? _self.schoolName : schoolName // ignore: cast_nullable_to_non_nullable
as String?,startYear: freezed == startYear ? _self.startYear : startYear // ignore: cast_nullable_to_non_nullable
as int?,studyNumber: freezed == studyNumber ? _self.studyNumber : studyNumber // ignore: cast_nullable_to_non_nullable
as String?,takeJob: freezed == takeJob ? _self.takeJob : takeJob // ignore: cast_nullable_to_non_nullable
as String?,teacherId: freezed == teacherId ? _self.teacherId : teacherId // ignore: cast_nullable_to_non_nullable
as String?,teacherName: freezed == teacherName ? _self.teacherName : teacherName // ignore: cast_nullable_to_non_nullable
as String?,type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as int?,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as int?,userName: freezed == userName ? _self.userName : userName // ignore: cast_nullable_to_non_nullable
as String?,workNumber: freezed == workNumber ? _self.workNumber : workNumber // ignore: cast_nullable_to_non_nullable
as String?,sex: freezed == sex ? _self.sex : sex // ignore: cast_nullable_to_non_nullable
as int?,birthday: freezed == birthday ? _self.birthday : birthday // ignore: cast_nullable_to_non_nullable
as String?,education: freezed == education ? _self.education : education // ignore: cast_nullable_to_non_nullable
as int?,educationName: freezed == educationName ? _self.educationName : educationName // ignore: cast_nullable_to_non_nullable
as String?,isSetPassword: freezed == isSetPassword ? _self.isSetPassword : isSetPassword // ignore: cast_nullable_to_non_nullable
as bool?,labelList: null == labelList ? _self._labelList : labelList // ignore: cast_nullable_to_non_nullable
as List<UserLabel>,academyName: freezed == academyName ? _self.academyName : academyName // ignore: cast_nullable_to_non_nullable
as String?,roles: null == roles ? _self._roles : roles // ignore: cast_nullable_to_non_nullable
as List<dynamic>,isGraduated: freezed == isGraduated ? _self.isGraduated : isGraduated // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
