// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'network_inspector_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NetworkInspectorState {

 List<NetworkRequestRecord> get records; List<String> get availableMethods; String get searchQuery; String? get method; NetworkStatusFilter get statusFilter; int get totalCount;
/// Create a copy of NetworkInspectorState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NetworkInspectorStateCopyWith<NetworkInspectorState> get copyWith => _$NetworkInspectorStateCopyWithImpl<NetworkInspectorState>(this as NetworkInspectorState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as NetworkInspectorState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NetworkInspectorState&&const DeepCollectionEquality().equals(other.records, _this.records)&&const DeepCollectionEquality().equals(other.availableMethods, _this.availableMethods)&&(identical(other.searchQuery, _this.searchQuery) || other.searchQuery == _this.searchQuery)&&(identical(other.method, _this.method) || other.method == _this.method)&&(identical(other.statusFilter, _this.statusFilter) || other.statusFilter == _this.statusFilter)&&(identical(other.totalCount, _this.totalCount) || other.totalCount == _this.totalCount));
}


@override
int get hashCode {
  final _this = this as NetworkInspectorState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.records),const DeepCollectionEquality().hash(_this.availableMethods),_this.searchQuery,_this.method,_this.statusFilter,_this.totalCount);
}



}

/// @nodoc
abstract mixin class $NetworkInspectorStateCopyWith<$Res>  {
  factory $NetworkInspectorStateCopyWith(NetworkInspectorState value, $Res Function(NetworkInspectorState) _then) = _$NetworkInspectorStateCopyWithImpl;
@useResult
$Res call({
 List<NetworkRequestRecord> records, List<String> availableMethods, String searchQuery, String? method, NetworkStatusFilter statusFilter, int totalCount
});




}
/// @nodoc
class _$NetworkInspectorStateCopyWithImpl<$Res>
    implements $NetworkInspectorStateCopyWith<$Res> {
  _$NetworkInspectorStateCopyWithImpl(this._self, this._then);

  final NetworkInspectorState _self;
  final $Res Function(NetworkInspectorState) _then;

/// Create a copy of NetworkInspectorState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? records = null,Object? availableMethods = null,Object? searchQuery = null,Object? method = freezed,Object? statusFilter = null,Object? totalCount = null,}) {
  return _then(NetworkInspectorState(
records: null == records ? _self.records : records // ignore: cast_nullable_to_non_nullable
as List<NetworkRequestRecord>,availableMethods: null == availableMethods ? _self.availableMethods : availableMethods // ignore: cast_nullable_to_non_nullable
as List<String>,searchQuery: null == searchQuery ? _self.searchQuery : searchQuery // ignore: cast_nullable_to_non_nullable
as String,method: freezed == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String?,statusFilter: null == statusFilter ? _self.statusFilter : statusFilter // ignore: cast_nullable_to_non_nullable
as NetworkStatusFilter,totalCount: null == totalCount ? _self.totalCount : totalCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [NetworkInspectorState].
extension NetworkInspectorStatePatterns on NetworkInspectorState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NetworkInspectorState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NetworkInspectorState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NetworkInspectorState value)  $default,){
final _that = this;
switch (_that) {
case _NetworkInspectorState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NetworkInspectorState value)?  $default,){
final _that = this;
switch (_that) {
case _NetworkInspectorState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<NetworkRequestRecord> records,  List<String> availableMethods,  String searchQuery,  String? method,  NetworkStatusFilter statusFilter,  int totalCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NetworkInspectorState() when $default != null:
return $default(_that.records,_that.availableMethods,_that.searchQuery,_that.method,_that.statusFilter,_that.totalCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<NetworkRequestRecord> records,  List<String> availableMethods,  String searchQuery,  String? method,  NetworkStatusFilter statusFilter,  int totalCount)  $default,) {final _that = this;
switch (_that) {
case _NetworkInspectorState():
return $default(_that.records,_that.availableMethods,_that.searchQuery,_that.method,_that.statusFilter,_that.totalCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<NetworkRequestRecord> records,  List<String> availableMethods,  String searchQuery,  String? method,  NetworkStatusFilter statusFilter,  int totalCount)?  $default,) {final _that = this;
switch (_that) {
case _NetworkInspectorState() when $default != null:
return $default(_that.records,_that.availableMethods,_that.searchQuery,_that.method,_that.statusFilter,_that.totalCount);case _:
  return null;

}
}

}

/// @nodoc


class _NetworkInspectorState implements NetworkInspectorState {
  const _NetworkInspectorState({ List<NetworkRequestRecord> records = const [],  List<String> availableMethods = const [], this.searchQuery = '', this.method, this.statusFilter = NetworkStatusFilter.all, this.totalCount = 0}): _records = records,_availableMethods = availableMethods;
  

 final  List<NetworkRequestRecord> _records;
@override@JsonKey() List<NetworkRequestRecord> get records {
  if (_records is EqualUnmodifiableListView) return _records;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_records);
}

 final  List<String> _availableMethods;
@override@JsonKey() List<String> get availableMethods {
  if (_availableMethods is EqualUnmodifiableListView) return _availableMethods;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_availableMethods);
}

@override@JsonKey() final  String searchQuery;
@override final  String? method;
@override@JsonKey() final  NetworkStatusFilter statusFilter;
@override@JsonKey() final  int totalCount;

/// Create a copy of NetworkInspectorState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NetworkInspectorStateCopyWith<_NetworkInspectorState> get copyWith => __$NetworkInspectorStateCopyWithImpl<_NetworkInspectorState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NetworkInspectorState&&const DeepCollectionEquality().equals(other.records, _records)&&const DeepCollectionEquality().equals(other.availableMethods, _availableMethods)&&(identical(other.searchQuery, searchQuery) || other.searchQuery == searchQuery)&&(identical(other.method, method) || other.method == method)&&(identical(other.statusFilter, statusFilter) || other.statusFilter == statusFilter)&&(identical(other.totalCount, totalCount) || other.totalCount == totalCount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_records),const DeepCollectionEquality().hash(_availableMethods),searchQuery,method,statusFilter,totalCount);
}



}

/// @nodoc
abstract mixin class _$NetworkInspectorStateCopyWith<$Res> implements $NetworkInspectorStateCopyWith<$Res> {
  factory _$NetworkInspectorStateCopyWith(_NetworkInspectorState value, $Res Function(_NetworkInspectorState) _then) = __$NetworkInspectorStateCopyWithImpl;
@override @useResult
$Res call({
 List<NetworkRequestRecord> records, List<String> availableMethods, String searchQuery, String? method, NetworkStatusFilter statusFilter, int totalCount
});




}
/// @nodoc
class __$NetworkInspectorStateCopyWithImpl<$Res>
    implements _$NetworkInspectorStateCopyWith<$Res> {
  __$NetworkInspectorStateCopyWithImpl(this._self, this._then);

  final _NetworkInspectorState _self;
  final $Res Function(_NetworkInspectorState) _then;

/// Create a copy of NetworkInspectorState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? records = null,Object? availableMethods = null,Object? searchQuery = null,Object? method = freezed,Object? statusFilter = null,Object? totalCount = null,}) {
  return _then(_NetworkInspectorState(
records: null == records ? _self._records : records // ignore: cast_nullable_to_non_nullable
as List<NetworkRequestRecord>,availableMethods: null == availableMethods ? _self._availableMethods : availableMethods // ignore: cast_nullable_to_non_nullable
as List<String>,searchQuery: null == searchQuery ? _self.searchQuery : searchQuery // ignore: cast_nullable_to_non_nullable
as String,method: freezed == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String?,statusFilter: null == statusFilter ? _self.statusFilter : statusFilter // ignore: cast_nullable_to_non_nullable
as NetworkStatusFilter,totalCount: null == totalCount ? _self.totalCount : totalCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
