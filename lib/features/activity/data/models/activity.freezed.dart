// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'activity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Activity {

 String get id; String get title; String get location; DateTime? get startsAt; String? get coverUrl; String get category; DateTime? get endsAt; DateTime? get enrollBeginAt; DateTime? get enrollEndAt; int? get status; String? get statusName; String? get description; String? get organizer; String? get levelName; String? get smallTypeName; String? get activityCode; String? get bigTypeCode; int? get plate; int? get scope; String? get coOrganizer; String? get underOrganizer; String? get channel; List<String> get mainOrganizers; List<ActivityContact> get organizers; List<String> get teachers; List<String> get enrollmentScopes; List<ActivityRoleRule> get enrollmentRules; List<ActivityRoleRule> get scoreRules; List<ActivityCourse> get courses; int? get totalNumber; int? get applicantsNumber; int? get siteRegistrationEnabled; int? get signInCount; int? get checkInScoreTimes; int? get checkOutType; int? get qrCodeType; int? get signInHidden; int? get signOuted; int? get locationDistance; int? get cancellationEnabled; int? get cancellationReviewRequired; int? get cancellationTimeLimitHours; int? get habitEducation; int? get participationType; List<String> get labels; bool? get canEnroll; bool? get participates;
/// Create a copy of Activity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivityCopyWith<Activity> get copyWith => _$ActivityCopyWithImpl<Activity>(this as Activity, _$identity);

  /// Serializes this Activity to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Activity;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Activity&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.location, _this.location) || other.location == _this.location)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.coverUrl, _this.coverUrl) || other.coverUrl == _this.coverUrl)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.enrollBeginAt, _this.enrollBeginAt) || other.enrollBeginAt == _this.enrollBeginAt)&&(identical(other.enrollEndAt, _this.enrollEndAt) || other.enrollEndAt == _this.enrollEndAt)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.statusName, _this.statusName) || other.statusName == _this.statusName)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.organizer, _this.organizer) || other.organizer == _this.organizer)&&(identical(other.levelName, _this.levelName) || other.levelName == _this.levelName)&&(identical(other.smallTypeName, _this.smallTypeName) || other.smallTypeName == _this.smallTypeName)&&(identical(other.activityCode, _this.activityCode) || other.activityCode == _this.activityCode)&&(identical(other.bigTypeCode, _this.bigTypeCode) || other.bigTypeCode == _this.bigTypeCode)&&(identical(other.plate, _this.plate) || other.plate == _this.plate)&&(identical(other.scope, _this.scope) || other.scope == _this.scope)&&(identical(other.coOrganizer, _this.coOrganizer) || other.coOrganizer == _this.coOrganizer)&&(identical(other.underOrganizer, _this.underOrganizer) || other.underOrganizer == _this.underOrganizer)&&(identical(other.channel, _this.channel) || other.channel == _this.channel)&&const DeepCollectionEquality().equals(other.mainOrganizers, _this.mainOrganizers)&&const DeepCollectionEquality().equals(other.organizers, _this.organizers)&&const DeepCollectionEquality().equals(other.teachers, _this.teachers)&&const DeepCollectionEquality().equals(other.enrollmentScopes, _this.enrollmentScopes)&&const DeepCollectionEquality().equals(other.enrollmentRules, _this.enrollmentRules)&&const DeepCollectionEquality().equals(other.scoreRules, _this.scoreRules)&&const DeepCollectionEquality().equals(other.courses, _this.courses)&&(identical(other.totalNumber, _this.totalNumber) || other.totalNumber == _this.totalNumber)&&(identical(other.applicantsNumber, _this.applicantsNumber) || other.applicantsNumber == _this.applicantsNumber)&&(identical(other.siteRegistrationEnabled, _this.siteRegistrationEnabled) || other.siteRegistrationEnabled == _this.siteRegistrationEnabled)&&(identical(other.signInCount, _this.signInCount) || other.signInCount == _this.signInCount)&&(identical(other.checkInScoreTimes, _this.checkInScoreTimes) || other.checkInScoreTimes == _this.checkInScoreTimes)&&(identical(other.checkOutType, _this.checkOutType) || other.checkOutType == _this.checkOutType)&&(identical(other.qrCodeType, _this.qrCodeType) || other.qrCodeType == _this.qrCodeType)&&(identical(other.signInHidden, _this.signInHidden) || other.signInHidden == _this.signInHidden)&&(identical(other.signOuted, _this.signOuted) || other.signOuted == _this.signOuted)&&(identical(other.locationDistance, _this.locationDistance) || other.locationDistance == _this.locationDistance)&&(identical(other.cancellationEnabled, _this.cancellationEnabled) || other.cancellationEnabled == _this.cancellationEnabled)&&(identical(other.cancellationReviewRequired, _this.cancellationReviewRequired) || other.cancellationReviewRequired == _this.cancellationReviewRequired)&&(identical(other.cancellationTimeLimitHours, _this.cancellationTimeLimitHours) || other.cancellationTimeLimitHours == _this.cancellationTimeLimitHours)&&(identical(other.habitEducation, _this.habitEducation) || other.habitEducation == _this.habitEducation)&&(identical(other.participationType, _this.participationType) || other.participationType == _this.participationType)&&const DeepCollectionEquality().equals(other.labels, _this.labels)&&(identical(other.canEnroll, _this.canEnroll) || other.canEnroll == _this.canEnroll)&&(identical(other.participates, _this.participates) || other.participates == _this.participates));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Activity;
  return Object.hashAll([runtimeType,_this.id,_this.title,_this.location,_this.startsAt,_this.coverUrl,_this.category,_this.endsAt,_this.enrollBeginAt,_this.enrollEndAt,_this.status,_this.statusName,_this.description,_this.organizer,_this.levelName,_this.smallTypeName,_this.activityCode,_this.bigTypeCode,_this.plate,_this.scope,_this.coOrganizer,_this.underOrganizer,_this.channel,const DeepCollectionEquality().hash(_this.mainOrganizers),const DeepCollectionEquality().hash(_this.organizers),const DeepCollectionEquality().hash(_this.teachers),const DeepCollectionEquality().hash(_this.enrollmentScopes),const DeepCollectionEquality().hash(_this.enrollmentRules),const DeepCollectionEquality().hash(_this.scoreRules),const DeepCollectionEquality().hash(_this.courses),_this.totalNumber,_this.applicantsNumber,_this.siteRegistrationEnabled,_this.signInCount,_this.checkInScoreTimes,_this.checkOutType,_this.qrCodeType,_this.signInHidden,_this.signOuted,_this.locationDistance,_this.cancellationEnabled,_this.cancellationReviewRequired,_this.cancellationTimeLimitHours,_this.habitEducation,_this.participationType,const DeepCollectionEquality().hash(_this.labels),_this.canEnroll,_this.participates]);
}

@override
String toString() {
  final _this = this as Activity;
  return 'Activity(id: ${_this.id}, title: ${_this.title}, location: ${_this.location}, startsAt: ${_this.startsAt}, coverUrl: ${_this.coverUrl}, category: ${_this.category}, endsAt: ${_this.endsAt}, enrollBeginAt: ${_this.enrollBeginAt}, enrollEndAt: ${_this.enrollEndAt}, status: ${_this.status}, statusName: ${_this.statusName}, description: ${_this.description}, organizer: ${_this.organizer}, levelName: ${_this.levelName}, smallTypeName: ${_this.smallTypeName}, activityCode: ${_this.activityCode}, bigTypeCode: ${_this.bigTypeCode}, plate: ${_this.plate}, scope: ${_this.scope}, coOrganizer: ${_this.coOrganizer}, underOrganizer: ${_this.underOrganizer}, channel: ${_this.channel}, mainOrganizers: ${_this.mainOrganizers}, organizers: ${_this.organizers}, teachers: ${_this.teachers}, enrollmentScopes: ${_this.enrollmentScopes}, enrollmentRules: ${_this.enrollmentRules}, scoreRules: ${_this.scoreRules}, courses: ${_this.courses}, totalNumber: ${_this.totalNumber}, applicantsNumber: ${_this.applicantsNumber}, siteRegistrationEnabled: ${_this.siteRegistrationEnabled}, signInCount: ${_this.signInCount}, checkInScoreTimes: ${_this.checkInScoreTimes}, checkOutType: ${_this.checkOutType}, qrCodeType: ${_this.qrCodeType}, signInHidden: ${_this.signInHidden}, signOuted: ${_this.signOuted}, locationDistance: ${_this.locationDistance}, cancellationEnabled: ${_this.cancellationEnabled}, cancellationReviewRequired: ${_this.cancellationReviewRequired}, cancellationTimeLimitHours: ${_this.cancellationTimeLimitHours}, habitEducation: ${_this.habitEducation}, participationType: ${_this.participationType}, labels: ${_this.labels}, canEnroll: ${_this.canEnroll}, participates: ${_this.participates})';
}


}

/// @nodoc
abstract mixin class $ActivityCopyWith<$Res>  {
  factory $ActivityCopyWith(Activity value, $Res Function(Activity) _then) = _$ActivityCopyWithImpl;
@useResult
$Res call({
 String id, String title, String location, DateTime? startsAt, String? coverUrl, String category, DateTime? endsAt, DateTime? enrollBeginAt, DateTime? enrollEndAt, int? status, String? statusName, String? description, String? organizer, String? levelName, String? smallTypeName, String? activityCode, String? bigTypeCode, int? plate, int? scope, String? coOrganizer, String? underOrganizer, String? channel, List<String> mainOrganizers, List<ActivityContact> organizers, List<String> teachers, List<String> enrollmentScopes, List<ActivityRoleRule> enrollmentRules, List<ActivityRoleRule> scoreRules, List<ActivityCourse> courses, int? totalNumber, int? applicantsNumber, int? siteRegistrationEnabled, int? signInCount, int? checkInScoreTimes, int? checkOutType, int? qrCodeType, int? signInHidden, int? signOuted, int? locationDistance, int? cancellationEnabled, int? cancellationReviewRequired, int? cancellationTimeLimitHours, int? habitEducation, int? participationType, List<String> labels, bool? canEnroll, bool? participates
});




}
/// @nodoc
class _$ActivityCopyWithImpl<$Res>
    implements $ActivityCopyWith<$Res> {
  _$ActivityCopyWithImpl(this._self, this._then);

  final Activity _self;
  final $Res Function(Activity) _then;

/// Create a copy of Activity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? location = null,Object? startsAt = freezed,Object? coverUrl = freezed,Object? category = null,Object? endsAt = freezed,Object? enrollBeginAt = freezed,Object? enrollEndAt = freezed,Object? status = freezed,Object? statusName = freezed,Object? description = freezed,Object? organizer = freezed,Object? levelName = freezed,Object? smallTypeName = freezed,Object? activityCode = freezed,Object? bigTypeCode = freezed,Object? plate = freezed,Object? scope = freezed,Object? coOrganizer = freezed,Object? underOrganizer = freezed,Object? channel = freezed,Object? mainOrganizers = null,Object? organizers = null,Object? teachers = null,Object? enrollmentScopes = null,Object? enrollmentRules = null,Object? scoreRules = null,Object? courses = null,Object? totalNumber = freezed,Object? applicantsNumber = freezed,Object? siteRegistrationEnabled = freezed,Object? signInCount = freezed,Object? checkInScoreTimes = freezed,Object? checkOutType = freezed,Object? qrCodeType = freezed,Object? signInHidden = freezed,Object? signOuted = freezed,Object? locationDistance = freezed,Object? cancellationEnabled = freezed,Object? cancellationReviewRequired = freezed,Object? cancellationTimeLimitHours = freezed,Object? habitEducation = freezed,Object? participationType = freezed,Object? labels = null,Object? canEnroll = freezed,Object? participates = freezed,}) {
  return _then(Activity(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,coverUrl: freezed == coverUrl ? _self.coverUrl : coverUrl // ignore: cast_nullable_to_non_nullable
as String?,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,enrollBeginAt: freezed == enrollBeginAt ? _self.enrollBeginAt : enrollBeginAt // ignore: cast_nullable_to_non_nullable
as DateTime?,enrollEndAt: freezed == enrollEndAt ? _self.enrollEndAt : enrollEndAt // ignore: cast_nullable_to_non_nullable
as DateTime?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as int?,statusName: freezed == statusName ? _self.statusName : statusName // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,organizer: freezed == organizer ? _self.organizer : organizer // ignore: cast_nullable_to_non_nullable
as String?,levelName: freezed == levelName ? _self.levelName : levelName // ignore: cast_nullable_to_non_nullable
as String?,smallTypeName: freezed == smallTypeName ? _self.smallTypeName : smallTypeName // ignore: cast_nullable_to_non_nullable
as String?,activityCode: freezed == activityCode ? _self.activityCode : activityCode // ignore: cast_nullable_to_non_nullable
as String?,bigTypeCode: freezed == bigTypeCode ? _self.bigTypeCode : bigTypeCode // ignore: cast_nullable_to_non_nullable
as String?,plate: freezed == plate ? _self.plate : plate // ignore: cast_nullable_to_non_nullable
as int?,scope: freezed == scope ? _self.scope : scope // ignore: cast_nullable_to_non_nullable
as int?,coOrganizer: freezed == coOrganizer ? _self.coOrganizer : coOrganizer // ignore: cast_nullable_to_non_nullable
as String?,underOrganizer: freezed == underOrganizer ? _self.underOrganizer : underOrganizer // ignore: cast_nullable_to_non_nullable
as String?,channel: freezed == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String?,mainOrganizers: null == mainOrganizers ? _self.mainOrganizers : mainOrganizers // ignore: cast_nullable_to_non_nullable
as List<String>,organizers: null == organizers ? _self.organizers : organizers // ignore: cast_nullable_to_non_nullable
as List<ActivityContact>,teachers: null == teachers ? _self.teachers : teachers // ignore: cast_nullable_to_non_nullable
as List<String>,enrollmentScopes: null == enrollmentScopes ? _self.enrollmentScopes : enrollmentScopes // ignore: cast_nullable_to_non_nullable
as List<String>,enrollmentRules: null == enrollmentRules ? _self.enrollmentRules : enrollmentRules // ignore: cast_nullable_to_non_nullable
as List<ActivityRoleRule>,scoreRules: null == scoreRules ? _self.scoreRules : scoreRules // ignore: cast_nullable_to_non_nullable
as List<ActivityRoleRule>,courses: null == courses ? _self.courses : courses // ignore: cast_nullable_to_non_nullable
as List<ActivityCourse>,totalNumber: freezed == totalNumber ? _self.totalNumber : totalNumber // ignore: cast_nullable_to_non_nullable
as int?,applicantsNumber: freezed == applicantsNumber ? _self.applicantsNumber : applicantsNumber // ignore: cast_nullable_to_non_nullable
as int?,siteRegistrationEnabled: freezed == siteRegistrationEnabled ? _self.siteRegistrationEnabled : siteRegistrationEnabled // ignore: cast_nullable_to_non_nullable
as int?,signInCount: freezed == signInCount ? _self.signInCount : signInCount // ignore: cast_nullable_to_non_nullable
as int?,checkInScoreTimes: freezed == checkInScoreTimes ? _self.checkInScoreTimes : checkInScoreTimes // ignore: cast_nullable_to_non_nullable
as int?,checkOutType: freezed == checkOutType ? _self.checkOutType : checkOutType // ignore: cast_nullable_to_non_nullable
as int?,qrCodeType: freezed == qrCodeType ? _self.qrCodeType : qrCodeType // ignore: cast_nullable_to_non_nullable
as int?,signInHidden: freezed == signInHidden ? _self.signInHidden : signInHidden // ignore: cast_nullable_to_non_nullable
as int?,signOuted: freezed == signOuted ? _self.signOuted : signOuted // ignore: cast_nullable_to_non_nullable
as int?,locationDistance: freezed == locationDistance ? _self.locationDistance : locationDistance // ignore: cast_nullable_to_non_nullable
as int?,cancellationEnabled: freezed == cancellationEnabled ? _self.cancellationEnabled : cancellationEnabled // ignore: cast_nullable_to_non_nullable
as int?,cancellationReviewRequired: freezed == cancellationReviewRequired ? _self.cancellationReviewRequired : cancellationReviewRequired // ignore: cast_nullable_to_non_nullable
as int?,cancellationTimeLimitHours: freezed == cancellationTimeLimitHours ? _self.cancellationTimeLimitHours : cancellationTimeLimitHours // ignore: cast_nullable_to_non_nullable
as int?,habitEducation: freezed == habitEducation ? _self.habitEducation : habitEducation // ignore: cast_nullable_to_non_nullable
as int?,participationType: freezed == participationType ? _self.participationType : participationType // ignore: cast_nullable_to_non_nullable
as int?,labels: null == labels ? _self.labels : labels // ignore: cast_nullable_to_non_nullable
as List<String>,canEnroll: freezed == canEnroll ? _self.canEnroll : canEnroll // ignore: cast_nullable_to_non_nullable
as bool?,participates: freezed == participates ? _self.participates : participates // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [Activity].
extension ActivityPatterns on Activity {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Activity value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Activity() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Activity value)  $default,){
final _that = this;
switch (_that) {
case _Activity():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Activity value)?  $default,){
final _that = this;
switch (_that) {
case _Activity() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String location,  DateTime? startsAt,  String? coverUrl,  String category,  DateTime? endsAt,  DateTime? enrollBeginAt,  DateTime? enrollEndAt,  int? status,  String? statusName,  String? description,  String? organizer,  String? levelName,  String? smallTypeName,  String? activityCode,  String? bigTypeCode,  int? plate,  int? scope,  String? coOrganizer,  String? underOrganizer,  String? channel,  List<String> mainOrganizers,  List<ActivityContact> organizers,  List<String> teachers,  List<String> enrollmentScopes,  List<ActivityRoleRule> enrollmentRules,  List<ActivityRoleRule> scoreRules,  List<ActivityCourse> courses,  int? totalNumber,  int? applicantsNumber,  int? siteRegistrationEnabled,  int? signInCount,  int? checkInScoreTimes,  int? checkOutType,  int? qrCodeType,  int? signInHidden,  int? signOuted,  int? locationDistance,  int? cancellationEnabled,  int? cancellationReviewRequired,  int? cancellationTimeLimitHours,  int? habitEducation,  int? participationType,  List<String> labels,  bool? canEnroll,  bool? participates)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Activity() when $default != null:
return $default(_that.id,_that.title,_that.location,_that.startsAt,_that.coverUrl,_that.category,_that.endsAt,_that.enrollBeginAt,_that.enrollEndAt,_that.status,_that.statusName,_that.description,_that.organizer,_that.levelName,_that.smallTypeName,_that.activityCode,_that.bigTypeCode,_that.plate,_that.scope,_that.coOrganizer,_that.underOrganizer,_that.channel,_that.mainOrganizers,_that.organizers,_that.teachers,_that.enrollmentScopes,_that.enrollmentRules,_that.scoreRules,_that.courses,_that.totalNumber,_that.applicantsNumber,_that.siteRegistrationEnabled,_that.signInCount,_that.checkInScoreTimes,_that.checkOutType,_that.qrCodeType,_that.signInHidden,_that.signOuted,_that.locationDistance,_that.cancellationEnabled,_that.cancellationReviewRequired,_that.cancellationTimeLimitHours,_that.habitEducation,_that.participationType,_that.labels,_that.canEnroll,_that.participates);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String location,  DateTime? startsAt,  String? coverUrl,  String category,  DateTime? endsAt,  DateTime? enrollBeginAt,  DateTime? enrollEndAt,  int? status,  String? statusName,  String? description,  String? organizer,  String? levelName,  String? smallTypeName,  String? activityCode,  String? bigTypeCode,  int? plate,  int? scope,  String? coOrganizer,  String? underOrganizer,  String? channel,  List<String> mainOrganizers,  List<ActivityContact> organizers,  List<String> teachers,  List<String> enrollmentScopes,  List<ActivityRoleRule> enrollmentRules,  List<ActivityRoleRule> scoreRules,  List<ActivityCourse> courses,  int? totalNumber,  int? applicantsNumber,  int? siteRegistrationEnabled,  int? signInCount,  int? checkInScoreTimes,  int? checkOutType,  int? qrCodeType,  int? signInHidden,  int? signOuted,  int? locationDistance,  int? cancellationEnabled,  int? cancellationReviewRequired,  int? cancellationTimeLimitHours,  int? habitEducation,  int? participationType,  List<String> labels,  bool? canEnroll,  bool? participates)  $default,) {final _that = this;
switch (_that) {
case _Activity():
return $default(_that.id,_that.title,_that.location,_that.startsAt,_that.coverUrl,_that.category,_that.endsAt,_that.enrollBeginAt,_that.enrollEndAt,_that.status,_that.statusName,_that.description,_that.organizer,_that.levelName,_that.smallTypeName,_that.activityCode,_that.bigTypeCode,_that.plate,_that.scope,_that.coOrganizer,_that.underOrganizer,_that.channel,_that.mainOrganizers,_that.organizers,_that.teachers,_that.enrollmentScopes,_that.enrollmentRules,_that.scoreRules,_that.courses,_that.totalNumber,_that.applicantsNumber,_that.siteRegistrationEnabled,_that.signInCount,_that.checkInScoreTimes,_that.checkOutType,_that.qrCodeType,_that.signInHidden,_that.signOuted,_that.locationDistance,_that.cancellationEnabled,_that.cancellationReviewRequired,_that.cancellationTimeLimitHours,_that.habitEducation,_that.participationType,_that.labels,_that.canEnroll,_that.participates);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String location,  DateTime? startsAt,  String? coverUrl,  String category,  DateTime? endsAt,  DateTime? enrollBeginAt,  DateTime? enrollEndAt,  int? status,  String? statusName,  String? description,  String? organizer,  String? levelName,  String? smallTypeName,  String? activityCode,  String? bigTypeCode,  int? plate,  int? scope,  String? coOrganizer,  String? underOrganizer,  String? channel,  List<String> mainOrganizers,  List<ActivityContact> organizers,  List<String> teachers,  List<String> enrollmentScopes,  List<ActivityRoleRule> enrollmentRules,  List<ActivityRoleRule> scoreRules,  List<ActivityCourse> courses,  int? totalNumber,  int? applicantsNumber,  int? siteRegistrationEnabled,  int? signInCount,  int? checkInScoreTimes,  int? checkOutType,  int? qrCodeType,  int? signInHidden,  int? signOuted,  int? locationDistance,  int? cancellationEnabled,  int? cancellationReviewRequired,  int? cancellationTimeLimitHours,  int? habitEducation,  int? participationType,  List<String> labels,  bool? canEnroll,  bool? participates)?  $default,) {final _that = this;
switch (_that) {
case _Activity() when $default != null:
return $default(_that.id,_that.title,_that.location,_that.startsAt,_that.coverUrl,_that.category,_that.endsAt,_that.enrollBeginAt,_that.enrollEndAt,_that.status,_that.statusName,_that.description,_that.organizer,_that.levelName,_that.smallTypeName,_that.activityCode,_that.bigTypeCode,_that.plate,_that.scope,_that.coOrganizer,_that.underOrganizer,_that.channel,_that.mainOrganizers,_that.organizers,_that.teachers,_that.enrollmentScopes,_that.enrollmentRules,_that.scoreRules,_that.courses,_that.totalNumber,_that.applicantsNumber,_that.siteRegistrationEnabled,_that.signInCount,_that.checkInScoreTimes,_that.checkOutType,_that.qrCodeType,_that.signInHidden,_that.signOuted,_that.locationDistance,_that.cancellationEnabled,_that.cancellationReviewRequired,_that.cancellationTimeLimitHours,_that.habitEducation,_that.participationType,_that.labels,_that.canEnroll,_that.participates);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Activity implements Activity {
  const _Activity({required this.id, required this.title, required this.location, this.startsAt, this.coverUrl, this.category = '校园活动', this.endsAt, this.enrollBeginAt, this.enrollEndAt, this.status, this.statusName, this.description, this.organizer, this.levelName, this.smallTypeName, this.activityCode, this.bigTypeCode, this.plate, this.scope, this.coOrganizer, this.underOrganizer, this.channel,  List<String> mainOrganizers = const <String>[],  List<ActivityContact> organizers = const <ActivityContact>[],  List<String> teachers = const <String>[],  List<String> enrollmentScopes = const <String>[],  List<ActivityRoleRule> enrollmentRules = const <ActivityRoleRule>[],  List<ActivityRoleRule> scoreRules = const <ActivityRoleRule>[],  List<ActivityCourse> courses = const <ActivityCourse>[], this.totalNumber, this.applicantsNumber, this.siteRegistrationEnabled, this.signInCount, this.checkInScoreTimes, this.checkOutType, this.qrCodeType, this.signInHidden, this.signOuted, this.locationDistance, this.cancellationEnabled, this.cancellationReviewRequired, this.cancellationTimeLimitHours, this.habitEducation, this.participationType,  List<String> labels = const <String>[], this.canEnroll, this.participates}): _mainOrganizers = mainOrganizers,_organizers = organizers,_teachers = teachers,_enrollmentScopes = enrollmentScopes,_enrollmentRules = enrollmentRules,_scoreRules = scoreRules,_courses = courses,_labels = labels;
  factory _Activity.fromJson(Map<String, dynamic> json) => _$ActivityFromJson(json);

@override final  String id;
@override final  String title;
@override final  String location;
@override final  DateTime? startsAt;
@override final  String? coverUrl;
@override@JsonKey() final  String category;
@override final  DateTime? endsAt;
@override final  DateTime? enrollBeginAt;
@override final  DateTime? enrollEndAt;
@override final  int? status;
@override final  String? statusName;
@override final  String? description;
@override final  String? organizer;
@override final  String? levelName;
@override final  String? smallTypeName;
@override final  String? activityCode;
@override final  String? bigTypeCode;
@override final  int? plate;
@override final  int? scope;
@override final  String? coOrganizer;
@override final  String? underOrganizer;
@override final  String? channel;
 final  List<String> _mainOrganizers;
@override@JsonKey() List<String> get mainOrganizers {
  if (_mainOrganizers is EqualUnmodifiableListView) return _mainOrganizers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_mainOrganizers);
}

 final  List<ActivityContact> _organizers;
@override@JsonKey() List<ActivityContact> get organizers {
  if (_organizers is EqualUnmodifiableListView) return _organizers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_organizers);
}

 final  List<String> _teachers;
@override@JsonKey() List<String> get teachers {
  if (_teachers is EqualUnmodifiableListView) return _teachers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_teachers);
}

 final  List<String> _enrollmentScopes;
@override@JsonKey() List<String> get enrollmentScopes {
  if (_enrollmentScopes is EqualUnmodifiableListView) return _enrollmentScopes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_enrollmentScopes);
}

 final  List<ActivityRoleRule> _enrollmentRules;
@override@JsonKey() List<ActivityRoleRule> get enrollmentRules {
  if (_enrollmentRules is EqualUnmodifiableListView) return _enrollmentRules;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_enrollmentRules);
}

 final  List<ActivityRoleRule> _scoreRules;
@override@JsonKey() List<ActivityRoleRule> get scoreRules {
  if (_scoreRules is EqualUnmodifiableListView) return _scoreRules;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_scoreRules);
}

 final  List<ActivityCourse> _courses;
@override@JsonKey() List<ActivityCourse> get courses {
  if (_courses is EqualUnmodifiableListView) return _courses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_courses);
}

@override final  int? totalNumber;
@override final  int? applicantsNumber;
@override final  int? siteRegistrationEnabled;
@override final  int? signInCount;
@override final  int? checkInScoreTimes;
@override final  int? checkOutType;
@override final  int? qrCodeType;
@override final  int? signInHidden;
@override final  int? signOuted;
@override final  int? locationDistance;
@override final  int? cancellationEnabled;
@override final  int? cancellationReviewRequired;
@override final  int? cancellationTimeLimitHours;
@override final  int? habitEducation;
@override final  int? participationType;
 final  List<String> _labels;
@override@JsonKey() List<String> get labels {
  if (_labels is EqualUnmodifiableListView) return _labels;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_labels);
}

@override final  bool? canEnroll;
@override final  bool? participates;

/// Create a copy of Activity
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActivityCopyWith<_Activity> get copyWith => __$ActivityCopyWithImpl<_Activity>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ActivityToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Activity&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.location, location) || other.location == location)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.coverUrl, coverUrl) || other.coverUrl == coverUrl)&&(identical(other.category, category) || other.category == category)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.enrollBeginAt, enrollBeginAt) || other.enrollBeginAt == enrollBeginAt)&&(identical(other.enrollEndAt, enrollEndAt) || other.enrollEndAt == enrollEndAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.statusName, statusName) || other.statusName == statusName)&&(identical(other.description, description) || other.description == description)&&(identical(other.organizer, organizer) || other.organizer == organizer)&&(identical(other.levelName, levelName) || other.levelName == levelName)&&(identical(other.smallTypeName, smallTypeName) || other.smallTypeName == smallTypeName)&&(identical(other.activityCode, activityCode) || other.activityCode == activityCode)&&(identical(other.bigTypeCode, bigTypeCode) || other.bigTypeCode == bigTypeCode)&&(identical(other.plate, plate) || other.plate == plate)&&(identical(other.scope, scope) || other.scope == scope)&&(identical(other.coOrganizer, coOrganizer) || other.coOrganizer == coOrganizer)&&(identical(other.underOrganizer, underOrganizer) || other.underOrganizer == underOrganizer)&&(identical(other.channel, channel) || other.channel == channel)&&const DeepCollectionEquality().equals(other.mainOrganizers, _mainOrganizers)&&const DeepCollectionEquality().equals(other.organizers, _organizers)&&const DeepCollectionEquality().equals(other.teachers, _teachers)&&const DeepCollectionEquality().equals(other.enrollmentScopes, _enrollmentScopes)&&const DeepCollectionEquality().equals(other.enrollmentRules, _enrollmentRules)&&const DeepCollectionEquality().equals(other.scoreRules, _scoreRules)&&const DeepCollectionEquality().equals(other.courses, _courses)&&(identical(other.totalNumber, totalNumber) || other.totalNumber == totalNumber)&&(identical(other.applicantsNumber, applicantsNumber) || other.applicantsNumber == applicantsNumber)&&(identical(other.siteRegistrationEnabled, siteRegistrationEnabled) || other.siteRegistrationEnabled == siteRegistrationEnabled)&&(identical(other.signInCount, signInCount) || other.signInCount == signInCount)&&(identical(other.checkInScoreTimes, checkInScoreTimes) || other.checkInScoreTimes == checkInScoreTimes)&&(identical(other.checkOutType, checkOutType) || other.checkOutType == checkOutType)&&(identical(other.qrCodeType, qrCodeType) || other.qrCodeType == qrCodeType)&&(identical(other.signInHidden, signInHidden) || other.signInHidden == signInHidden)&&(identical(other.signOuted, signOuted) || other.signOuted == signOuted)&&(identical(other.locationDistance, locationDistance) || other.locationDistance == locationDistance)&&(identical(other.cancellationEnabled, cancellationEnabled) || other.cancellationEnabled == cancellationEnabled)&&(identical(other.cancellationReviewRequired, cancellationReviewRequired) || other.cancellationReviewRequired == cancellationReviewRequired)&&(identical(other.cancellationTimeLimitHours, cancellationTimeLimitHours) || other.cancellationTimeLimitHours == cancellationTimeLimitHours)&&(identical(other.habitEducation, habitEducation) || other.habitEducation == habitEducation)&&(identical(other.participationType, participationType) || other.participationType == participationType)&&const DeepCollectionEquality().equals(other.labels, _labels)&&(identical(other.canEnroll, canEnroll) || other.canEnroll == canEnroll)&&(identical(other.participates, participates) || other.participates == participates));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,title,location,startsAt,coverUrl,category,endsAt,enrollBeginAt,enrollEndAt,status,statusName,description,organizer,levelName,smallTypeName,activityCode,bigTypeCode,plate,scope,coOrganizer,underOrganizer,channel,const DeepCollectionEquality().hash(_mainOrganizers),const DeepCollectionEquality().hash(_organizers),const DeepCollectionEquality().hash(_teachers),const DeepCollectionEquality().hash(_enrollmentScopes),const DeepCollectionEquality().hash(_enrollmentRules),const DeepCollectionEquality().hash(_scoreRules),const DeepCollectionEquality().hash(_courses),totalNumber,applicantsNumber,siteRegistrationEnabled,signInCount,checkInScoreTimes,checkOutType,qrCodeType,signInHidden,signOuted,locationDistance,cancellationEnabled,cancellationReviewRequired,cancellationTimeLimitHours,habitEducation,participationType,const DeepCollectionEquality().hash(_labels),canEnroll,participates]);
}

@override
String toString() {
    return 'Activity(id: $id, title: $title, location: $location, startsAt: $startsAt, coverUrl: $coverUrl, category: $category, endsAt: $endsAt, enrollBeginAt: $enrollBeginAt, enrollEndAt: $enrollEndAt, status: $status, statusName: $statusName, description: $description, organizer: $organizer, levelName: $levelName, smallTypeName: $smallTypeName, activityCode: $activityCode, bigTypeCode: $bigTypeCode, plate: $plate, scope: $scope, coOrganizer: $coOrganizer, underOrganizer: $underOrganizer, channel: $channel, mainOrganizers: $mainOrganizers, organizers: $organizers, teachers: $teachers, enrollmentScopes: $enrollmentScopes, enrollmentRules: $enrollmentRules, scoreRules: $scoreRules, courses: $courses, totalNumber: $totalNumber, applicantsNumber: $applicantsNumber, siteRegistrationEnabled: $siteRegistrationEnabled, signInCount: $signInCount, checkInScoreTimes: $checkInScoreTimes, checkOutType: $checkOutType, qrCodeType: $qrCodeType, signInHidden: $signInHidden, signOuted: $signOuted, locationDistance: $locationDistance, cancellationEnabled: $cancellationEnabled, cancellationReviewRequired: $cancellationReviewRequired, cancellationTimeLimitHours: $cancellationTimeLimitHours, habitEducation: $habitEducation, participationType: $participationType, labels: $labels, canEnroll: $canEnroll, participates: $participates)';
}


}

/// @nodoc
abstract mixin class _$ActivityCopyWith<$Res> implements $ActivityCopyWith<$Res> {
  factory _$ActivityCopyWith(_Activity value, $Res Function(_Activity) _then) = __$ActivityCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String location, DateTime? startsAt, String? coverUrl, String category, DateTime? endsAt, DateTime? enrollBeginAt, DateTime? enrollEndAt, int? status, String? statusName, String? description, String? organizer, String? levelName, String? smallTypeName, String? activityCode, String? bigTypeCode, int? plate, int? scope, String? coOrganizer, String? underOrganizer, String? channel, List<String> mainOrganizers, List<ActivityContact> organizers, List<String> teachers, List<String> enrollmentScopes, List<ActivityRoleRule> enrollmentRules, List<ActivityRoleRule> scoreRules, List<ActivityCourse> courses, int? totalNumber, int? applicantsNumber, int? siteRegistrationEnabled, int? signInCount, int? checkInScoreTimes, int? checkOutType, int? qrCodeType, int? signInHidden, int? signOuted, int? locationDistance, int? cancellationEnabled, int? cancellationReviewRequired, int? cancellationTimeLimitHours, int? habitEducation, int? participationType, List<String> labels, bool? canEnroll, bool? participates
});




}
/// @nodoc
class __$ActivityCopyWithImpl<$Res>
    implements _$ActivityCopyWith<$Res> {
  __$ActivityCopyWithImpl(this._self, this._then);

  final _Activity _self;
  final $Res Function(_Activity) _then;

/// Create a copy of Activity
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? location = null,Object? startsAt = freezed,Object? coverUrl = freezed,Object? category = null,Object? endsAt = freezed,Object? enrollBeginAt = freezed,Object? enrollEndAt = freezed,Object? status = freezed,Object? statusName = freezed,Object? description = freezed,Object? organizer = freezed,Object? levelName = freezed,Object? smallTypeName = freezed,Object? activityCode = freezed,Object? bigTypeCode = freezed,Object? plate = freezed,Object? scope = freezed,Object? coOrganizer = freezed,Object? underOrganizer = freezed,Object? channel = freezed,Object? mainOrganizers = null,Object? organizers = null,Object? teachers = null,Object? enrollmentScopes = null,Object? enrollmentRules = null,Object? scoreRules = null,Object? courses = null,Object? totalNumber = freezed,Object? applicantsNumber = freezed,Object? siteRegistrationEnabled = freezed,Object? signInCount = freezed,Object? checkInScoreTimes = freezed,Object? checkOutType = freezed,Object? qrCodeType = freezed,Object? signInHidden = freezed,Object? signOuted = freezed,Object? locationDistance = freezed,Object? cancellationEnabled = freezed,Object? cancellationReviewRequired = freezed,Object? cancellationTimeLimitHours = freezed,Object? habitEducation = freezed,Object? participationType = freezed,Object? labels = null,Object? canEnroll = freezed,Object? participates = freezed,}) {
  return _then(_Activity(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,coverUrl: freezed == coverUrl ? _self.coverUrl : coverUrl // ignore: cast_nullable_to_non_nullable
as String?,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,enrollBeginAt: freezed == enrollBeginAt ? _self.enrollBeginAt : enrollBeginAt // ignore: cast_nullable_to_non_nullable
as DateTime?,enrollEndAt: freezed == enrollEndAt ? _self.enrollEndAt : enrollEndAt // ignore: cast_nullable_to_non_nullable
as DateTime?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as int?,statusName: freezed == statusName ? _self.statusName : statusName // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,organizer: freezed == organizer ? _self.organizer : organizer // ignore: cast_nullable_to_non_nullable
as String?,levelName: freezed == levelName ? _self.levelName : levelName // ignore: cast_nullable_to_non_nullable
as String?,smallTypeName: freezed == smallTypeName ? _self.smallTypeName : smallTypeName // ignore: cast_nullable_to_non_nullable
as String?,activityCode: freezed == activityCode ? _self.activityCode : activityCode // ignore: cast_nullable_to_non_nullable
as String?,bigTypeCode: freezed == bigTypeCode ? _self.bigTypeCode : bigTypeCode // ignore: cast_nullable_to_non_nullable
as String?,plate: freezed == plate ? _self.plate : plate // ignore: cast_nullable_to_non_nullable
as int?,scope: freezed == scope ? _self.scope : scope // ignore: cast_nullable_to_non_nullable
as int?,coOrganizer: freezed == coOrganizer ? _self.coOrganizer : coOrganizer // ignore: cast_nullable_to_non_nullable
as String?,underOrganizer: freezed == underOrganizer ? _self.underOrganizer : underOrganizer // ignore: cast_nullable_to_non_nullable
as String?,channel: freezed == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String?,mainOrganizers: null == mainOrganizers ? _self._mainOrganizers : mainOrganizers // ignore: cast_nullable_to_non_nullable
as List<String>,organizers: null == organizers ? _self._organizers : organizers // ignore: cast_nullable_to_non_nullable
as List<ActivityContact>,teachers: null == teachers ? _self._teachers : teachers // ignore: cast_nullable_to_non_nullable
as List<String>,enrollmentScopes: null == enrollmentScopes ? _self._enrollmentScopes : enrollmentScopes // ignore: cast_nullable_to_non_nullable
as List<String>,enrollmentRules: null == enrollmentRules ? _self._enrollmentRules : enrollmentRules // ignore: cast_nullable_to_non_nullable
as List<ActivityRoleRule>,scoreRules: null == scoreRules ? _self._scoreRules : scoreRules // ignore: cast_nullable_to_non_nullable
as List<ActivityRoleRule>,courses: null == courses ? _self._courses : courses // ignore: cast_nullable_to_non_nullable
as List<ActivityCourse>,totalNumber: freezed == totalNumber ? _self.totalNumber : totalNumber // ignore: cast_nullable_to_non_nullable
as int?,applicantsNumber: freezed == applicantsNumber ? _self.applicantsNumber : applicantsNumber // ignore: cast_nullable_to_non_nullable
as int?,siteRegistrationEnabled: freezed == siteRegistrationEnabled ? _self.siteRegistrationEnabled : siteRegistrationEnabled // ignore: cast_nullable_to_non_nullable
as int?,signInCount: freezed == signInCount ? _self.signInCount : signInCount // ignore: cast_nullable_to_non_nullable
as int?,checkInScoreTimes: freezed == checkInScoreTimes ? _self.checkInScoreTimes : checkInScoreTimes // ignore: cast_nullable_to_non_nullable
as int?,checkOutType: freezed == checkOutType ? _self.checkOutType : checkOutType // ignore: cast_nullable_to_non_nullable
as int?,qrCodeType: freezed == qrCodeType ? _self.qrCodeType : qrCodeType // ignore: cast_nullable_to_non_nullable
as int?,signInHidden: freezed == signInHidden ? _self.signInHidden : signInHidden // ignore: cast_nullable_to_non_nullable
as int?,signOuted: freezed == signOuted ? _self.signOuted : signOuted // ignore: cast_nullable_to_non_nullable
as int?,locationDistance: freezed == locationDistance ? _self.locationDistance : locationDistance // ignore: cast_nullable_to_non_nullable
as int?,cancellationEnabled: freezed == cancellationEnabled ? _self.cancellationEnabled : cancellationEnabled // ignore: cast_nullable_to_non_nullable
as int?,cancellationReviewRequired: freezed == cancellationReviewRequired ? _self.cancellationReviewRequired : cancellationReviewRequired // ignore: cast_nullable_to_non_nullable
as int?,cancellationTimeLimitHours: freezed == cancellationTimeLimitHours ? _self.cancellationTimeLimitHours : cancellationTimeLimitHours // ignore: cast_nullable_to_non_nullable
as int?,habitEducation: freezed == habitEducation ? _self.habitEducation : habitEducation // ignore: cast_nullable_to_non_nullable
as int?,participationType: freezed == participationType ? _self.participationType : participationType // ignore: cast_nullable_to_non_nullable
as int?,labels: null == labels ? _self._labels : labels // ignore: cast_nullable_to_non_nullable
as List<String>,canEnroll: freezed == canEnroll ? _self.canEnroll : canEnroll // ignore: cast_nullable_to_non_nullable
as bool?,participates: freezed == participates ? _self.participates : participates // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}


/// @nodoc
mixin _$ActivityCourse {

 String get name; DateTime? get startsAt; DateTime? get endsAt; String get location;
/// Create a copy of ActivityCourse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivityCourseCopyWith<ActivityCourse> get copyWith => _$ActivityCourseCopyWithImpl<ActivityCourse>(this as ActivityCourse, _$identity);

  /// Serializes this ActivityCourse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ActivityCourse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActivityCourse&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.location, _this.location) || other.location == _this.location));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ActivityCourse;
  return Object.hash(runtimeType,_this.name,_this.startsAt,_this.endsAt,_this.location);
}

@override
String toString() {
  final _this = this as ActivityCourse;
  return 'ActivityCourse(name: ${_this.name}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt}, location: ${_this.location})';
}


}

/// @nodoc
abstract mixin class $ActivityCourseCopyWith<$Res>  {
  factory $ActivityCourseCopyWith(ActivityCourse value, $Res Function(ActivityCourse) _then) = _$ActivityCourseCopyWithImpl;
@useResult
$Res call({
 String name, DateTime? startsAt, DateTime? endsAt, String location
});




}
/// @nodoc
class _$ActivityCourseCopyWithImpl<$Res>
    implements $ActivityCourseCopyWith<$Res> {
  _$ActivityCourseCopyWithImpl(this._self, this._then);

  final ActivityCourse _self;
  final $Res Function(ActivityCourse) _then;

/// Create a copy of ActivityCourse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? startsAt = freezed,Object? endsAt = freezed,Object? location = null,}) {
  return _then(ActivityCourse(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ActivityCourse].
extension ActivityCoursePatterns on ActivityCourse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActivityCourse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActivityCourse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActivityCourse value)  $default,){
final _that = this;
switch (_that) {
case _ActivityCourse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActivityCourse value)?  $default,){
final _that = this;
switch (_that) {
case _ActivityCourse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  DateTime? startsAt,  DateTime? endsAt,  String location)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ActivityCourse() when $default != null:
return $default(_that.name,_that.startsAt,_that.endsAt,_that.location);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  DateTime? startsAt,  DateTime? endsAt,  String location)  $default,) {final _that = this;
switch (_that) {
case _ActivityCourse():
return $default(_that.name,_that.startsAt,_that.endsAt,_that.location);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  DateTime? startsAt,  DateTime? endsAt,  String location)?  $default,) {final _that = this;
switch (_that) {
case _ActivityCourse() when $default != null:
return $default(_that.name,_that.startsAt,_that.endsAt,_that.location);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ActivityCourse implements ActivityCourse {
  const _ActivityCourse({this.name = '', this.startsAt, this.endsAt, this.location = ''});
  factory _ActivityCourse.fromJson(Map<String, dynamic> json) => _$ActivityCourseFromJson(json);

@override@JsonKey() final  String name;
@override final  DateTime? startsAt;
@override final  DateTime? endsAt;
@override@JsonKey() final  String location;

/// Create a copy of ActivityCourse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActivityCourseCopyWith<_ActivityCourse> get copyWith => __$ActivityCourseCopyWithImpl<_ActivityCourse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ActivityCourseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActivityCourse&&(identical(other.name, name) || other.name == name)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.location, location) || other.location == location));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,startsAt,endsAt,location);
}

@override
String toString() {
    return 'ActivityCourse(name: $name, startsAt: $startsAt, endsAt: $endsAt, location: $location)';
}


}

/// @nodoc
abstract mixin class _$ActivityCourseCopyWith<$Res> implements $ActivityCourseCopyWith<$Res> {
  factory _$ActivityCourseCopyWith(_ActivityCourse value, $Res Function(_ActivityCourse) _then) = __$ActivityCourseCopyWithImpl;
@override @useResult
$Res call({
 String name, DateTime? startsAt, DateTime? endsAt, String location
});




}
/// @nodoc
class __$ActivityCourseCopyWithImpl<$Res>
    implements _$ActivityCourseCopyWith<$Res> {
  __$ActivityCourseCopyWithImpl(this._self, this._then);

  final _ActivityCourse _self;
  final $Res Function(_ActivityCourse) _then;

/// Create a copy of ActivityCourse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? startsAt = freezed,Object? endsAt = freezed,Object? location = null,}) {
  return _then(_ActivityCourse(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
