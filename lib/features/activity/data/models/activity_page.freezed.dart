// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'activity_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ActivityPageResult {

 List<Activity> get records; int get current; int get pages; int get total;
/// Create a copy of ActivityPageResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivityPageResultCopyWith<ActivityPageResult> get copyWith => _$ActivityPageResultCopyWithImpl<ActivityPageResult>(this as ActivityPageResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ActivityPageResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActivityPageResult&&const DeepCollectionEquality().equals(other.records, _this.records)&&(identical(other.current, _this.current) || other.current == _this.current)&&(identical(other.pages, _this.pages) || other.pages == _this.pages)&&(identical(other.total, _this.total) || other.total == _this.total));
}


@override
int get hashCode {
  final _this = this as ActivityPageResult;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.records),_this.current,_this.pages,_this.total);
}

@override
String toString() {
  final _this = this as ActivityPageResult;
  return 'ActivityPageResult(records: ${_this.records}, current: ${_this.current}, pages: ${_this.pages}, total: ${_this.total})';
}


}

/// @nodoc
abstract mixin class $ActivityPageResultCopyWith<$Res>  {
  factory $ActivityPageResultCopyWith(ActivityPageResult value, $Res Function(ActivityPageResult) _then) = _$ActivityPageResultCopyWithImpl;
@useResult
$Res call({
 List<Activity> records, int current, int pages, int total
});




}
/// @nodoc
class _$ActivityPageResultCopyWithImpl<$Res>
    implements $ActivityPageResultCopyWith<$Res> {
  _$ActivityPageResultCopyWithImpl(this._self, this._then);

  final ActivityPageResult _self;
  final $Res Function(ActivityPageResult) _then;

/// Create a copy of ActivityPageResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? records = null,Object? current = null,Object? pages = null,Object? total = null,}) {
  return _then(ActivityPageResult(
records: null == records ? _self.records : records // ignore: cast_nullable_to_non_nullable
as List<Activity>,current: null == current ? _self.current : current // ignore: cast_nullable_to_non_nullable
as int,pages: null == pages ? _self.pages : pages // ignore: cast_nullable_to_non_nullable
as int,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ActivityPageResult].
extension ActivityPageResultPatterns on ActivityPageResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActivityPageResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActivityPageResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActivityPageResult value)  $default,){
final _that = this;
switch (_that) {
case _ActivityPageResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActivityPageResult value)?  $default,){
final _that = this;
switch (_that) {
case _ActivityPageResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Activity> records,  int current,  int pages,  int total)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ActivityPageResult() when $default != null:
return $default(_that.records,_that.current,_that.pages,_that.total);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Activity> records,  int current,  int pages,  int total)  $default,) {final _that = this;
switch (_that) {
case _ActivityPageResult():
return $default(_that.records,_that.current,_that.pages,_that.total);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Activity> records,  int current,  int pages,  int total)?  $default,) {final _that = this;
switch (_that) {
case _ActivityPageResult() when $default != null:
return $default(_that.records,_that.current,_that.pages,_that.total);case _:
  return null;

}
}

}

/// @nodoc


class _ActivityPageResult implements ActivityPageResult {
  const _ActivityPageResult({ List<Activity> records = const <Activity>[], this.current = 1, this.pages = 0, this.total = 0}): _records = records;
  

 final  List<Activity> _records;
@override@JsonKey() List<Activity> get records {
  if (_records is EqualUnmodifiableListView) return _records;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_records);
}

@override@JsonKey() final  int current;
@override@JsonKey() final  int pages;
@override@JsonKey() final  int total;

/// Create a copy of ActivityPageResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActivityPageResultCopyWith<_ActivityPageResult> get copyWith => __$ActivityPageResultCopyWithImpl<_ActivityPageResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActivityPageResult&&const DeepCollectionEquality().equals(other.records, _records)&&(identical(other.current, current) || other.current == current)&&(identical(other.pages, pages) || other.pages == pages)&&(identical(other.total, total) || other.total == total));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_records),current,pages,total);
}

@override
String toString() {
    return 'ActivityPageResult(records: $records, current: $current, pages: $pages, total: $total)';
}


}

/// @nodoc
abstract mixin class _$ActivityPageResultCopyWith<$Res> implements $ActivityPageResultCopyWith<$Res> {
  factory _$ActivityPageResultCopyWith(_ActivityPageResult value, $Res Function(_ActivityPageResult) _then) = __$ActivityPageResultCopyWithImpl;
@override @useResult
$Res call({
 List<Activity> records, int current, int pages, int total
});




}
/// @nodoc
class __$ActivityPageResultCopyWithImpl<$Res>
    implements _$ActivityPageResultCopyWith<$Res> {
  __$ActivityPageResultCopyWithImpl(this._self, this._then);

  final _ActivityPageResult _self;
  final $Res Function(_ActivityPageResult) _then;

/// Create a copy of ActivityPageResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? records = null,Object? current = null,Object? pages = null,Object? total = null,}) {
  return _then(_ActivityPageResult(
records: null == records ? _self._records : records // ignore: cast_nullable_to_non_nullable
as List<Activity>,current: null == current ? _self.current : current // ignore: cast_nullable_to_non_nullable
as int,pages: null == pages ? _self.pages : pages // ignore: cast_nullable_to_non_nullable
as int,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$ActivityQuery {

 String get keyword; String get startDate; String get actLevel; String get actSmallClassName; String get actBigType; int? get status; int get orderBy; int get size; int get plate;
/// Create a copy of ActivityQuery
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivityQueryCopyWith<ActivityQuery> get copyWith => _$ActivityQueryCopyWithImpl<ActivityQuery>(this as ActivityQuery, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ActivityQuery;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActivityQuery&&(identical(other.keyword, _this.keyword) || other.keyword == _this.keyword)&&(identical(other.startDate, _this.startDate) || other.startDate == _this.startDate)&&(identical(other.actLevel, _this.actLevel) || other.actLevel == _this.actLevel)&&(identical(other.actSmallClassName, _this.actSmallClassName) || other.actSmallClassName == _this.actSmallClassName)&&(identical(other.actBigType, _this.actBigType) || other.actBigType == _this.actBigType)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.orderBy, _this.orderBy) || other.orderBy == _this.orderBy)&&(identical(other.size, _this.size) || other.size == _this.size)&&(identical(other.plate, _this.plate) || other.plate == _this.plate));
}


@override
int get hashCode {
  final _this = this as ActivityQuery;
  return Object.hash(runtimeType,_this.keyword,_this.startDate,_this.actLevel,_this.actSmallClassName,_this.actBigType,_this.status,_this.orderBy,_this.size,_this.plate);
}

@override
String toString() {
  final _this = this as ActivityQuery;
  return 'ActivityQuery(keyword: ${_this.keyword}, startDate: ${_this.startDate}, actLevel: ${_this.actLevel}, actSmallClassName: ${_this.actSmallClassName}, actBigType: ${_this.actBigType}, status: ${_this.status}, orderBy: ${_this.orderBy}, size: ${_this.size}, plate: ${_this.plate})';
}


}

/// @nodoc
abstract mixin class $ActivityQueryCopyWith<$Res>  {
  factory $ActivityQueryCopyWith(ActivityQuery value, $Res Function(ActivityQuery) _then) = _$ActivityQueryCopyWithImpl;
@useResult
$Res call({
 String keyword, String startDate, String actLevel, String actSmallClassName, String actBigType, int? status, int orderBy, int size, int plate
});




}
/// @nodoc
class _$ActivityQueryCopyWithImpl<$Res>
    implements $ActivityQueryCopyWith<$Res> {
  _$ActivityQueryCopyWithImpl(this._self, this._then);

  final ActivityQuery _self;
  final $Res Function(ActivityQuery) _then;

/// Create a copy of ActivityQuery
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? keyword = null,Object? startDate = null,Object? actLevel = null,Object? actSmallClassName = null,Object? actBigType = null,Object? status = freezed,Object? orderBy = null,Object? size = null,Object? plate = null,}) {
  return _then(ActivityQuery(
keyword: null == keyword ? _self.keyword : keyword // ignore: cast_nullable_to_non_nullable
as String,startDate: null == startDate ? _self.startDate : startDate // ignore: cast_nullable_to_non_nullable
as String,actLevel: null == actLevel ? _self.actLevel : actLevel // ignore: cast_nullable_to_non_nullable
as String,actSmallClassName: null == actSmallClassName ? _self.actSmallClassName : actSmallClassName // ignore: cast_nullable_to_non_nullable
as String,actBigType: null == actBigType ? _self.actBigType : actBigType // ignore: cast_nullable_to_non_nullable
as String,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as int?,orderBy: null == orderBy ? _self.orderBy : orderBy // ignore: cast_nullable_to_non_nullable
as int,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,plate: null == plate ? _self.plate : plate // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ActivityQuery].
extension ActivityQueryPatterns on ActivityQuery {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActivityQuery value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActivityQuery() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActivityQuery value)  $default,){
final _that = this;
switch (_that) {
case _ActivityQuery():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActivityQuery value)?  $default,){
final _that = this;
switch (_that) {
case _ActivityQuery() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String keyword,  String startDate,  String actLevel,  String actSmallClassName,  String actBigType,  int? status,  int orderBy,  int size,  int plate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ActivityQuery() when $default != null:
return $default(_that.keyword,_that.startDate,_that.actLevel,_that.actSmallClassName,_that.actBigType,_that.status,_that.orderBy,_that.size,_that.plate);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String keyword,  String startDate,  String actLevel,  String actSmallClassName,  String actBigType,  int? status,  int orderBy,  int size,  int plate)  $default,) {final _that = this;
switch (_that) {
case _ActivityQuery():
return $default(_that.keyword,_that.startDate,_that.actLevel,_that.actSmallClassName,_that.actBigType,_that.status,_that.orderBy,_that.size,_that.plate);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String keyword,  String startDate,  String actLevel,  String actSmallClassName,  String actBigType,  int? status,  int orderBy,  int size,  int plate)?  $default,) {final _that = this;
switch (_that) {
case _ActivityQuery() when $default != null:
return $default(_that.keyword,_that.startDate,_that.actLevel,_that.actSmallClassName,_that.actBigType,_that.status,_that.orderBy,_that.size,_that.plate);case _:
  return null;

}
}

}

/// @nodoc


class _ActivityQuery implements ActivityQuery {
  const _ActivityQuery({this.keyword = '', this.startDate = '', this.actLevel = '', this.actSmallClassName = '', this.actBigType = '', this.status, this.orderBy = 1, this.size = 100, this.plate = 1});
  

@override@JsonKey() final  String keyword;
@override@JsonKey() final  String startDate;
@override@JsonKey() final  String actLevel;
@override@JsonKey() final  String actSmallClassName;
@override@JsonKey() final  String actBigType;
@override final  int? status;
@override@JsonKey() final  int orderBy;
@override@JsonKey() final  int size;
@override@JsonKey() final  int plate;

/// Create a copy of ActivityQuery
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActivityQueryCopyWith<_ActivityQuery> get copyWith => __$ActivityQueryCopyWithImpl<_ActivityQuery>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActivityQuery&&(identical(other.keyword, keyword) || other.keyword == keyword)&&(identical(other.startDate, startDate) || other.startDate == startDate)&&(identical(other.actLevel, actLevel) || other.actLevel == actLevel)&&(identical(other.actSmallClassName, actSmallClassName) || other.actSmallClassName == actSmallClassName)&&(identical(other.actBigType, actBigType) || other.actBigType == actBigType)&&(identical(other.status, status) || other.status == status)&&(identical(other.orderBy, orderBy) || other.orderBy == orderBy)&&(identical(other.size, size) || other.size == size)&&(identical(other.plate, plate) || other.plate == plate));
}


@override
int get hashCode {
    return Object.hash(runtimeType,keyword,startDate,actLevel,actSmallClassName,actBigType,status,orderBy,size,plate);
}

@override
String toString() {
    return 'ActivityQuery(keyword: $keyword, startDate: $startDate, actLevel: $actLevel, actSmallClassName: $actSmallClassName, actBigType: $actBigType, status: $status, orderBy: $orderBy, size: $size, plate: $plate)';
}


}

/// @nodoc
abstract mixin class _$ActivityQueryCopyWith<$Res> implements $ActivityQueryCopyWith<$Res> {
  factory _$ActivityQueryCopyWith(_ActivityQuery value, $Res Function(_ActivityQuery) _then) = __$ActivityQueryCopyWithImpl;
@override @useResult
$Res call({
 String keyword, String startDate, String actLevel, String actSmallClassName, String actBigType, int? status, int orderBy, int size, int plate
});




}
/// @nodoc
class __$ActivityQueryCopyWithImpl<$Res>
    implements _$ActivityQueryCopyWith<$Res> {
  __$ActivityQueryCopyWithImpl(this._self, this._then);

  final _ActivityQuery _self;
  final $Res Function(_ActivityQuery) _then;

/// Create a copy of ActivityQuery
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? keyword = null,Object? startDate = null,Object? actLevel = null,Object? actSmallClassName = null,Object? actBigType = null,Object? status = freezed,Object? orderBy = null,Object? size = null,Object? plate = null,}) {
  return _then(_ActivityQuery(
keyword: null == keyword ? _self.keyword : keyword // ignore: cast_nullable_to_non_nullable
as String,startDate: null == startDate ? _self.startDate : startDate // ignore: cast_nullable_to_non_nullable
as String,actLevel: null == actLevel ? _self.actLevel : actLevel // ignore: cast_nullable_to_non_nullable
as String,actSmallClassName: null == actSmallClassName ? _self.actSmallClassName : actSmallClassName // ignore: cast_nullable_to_non_nullable
as String,actBigType: null == actBigType ? _self.actBigType : actBigType // ignore: cast_nullable_to_non_nullable
as String,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as int?,orderBy: null == orderBy ? _self.orderBy : orderBy // ignore: cast_nullable_to_non_nullable
as int,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,plate: null == plate ? _self.plate : plate // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
