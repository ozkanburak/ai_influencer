// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'generated_image.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GeneratedImage {

 String get id;@JsonKey(name: 'character_id') String get characterId;@JsonKey(name: 'user_id') String get userId;@JsonKey(name: 'scene_json') Map<String, dynamic> get sceneJson;@JsonKey(name: 'full_prompt_payload') Map<String, dynamic> get fullPromptPayload;@JsonKey(name: 'image_url') String get imageUrl; String get style;@JsonKey(name: 'created_at') DateTime get createdAt;
/// Create a copy of GeneratedImage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GeneratedImageCopyWith<GeneratedImage> get copyWith => _$GeneratedImageCopyWithImpl<GeneratedImage>(this as GeneratedImage, _$identity);

  /// Serializes this GeneratedImage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GeneratedImage&&(identical(other.id, id) || other.id == id)&&(identical(other.characterId, characterId) || other.characterId == characterId)&&(identical(other.userId, userId) || other.userId == userId)&&const DeepCollectionEquality().equals(other.sceneJson, sceneJson)&&const DeepCollectionEquality().equals(other.fullPromptPayload, fullPromptPayload)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.style, style) || other.style == style)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,characterId,userId,const DeepCollectionEquality().hash(sceneJson),const DeepCollectionEquality().hash(fullPromptPayload),imageUrl,style,createdAt);

@override
String toString() {
  return 'GeneratedImage(id: $id, characterId: $characterId, userId: $userId, sceneJson: $sceneJson, fullPromptPayload: $fullPromptPayload, imageUrl: $imageUrl, style: $style, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $GeneratedImageCopyWith<$Res>  {
  factory $GeneratedImageCopyWith(GeneratedImage value, $Res Function(GeneratedImage) _then) = _$GeneratedImageCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'character_id') String characterId,@JsonKey(name: 'user_id') String userId,@JsonKey(name: 'scene_json') Map<String, dynamic> sceneJson,@JsonKey(name: 'full_prompt_payload') Map<String, dynamic> fullPromptPayload,@JsonKey(name: 'image_url') String imageUrl, String style,@JsonKey(name: 'created_at') DateTime createdAt
});




}
/// @nodoc
class _$GeneratedImageCopyWithImpl<$Res>
    implements $GeneratedImageCopyWith<$Res> {
  _$GeneratedImageCopyWithImpl(this._self, this._then);

  final GeneratedImage _self;
  final $Res Function(GeneratedImage) _then;

/// Create a copy of GeneratedImage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? characterId = null,Object? userId = null,Object? sceneJson = null,Object? fullPromptPayload = null,Object? imageUrl = null,Object? style = null,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,characterId: null == characterId ? _self.characterId : characterId // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,sceneJson: null == sceneJson ? _self.sceneJson : sceneJson // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,fullPromptPayload: null == fullPromptPayload ? _self.fullPromptPayload : fullPromptPayload // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,imageUrl: null == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String,style: null == style ? _self.style : style // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [GeneratedImage].
extension GeneratedImagePatterns on GeneratedImage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GeneratedImage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GeneratedImage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GeneratedImage value)  $default,){
final _that = this;
switch (_that) {
case _GeneratedImage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GeneratedImage value)?  $default,){
final _that = this;
switch (_that) {
case _GeneratedImage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'character_id')  String characterId, @JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'scene_json')  Map<String, dynamic> sceneJson, @JsonKey(name: 'full_prompt_payload')  Map<String, dynamic> fullPromptPayload, @JsonKey(name: 'image_url')  String imageUrl,  String style, @JsonKey(name: 'created_at')  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GeneratedImage() when $default != null:
return $default(_that.id,_that.characterId,_that.userId,_that.sceneJson,_that.fullPromptPayload,_that.imageUrl,_that.style,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'character_id')  String characterId, @JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'scene_json')  Map<String, dynamic> sceneJson, @JsonKey(name: 'full_prompt_payload')  Map<String, dynamic> fullPromptPayload, @JsonKey(name: 'image_url')  String imageUrl,  String style, @JsonKey(name: 'created_at')  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _GeneratedImage():
return $default(_that.id,_that.characterId,_that.userId,_that.sceneJson,_that.fullPromptPayload,_that.imageUrl,_that.style,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'character_id')  String characterId, @JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'scene_json')  Map<String, dynamic> sceneJson, @JsonKey(name: 'full_prompt_payload')  Map<String, dynamic> fullPromptPayload, @JsonKey(name: 'image_url')  String imageUrl,  String style, @JsonKey(name: 'created_at')  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _GeneratedImage() when $default != null:
return $default(_that.id,_that.characterId,_that.userId,_that.sceneJson,_that.fullPromptPayload,_that.imageUrl,_that.style,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GeneratedImage implements GeneratedImage {
  const _GeneratedImage({required this.id, @JsonKey(name: 'character_id') required this.characterId, @JsonKey(name: 'user_id') required this.userId, @JsonKey(name: 'scene_json') required final  Map<String, dynamic> sceneJson, @JsonKey(name: 'full_prompt_payload') required final  Map<String, dynamic> fullPromptPayload, @JsonKey(name: 'image_url') required this.imageUrl, required this.style, @JsonKey(name: 'created_at') required this.createdAt}): _sceneJson = sceneJson,_fullPromptPayload = fullPromptPayload;
  factory _GeneratedImage.fromJson(Map<String, dynamic> json) => _$GeneratedImageFromJson(json);

@override final  String id;
@override@JsonKey(name: 'character_id') final  String characterId;
@override@JsonKey(name: 'user_id') final  String userId;
 final  Map<String, dynamic> _sceneJson;
@override@JsonKey(name: 'scene_json') Map<String, dynamic> get sceneJson {
  if (_sceneJson is EqualUnmodifiableMapView) return _sceneJson;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_sceneJson);
}

 final  Map<String, dynamic> _fullPromptPayload;
@override@JsonKey(name: 'full_prompt_payload') Map<String, dynamic> get fullPromptPayload {
  if (_fullPromptPayload is EqualUnmodifiableMapView) return _fullPromptPayload;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_fullPromptPayload);
}

@override@JsonKey(name: 'image_url') final  String imageUrl;
@override final  String style;
@override@JsonKey(name: 'created_at') final  DateTime createdAt;

/// Create a copy of GeneratedImage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GeneratedImageCopyWith<_GeneratedImage> get copyWith => __$GeneratedImageCopyWithImpl<_GeneratedImage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GeneratedImageToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _GeneratedImage&&(identical(other.id, id) || other.id == id)&&(identical(other.characterId, characterId) || other.characterId == characterId)&&(identical(other.userId, userId) || other.userId == userId)&&const DeepCollectionEquality().equals(other._sceneJson, _sceneJson)&&const DeepCollectionEquality().equals(other._fullPromptPayload, _fullPromptPayload)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.style, style) || other.style == style)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,characterId,userId,const DeepCollectionEquality().hash(_sceneJson),const DeepCollectionEquality().hash(_fullPromptPayload),imageUrl,style,createdAt);

@override
String toString() {
  return 'GeneratedImage(id: $id, characterId: $characterId, userId: $userId, sceneJson: $sceneJson, fullPromptPayload: $fullPromptPayload, imageUrl: $imageUrl, style: $style, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$GeneratedImageCopyWith<$Res> implements $GeneratedImageCopyWith<$Res> {
  factory _$GeneratedImageCopyWith(_GeneratedImage value, $Res Function(_GeneratedImage) _then) = __$GeneratedImageCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'character_id') String characterId,@JsonKey(name: 'user_id') String userId,@JsonKey(name: 'scene_json') Map<String, dynamic> sceneJson,@JsonKey(name: 'full_prompt_payload') Map<String, dynamic> fullPromptPayload,@JsonKey(name: 'image_url') String imageUrl, String style,@JsonKey(name: 'created_at') DateTime createdAt
});




}
/// @nodoc
class __$GeneratedImageCopyWithImpl<$Res>
    implements _$GeneratedImageCopyWith<$Res> {
  __$GeneratedImageCopyWithImpl(this._self, this._then);

  final _GeneratedImage _self;
  final $Res Function(_GeneratedImage) _then;

/// Create a copy of GeneratedImage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? characterId = null,Object? userId = null,Object? sceneJson = null,Object? fullPromptPayload = null,Object? imageUrl = null,Object? style = null,Object? createdAt = null,}) {
  return _then(_GeneratedImage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,characterId: null == characterId ? _self.characterId : characterId // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,sceneJson: null == sceneJson ? _self._sceneJson : sceneJson // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,fullPromptPayload: null == fullPromptPayload ? _self._fullPromptPayload : fullPromptPayload // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,imageUrl: null == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String,style: null == style ? _self.style : style // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
