import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

@freezed
abstract class UserLabel with _$UserLabel {
  const factory UserLabel({int? id, String? name, String? businessId}) =
      _UserLabel;

  factory UserLabel.fromJson(Map<String, dynamic> json) =>
      _$UserLabelFromJson(json);
}

@freezed
abstract class UserModel with _$UserModel {
  const factory UserModel({
    String? avatar,
    int? binded,
    int? classId,
    String? className,
    int? collegeId,
    String? collegeName,
    String? email,
    int? id,
    int? majorId,
    String? majorName,
    String? name,
    String? openId,
    String? maskedPhoneNumber,
    String? encryptedPhoneNumber,
    int? schoolId,
    String? schoolName,
    int? startYear,
    String? studyNumber,
    String? takeJob,
    String? teacherId,
    String? teacherName,
    int? type,
    int? userId,
    String? userName,
    String? workNumber,
    int? sex,
    String? birthday,
    int? education,
    String? educationName,
    bool? isSetPassword,
    @Default(<UserLabel>[]) List<UserLabel> labelList,
    String? academyName,
    @Default(<dynamic>[]) List<dynamic> roles,
    int? isGraduated,
  }) = _UserModel;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);
}
