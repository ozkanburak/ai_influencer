// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'character.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Character {

 String get id;@JsonKey(name: 'user_id') String get userId; String get name;@JsonKey(name: 'dna_json') Map<String, dynamic> get dnaJson;@JsonKey(name: 'reference_image_url') String? get referenceImageUrl;@JsonKey(name: 'style_tags') List<String> get styleTags;@JsonKey(name: 'is_main_character') bool get isMainCharacter;@JsonKey(name: 'created_at') DateTime get createdAt;
/// Create a copy of Character
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CharacterCopyWith<Character> get copyWith => _$CharacterCopyWithImpl<Character>(this as Character, _$identity);

  /// Serializes this Character to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Character&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other.dnaJson, dnaJson)&&(identical(other.referenceImageUrl, referenceImageUrl) || other.referenceImageUrl == referenceImageUrl)&&const DeepCollectionEquality().equals(other.styleTags, styleTags)&&(identical(other.isMainCharacter, isMainCharacter) || other.isMainCharacter == isMainCharacter)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,name,const DeepCollectionEquality().hash(dnaJson),referenceImageUrl,const DeepCollectionEquality().hash(styleTags),isMainCharacter,createdAt);

@override
String toString() {
  return 'Character(id: $id, userId: $userId, name: $name, dnaJson: $dnaJson, referenceImageUrl: $referenceImageUrl, styleTags: $styleTags, isMainCharacter: $isMainCharacter, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $CharacterCopyWith<$Res>  {
  factory $CharacterCopyWith(Character value, $Res Function(Character) _then) = _$CharacterCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, String name,@JsonKey(name: 'dna_json') Map<String, dynamic> dnaJson,@JsonKey(name: 'reference_image_url') String? referenceImageUrl,@JsonKey(name: 'style_tags') List<String> styleTags,@JsonKey(name: 'is_main_character') bool isMainCharacter,@JsonKey(name: 'created_at') DateTime createdAt
});




}
/// @nodoc
class _$CharacterCopyWithImpl<$Res>
    implements $CharacterCopyWith<$Res> {
  _$CharacterCopyWithImpl(this._self, this._then);

  final Character _self;
  final $Res Function(Character) _then;

/// Create a copy of Character
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? name = null,Object? dnaJson = null,Object? referenceImageUrl = freezed,Object? styleTags = null,Object? isMainCharacter = null,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,dnaJson: null == dnaJson ? _self.dnaJson : dnaJson // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,referenceImageUrl: freezed == referenceImageUrl ? _self.referenceImageUrl : referenceImageUrl // ignore: cast_nullable_to_non_nullable
as String?,styleTags: null == styleTags ? _self.styleTags : styleTags // ignore: cast_nullable_to_non_nullable
as List<String>,isMainCharacter: null == isMainCharacter ? _self.isMainCharacter : isMainCharacter // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [Character].
extension CharacterPatterns on Character {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Character value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Character() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Character value)  $default,){
final _that = this;
switch (_that) {
case _Character():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Character value)?  $default,){
final _that = this;
switch (_that) {
case _Character() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  String name, @JsonKey(name: 'dna_json')  Map<String, dynamic> dnaJson, @JsonKey(name: 'reference_image_url')  String? referenceImageUrl, @JsonKey(name: 'style_tags')  List<String> styleTags, @JsonKey(name: 'is_main_character')  bool isMainCharacter, @JsonKey(name: 'created_at')  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Character() when $default != null:
return $default(_that.id,_that.userId,_that.name,_that.dnaJson,_that.referenceImageUrl,_that.styleTags,_that.isMainCharacter,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  String name, @JsonKey(name: 'dna_json')  Map<String, dynamic> dnaJson, @JsonKey(name: 'reference_image_url')  String? referenceImageUrl, @JsonKey(name: 'style_tags')  List<String> styleTags, @JsonKey(name: 'is_main_character')  bool isMainCharacter, @JsonKey(name: 'created_at')  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _Character():
return $default(_that.id,_that.userId,_that.name,_that.dnaJson,_that.referenceImageUrl,_that.styleTags,_that.isMainCharacter,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'user_id')  String userId,  String name, @JsonKey(name: 'dna_json')  Map<String, dynamic> dnaJson, @JsonKey(name: 'reference_image_url')  String? referenceImageUrl, @JsonKey(name: 'style_tags')  List<String> styleTags, @JsonKey(name: 'is_main_character')  bool isMainCharacter, @JsonKey(name: 'created_at')  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _Character() when $default != null:
return $default(_that.id,_that.userId,_that.name,_that.dnaJson,_that.referenceImageUrl,_that.styleTags,_that.isMainCharacter,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Character implements Character {
  const _Character({required this.id, @JsonKey(name: 'user_id') required this.userId, required this.name, @JsonKey(name: 'dna_json') required final  Map<String, dynamic> dnaJson, @JsonKey(name: 'reference_image_url') this.referenceImageUrl, @JsonKey(name: 'style_tags') final  List<String> styleTags = const [], @JsonKey(name: 'is_main_character') this.isMainCharacter = false, @JsonKey(name: 'created_at') required this.createdAt}): _dnaJson = dnaJson,_styleTags = styleTags;
  factory _Character.fromJson(Map<String, dynamic> json) => _$CharacterFromJson(json);

@override final  String id;
@override@JsonKey(name: 'user_id') final  String userId;
@override final  String name;
 final  Map<String, dynamic> _dnaJson;
@override@JsonKey(name: 'dna_json') Map<String, dynamic> get dnaJson {
  if (_dnaJson is EqualUnmodifiableMapView) return _dnaJson;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_dnaJson);
}

@override@JsonKey(name: 'reference_image_url') final  String? referenceImageUrl;
 final  List<String> _styleTags;
@override@JsonKey(name: 'style_tags') List<String> get styleTags {
  if (_styleTags is EqualUnmodifiableListView) return _styleTags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_styleTags);
}

@override@JsonKey(name: 'is_main_character') final  bool isMainCharacter;
@override@JsonKey(name: 'created_at') final  DateTime createdAt;

/// Create a copy of Character
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CharacterCopyWith<_Character> get copyWith => __$CharacterCopyWithImpl<_Character>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CharacterToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Character&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other._dnaJson, _dnaJson)&&(identical(other.referenceImageUrl, referenceImageUrl) || other.referenceImageUrl == referenceImageUrl)&&const DeepCollectionEquality().equals(other._styleTags, _styleTags)&&(identical(other.isMainCharacter, isMainCharacter) || other.isMainCharacter == isMainCharacter)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,name,const DeepCollectionEquality().hash(_dnaJson),referenceImageUrl,const DeepCollectionEquality().hash(_styleTags),isMainCharacter,createdAt);

@override
String toString() {
  return 'Character(id: $id, userId: $userId, name: $name, dnaJson: $dnaJson, referenceImageUrl: $referenceImageUrl, styleTags: $styleTags, isMainCharacter: $isMainCharacter, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$CharacterCopyWith<$Res> implements $CharacterCopyWith<$Res> {
  factory _$CharacterCopyWith(_Character value, $Res Function(_Character) _then) = __$CharacterCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, String name,@JsonKey(name: 'dna_json') Map<String, dynamic> dnaJson,@JsonKey(name: 'reference_image_url') String? referenceImageUrl,@JsonKey(name: 'style_tags') List<String> styleTags,@JsonKey(name: 'is_main_character') bool isMainCharacter,@JsonKey(name: 'created_at') DateTime createdAt
});




}
/// @nodoc
class __$CharacterCopyWithImpl<$Res>
    implements _$CharacterCopyWith<$Res> {
  __$CharacterCopyWithImpl(this._self, this._then);

  final _Character _self;
  final $Res Function(_Character) _then;

/// Create a copy of Character
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? name = null,Object? dnaJson = null,Object? referenceImageUrl = freezed,Object? styleTags = null,Object? isMainCharacter = null,Object? createdAt = null,}) {
  return _then(_Character(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,dnaJson: null == dnaJson ? _self._dnaJson : dnaJson // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,referenceImageUrl: freezed == referenceImageUrl ? _self.referenceImageUrl : referenceImageUrl // ignore: cast_nullable_to_non_nullable
as String?,styleTags: null == styleTags ? _self._styleTags : styleTags // ignore: cast_nullable_to_non_nullable
as List<String>,isMainCharacter: null == isMainCharacter ? _self.isMainCharacter : isMainCharacter // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
