// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserLabel _$UserLabelFromJson(Map<String, dynamic> json) => _UserLabel(
  id: (json['id'] as num?)?.toInt(),
  name: json['name'] as String?,
  businessId: json['businessId'] as String?,
);

Map<String, dynamic> _$UserLabelToJson(_UserLabel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'businessId': instance.businessId,
    };

_UserModel _$UserModelFromJson(Map<String, dynamic> json) => _UserModel(
  avatar: json['avatar'] as String?,
  binded: (json['binded'] as num?)?.toInt(),
  classId: (json['classId'] as num?)?.toInt(),
  className: json['className'] as String?,
  collegeId: (json['collegeId'] as num?)?.toInt(),
  collegeName: json['collegeName'] as String?,
  email: json['email'] as String?,
  id: (json['id'] as num?)?.toInt(),
  majorId: (json['majorId'] as num?)?.toInt(),
  majorName: json['majorName'] as String?,
  name: json['name'] as String?,
  openId: json['openId'] as String?,
  maskedPhoneNumber: json['maskedPhoneNumber'] as String?,
  encryptedPhoneNumber: json['encryptedPhoneNumber'] as String?,
  schoolId: (json['schoolId'] as num?)?.toInt(),
  schoolName: json['schoolName'] as String?,
  startYear: (json['startYear'] as num?)?.toInt(),
  studyNumber: json['studyNumber'] as String?,
  takeJob: json['takeJob'] as String?,
  teacherId: json['teacherId'] as String?,
  teacherName: json['teacherName'] as String?,
  type: (json['type'] as num?)?.toInt(),
  userId: (json['userId'] as num?)?.toInt(),
  userName: json['userName'] as String?,
  workNumber: json['workNumber'] as String?,
  sex: (json['sex'] as num?)?.toInt(),
  birthday: json['birthday'] as String?,
  education: (json['education'] as num?)?.toInt(),
  educationName: json['educationName'] as String?,
  isSetPassword: json['isSetPassword'] as bool?,
  labelList:
      (json['labelList'] as List<dynamic>?)
          ?.map((e) => UserLabel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <UserLabel>[],
  academyName: json['academyName'] as String?,
  roles: json['roles'] as List<dynamic>? ?? const <dynamic>[],
  isGraduated: (json['isGraduated'] as num?)?.toInt(),
);

Map<String, dynamic> _$UserModelToJson(_UserModel instance) =>
    <String, dynamic>{
      'avatar': instance.avatar,
      'binded': instance.binded,
      'classId': instance.classId,
      'className': instance.className,
      'collegeId': instance.collegeId,
      'collegeName': instance.collegeName,
      'email': instance.email,
      'id': instance.id,
      'majorId': instance.majorId,
      'majorName': instance.majorName,
      'name': instance.name,
      'openId': instance.openId,
      'maskedPhoneNumber': instance.maskedPhoneNumber,
      'encryptedPhoneNumber': instance.encryptedPhoneNumber,
      'schoolId': instance.schoolId,
      'schoolName': instance.schoolName,
      'startYear': instance.startYear,
      'studyNumber': instance.studyNumber,
      'takeJob': instance.takeJob,
      'teacherId': instance.teacherId,
      'teacherName': instance.teacherName,
      'type': instance.type,
      'userId': instance.userId,
      'userName': instance.userName,
      'workNumber': instance.workNumber,
      'sex': instance.sex,
      'birthday': instance.birthday,
      'education': instance.education,
      'educationName': instance.educationName,
      'isSetPassword': instance.isSetPassword,
      'labelList': instance.labelList,
      'academyName': instance.academyName,
      'roles': instance.roles,
      'isGraduated': instance.isGraduated,
    };
