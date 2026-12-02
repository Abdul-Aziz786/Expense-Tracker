// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recurring_input.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RecurringInput {

 String get name; int get amountCents; TransactionType get type; String get categoryId; String get accountId; Recurrence get frequency; DateTime get nextRunDate; String get note;
/// Create a copy of RecurringInput
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecurringInputCopyWith<RecurringInput> get copyWith => _$RecurringInputCopyWithImpl<RecurringInput>(this as RecurringInput, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RecurringInput;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecurringInput&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.amountCents, _this.amountCents) || other.amountCents == _this.amountCents)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.frequency, _this.frequency) || other.frequency == _this.frequency)&&(identical(other.nextRunDate, _this.nextRunDate) || other.nextRunDate == _this.nextRunDate)&&(identical(other.note, _this.note) || other.note == _this.note));
}


@override
int get hashCode {
  final _this = this as RecurringInput;
  return Object.hash(runtimeType,_this.name,_this.amountCents,_this.type,_this.categoryId,_this.accountId,_this.frequency,_this.nextRunDate,_this.note);
}

@override
String toString() {
  final _this = this as RecurringInput;
  return 'RecurringInput(name: ${_this.name}, amountCents: ${_this.amountCents}, type: ${_this.type}, categoryId: ${_this.categoryId}, accountId: ${_this.accountId}, frequency: ${_this.frequency}, nextRunDate: ${_this.nextRunDate}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $RecurringInputCopyWith<$Res>  {
  factory $RecurringInputCopyWith(RecurringInput value, $Res Function(RecurringInput) _then) = _$RecurringInputCopyWithImpl;
@useResult
$Res call({
 String name, int amountCents, TransactionType type, String categoryId, String accountId, Recurrence frequency, DateTime nextRunDate, String note
});




}
/// @nodoc
class _$RecurringInputCopyWithImpl<$Res>
    implements $RecurringInputCopyWith<$Res> {
  _$RecurringInputCopyWithImpl(this._self, this._then);

  final RecurringInput _self;
  final $Res Function(RecurringInput) _then;

/// Create a copy of RecurringInput
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? amountCents = null,Object? type = null,Object? categoryId = null,Object? accountId = null,Object? frequency = null,Object? nextRunDate = null,Object? note = null,}) {
  return _then(RecurringInput(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,frequency: null == frequency ? _self.frequency : frequency // ignore: cast_nullable_to_non_nullable
as Recurrence,nextRunDate: null == nextRunDate ? _self.nextRunDate : nextRunDate // ignore: cast_nullable_to_non_nullable
as DateTime,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [RecurringInput].
extension RecurringInputPatterns on RecurringInput {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecurringInput value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecurringInput() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecurringInput value)  $default,){
final _that = this;
switch (_that) {
case _RecurringInput():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecurringInput value)?  $default,){
final _that = this;
switch (_that) {
case _RecurringInput() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int amountCents,  TransactionType type,  String categoryId,  String accountId,  Recurrence frequency,  DateTime nextRunDate,  String note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecurringInput() when $default != null:
return $default(_that.name,_that.amountCents,_that.type,_that.categoryId,_that.accountId,_that.frequency,_that.nextRunDate,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int amountCents,  TransactionType type,  String categoryId,  String accountId,  Recurrence frequency,  DateTime nextRunDate,  String note)  $default,) {final _that = this;
switch (_that) {
case _RecurringInput():
return $default(_that.name,_that.amountCents,_that.type,_that.categoryId,_that.accountId,_that.frequency,_that.nextRunDate,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int amountCents,  TransactionType type,  String categoryId,  String accountId,  Recurrence frequency,  DateTime nextRunDate,  String note)?  $default,) {final _that = this;
switch (_that) {
case _RecurringInput() when $default != null:
return $default(_that.name,_that.amountCents,_that.type,_that.categoryId,_that.accountId,_that.frequency,_that.nextRunDate,_that.note);case _:
  return null;

}
}

}

/// @nodoc


class _RecurringInput implements RecurringInput {
  const _RecurringInput({required this.name, required this.amountCents, required this.type, required this.categoryId, required this.accountId, required this.frequency, required this.nextRunDate, this.note = ''});
  

@override final  String name;
@override final  int amountCents;
@override final  TransactionType type;
@override final  String categoryId;
@override final  String accountId;
@override final  Recurrence frequency;
@override final  DateTime nextRunDate;
@override@JsonKey() final  String note;

/// Create a copy of RecurringInput
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecurringInputCopyWith<_RecurringInput> get copyWith => __$RecurringInputCopyWithImpl<_RecurringInput>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecurringInput&&(identical(other.name, name) || other.name == name)&&(identical(other.amountCents, amountCents) || other.amountCents == amountCents)&&(identical(other.type, type) || other.type == type)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.frequency, frequency) || other.frequency == frequency)&&(identical(other.nextRunDate, nextRunDate) || other.nextRunDate == nextRunDate)&&(identical(other.note, note) || other.note == note));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,amountCents,type,categoryId,accountId,frequency,nextRunDate,note);
}

@override
String toString() {
    return 'RecurringInput(name: $name, amountCents: $amountCents, type: $type, categoryId: $categoryId, accountId: $accountId, frequency: $frequency, nextRunDate: $nextRunDate, note: $note)';
}


}

/// @nodoc
abstract mixin class _$RecurringInputCopyWith<$Res> implements $RecurringInputCopyWith<$Res> {
  factory _$RecurringInputCopyWith(_RecurringInput value, $Res Function(_RecurringInput) _then) = __$RecurringInputCopyWithImpl;
@override @useResult
$Res call({
 String name, int amountCents, TransactionType type, String categoryId, String accountId, Recurrence frequency, DateTime nextRunDate, String note
});




}
/// @nodoc
class __$RecurringInputCopyWithImpl<$Res>
    implements _$RecurringInputCopyWith<$Res> {
  __$RecurringInputCopyWithImpl(this._self, this._then);

  final _RecurringInput _self;
  final $Res Function(_RecurringInput) _then;

/// Create a copy of RecurringInput
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? amountCents = null,Object? type = null,Object? categoryId = null,Object? accountId = null,Object? frequency = null,Object? nextRunDate = null,Object? note = null,}) {
  return _then(_RecurringInput(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,frequency: null == frequency ? _self.frequency : frequency // ignore: cast_nullable_to_non_nullable
as Recurrence,nextRunDate: null == nextRunDate ? _self.nextRunDate : nextRunDate // ignore: cast_nullable_to_non_nullable
as DateTime,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
