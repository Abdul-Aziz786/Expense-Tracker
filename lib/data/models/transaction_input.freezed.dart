// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transaction_input.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TransactionInput {

 int get amountCents; TransactionType get type; String get categoryId; String get accountId; String get note; DateTime get occurredAt; String? get attachmentPath; bool get isRecurring; String? get recurringRuleId;
/// Create a copy of TransactionInput
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionInputCopyWith<TransactionInput> get copyWith => _$TransactionInputCopyWithImpl<TransactionInput>(this as TransactionInput, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TransactionInput;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionInput&&(identical(other.amountCents, _this.amountCents) || other.amountCents == _this.amountCents)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.occurredAt, _this.occurredAt) || other.occurredAt == _this.occurredAt)&&(identical(other.attachmentPath, _this.attachmentPath) || other.attachmentPath == _this.attachmentPath)&&(identical(other.isRecurring, _this.isRecurring) || other.isRecurring == _this.isRecurring)&&(identical(other.recurringRuleId, _this.recurringRuleId) || other.recurringRuleId == _this.recurringRuleId));
}


@override
int get hashCode {
  final _this = this as TransactionInput;
  return Object.hash(runtimeType,_this.amountCents,_this.type,_this.categoryId,_this.accountId,_this.note,_this.occurredAt,_this.attachmentPath,_this.isRecurring,_this.recurringRuleId);
}

@override
String toString() {
  final _this = this as TransactionInput;
  return 'TransactionInput(amountCents: ${_this.amountCents}, type: ${_this.type}, categoryId: ${_this.categoryId}, accountId: ${_this.accountId}, note: ${_this.note}, occurredAt: ${_this.occurredAt}, attachmentPath: ${_this.attachmentPath}, isRecurring: ${_this.isRecurring}, recurringRuleId: ${_this.recurringRuleId})';
}


}

/// @nodoc
abstract mixin class $TransactionInputCopyWith<$Res>  {
  factory $TransactionInputCopyWith(TransactionInput value, $Res Function(TransactionInput) _then) = _$TransactionInputCopyWithImpl;
@useResult
$Res call({
 int amountCents, TransactionType type, String categoryId, String accountId, String note, DateTime occurredAt, String? attachmentPath, bool isRecurring, String? recurringRuleId
});




}
/// @nodoc
class _$TransactionInputCopyWithImpl<$Res>
    implements $TransactionInputCopyWith<$Res> {
  _$TransactionInputCopyWithImpl(this._self, this._then);

  final TransactionInput _self;
  final $Res Function(TransactionInput) _then;

/// Create a copy of TransactionInput
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? amountCents = null,Object? type = null,Object? categoryId = null,Object? accountId = null,Object? note = null,Object? occurredAt = null,Object? attachmentPath = freezed,Object? isRecurring = null,Object? recurringRuleId = freezed,}) {
  return _then(TransactionInput(
amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,attachmentPath: freezed == attachmentPath ? _self.attachmentPath : attachmentPath // ignore: cast_nullable_to_non_nullable
as String?,isRecurring: null == isRecurring ? _self.isRecurring : isRecurring // ignore: cast_nullable_to_non_nullable
as bool,recurringRuleId: freezed == recurringRuleId ? _self.recurringRuleId : recurringRuleId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TransactionInput].
extension TransactionInputPatterns on TransactionInput {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TransactionInput value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TransactionInput() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TransactionInput value)  $default,){
final _that = this;
switch (_that) {
case _TransactionInput():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TransactionInput value)?  $default,){
final _that = this;
switch (_that) {
case _TransactionInput() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int amountCents,  TransactionType type,  String categoryId,  String accountId,  String note,  DateTime occurredAt,  String? attachmentPath,  bool isRecurring,  String? recurringRuleId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TransactionInput() when $default != null:
return $default(_that.amountCents,_that.type,_that.categoryId,_that.accountId,_that.note,_that.occurredAt,_that.attachmentPath,_that.isRecurring,_that.recurringRuleId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int amountCents,  TransactionType type,  String categoryId,  String accountId,  String note,  DateTime occurredAt,  String? attachmentPath,  bool isRecurring,  String? recurringRuleId)  $default,) {final _that = this;
switch (_that) {
case _TransactionInput():
return $default(_that.amountCents,_that.type,_that.categoryId,_that.accountId,_that.note,_that.occurredAt,_that.attachmentPath,_that.isRecurring,_that.recurringRuleId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int amountCents,  TransactionType type,  String categoryId,  String accountId,  String note,  DateTime occurredAt,  String? attachmentPath,  bool isRecurring,  String? recurringRuleId)?  $default,) {final _that = this;
switch (_that) {
case _TransactionInput() when $default != null:
return $default(_that.amountCents,_that.type,_that.categoryId,_that.accountId,_that.note,_that.occurredAt,_that.attachmentPath,_that.isRecurring,_that.recurringRuleId);case _:
  return null;

}
}

}

/// @nodoc


class _TransactionInput extends TransactionInput {
  const _TransactionInput({required this.amountCents, required this.type, required this.categoryId, required this.accountId, required this.note, required this.occurredAt, this.attachmentPath, this.isRecurring = false, this.recurringRuleId}): super._();
  

@override final  int amountCents;
@override final  TransactionType type;
@override final  String categoryId;
@override final  String accountId;
@override final  String note;
@override final  DateTime occurredAt;
@override final  String? attachmentPath;
@override@JsonKey() final  bool isRecurring;
@override final  String? recurringRuleId;

/// Create a copy of TransactionInput
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionInputCopyWith<_TransactionInput> get copyWith => __$TransactionInputCopyWithImpl<_TransactionInput>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TransactionInput&&(identical(other.amountCents, amountCents) || other.amountCents == amountCents)&&(identical(other.type, type) || other.type == type)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.note, note) || other.note == note)&&(identical(other.occurredAt, occurredAt) || other.occurredAt == occurredAt)&&(identical(other.attachmentPath, attachmentPath) || other.attachmentPath == attachmentPath)&&(identical(other.isRecurring, isRecurring) || other.isRecurring == isRecurring)&&(identical(other.recurringRuleId, recurringRuleId) || other.recurringRuleId == recurringRuleId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,amountCents,type,categoryId,accountId,note,occurredAt,attachmentPath,isRecurring,recurringRuleId);
}

@override
String toString() {
    return 'TransactionInput(amountCents: $amountCents, type: $type, categoryId: $categoryId, accountId: $accountId, note: $note, occurredAt: $occurredAt, attachmentPath: $attachmentPath, isRecurring: $isRecurring, recurringRuleId: $recurringRuleId)';
}


}

/// @nodoc
abstract mixin class _$TransactionInputCopyWith<$Res> implements $TransactionInputCopyWith<$Res> {
  factory _$TransactionInputCopyWith(_TransactionInput value, $Res Function(_TransactionInput) _then) = __$TransactionInputCopyWithImpl;
@override @useResult
$Res call({
 int amountCents, TransactionType type, String categoryId, String accountId, String note, DateTime occurredAt, String? attachmentPath, bool isRecurring, String? recurringRuleId
});




}
/// @nodoc
class __$TransactionInputCopyWithImpl<$Res>
    implements _$TransactionInputCopyWith<$Res> {
  __$TransactionInputCopyWithImpl(this._self, this._then);

  final _TransactionInput _self;
  final $Res Function(_TransactionInput) _then;

/// Create a copy of TransactionInput
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? amountCents = null,Object? type = null,Object? categoryId = null,Object? accountId = null,Object? note = null,Object? occurredAt = null,Object? attachmentPath = freezed,Object? isRecurring = null,Object? recurringRuleId = freezed,}) {
  return _then(_TransactionInput(
amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,attachmentPath: freezed == attachmentPath ? _self.attachmentPath : attachmentPath // ignore: cast_nullable_to_non_nullable
as String?,isRecurring: null == isRecurring ? _self.isRecurring : isRecurring // ignore: cast_nullable_to_non_nullable
as bool,recurringRuleId: freezed == recurringRuleId ? _self.recurringRuleId : recurringRuleId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
