// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'generated_video.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GeneratedVideo {

 String get id;@JsonKey(name: 'character_id') String get characterId;@JsonKey(name: 'user_id') String get userId;@JsonKey(name: 'source_image_url') String get sourceImageUrl; String get prompt;/// Süre (saniye): 4–16
 int get duration;/// Çözünürlük: 540, 720, 1080
 int get resolution;/// Ses açık/kapalı
 bool get audio;/// Oluşturulan video URL'si (Replicate → Supabase Storage veya remote)
@JsonKey(name: 'video_url') String? get videoUrl;/// Harcanan kredi miktarı
@JsonKey(name: 'credit_cost') int get creditCost;/// pending, processing, succeeded, failed
 String get status;@JsonKey(name: 'created_at') DateTime get createdAt;
/// Create a copy of GeneratedVideo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GeneratedVideoCopyWith<GeneratedVideo> get copyWith => _$GeneratedVideoCopyWithImpl<GeneratedVideo>(this as GeneratedVideo, _$identity);

  /// Serializes this GeneratedVideo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GeneratedVideo&&(identical(other.id, id) || other.id == id)&&(identical(other.characterId, characterId) || other.characterId == characterId)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.sourceImageUrl, sourceImageUrl) || other.sourceImageUrl == sourceImageUrl)&&(identical(other.prompt, prompt) || other.prompt == prompt)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.resolution, resolution) || other.resolution == resolution)&&(identical(other.audio, audio) || other.audio == audio)&&(identical(other.videoUrl, videoUrl) || other.videoUrl == videoUrl)&&(identical(other.creditCost, creditCost) || other.creditCost == creditCost)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,characterId,userId,sourceImageUrl,prompt,duration,resolution,audio,videoUrl,creditCost,status,createdAt);

@override
String toString() {
  return 'GeneratedVideo(id: $id, characterId: $characterId, userId: $userId, sourceImageUrl: $sourceImageUrl, prompt: $prompt, duration: $duration, resolution: $resolution, audio: $audio, videoUrl: $videoUrl, creditCost: $creditCost, status: $status, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $GeneratedVideoCopyWith<$Res>  {
  factory $GeneratedVideoCopyWith(GeneratedVideo value, $Res Function(GeneratedVideo) _then) = _$GeneratedVideoCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'character_id') String characterId,@JsonKey(name: 'user_id') String userId,@JsonKey(name: 'source_image_url') String sourceImageUrl, String prompt, int duration, int resolution, bool audio,@JsonKey(name: 'video_url') String? videoUrl,@JsonKey(name: 'credit_cost') int creditCost, String status,@JsonKey(name: 'created_at') DateTime createdAt
});




}
/// @nodoc
class _$GeneratedVideoCopyWithImpl<$Res>
    implements $GeneratedVideoCopyWith<$Res> {
  _$GeneratedVideoCopyWithImpl(this._self, this._then);

  final GeneratedVideo _self;
  final $Res Function(GeneratedVideo) _then;

/// Create a copy of GeneratedVideo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? characterId = null,Object? userId = null,Object? sourceImageUrl = null,Object? prompt = null,Object? duration = null,Object? resolution = null,Object? audio = null,Object? videoUrl = freezed,Object? creditCost = null,Object? status = null,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,characterId: null == characterId ? _self.characterId : characterId // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,sourceImageUrl: null == sourceImageUrl ? _self.sourceImageUrl : sourceImageUrl // ignore: cast_nullable_to_non_nullable
as String,prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as int,resolution: null == resolution ? _self.resolution : resolution // ignore: cast_nullable_to_non_nullable
as int,audio: null == audio ? _self.audio : audio // ignore: cast_nullable_to_non_nullable
as bool,videoUrl: freezed == videoUrl ? _self.videoUrl : videoUrl // ignore: cast_nullable_to_non_nullable
as String?,creditCost: null == creditCost ? _self.creditCost : creditCost // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [GeneratedVideo].
extension GeneratedVideoPatterns on GeneratedVideo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GeneratedVideo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GeneratedVideo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GeneratedVideo value)  $default,){
final _that = this;
switch (_that) {
case _GeneratedVideo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GeneratedVideo value)?  $default,){
final _that = this;
switch (_that) {
case _GeneratedVideo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'character_id')  String characterId, @JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'source_image_url')  String sourceImageUrl,  String prompt,  int duration,  int resolution,  bool audio, @JsonKey(name: 'video_url')  String? videoUrl, @JsonKey(name: 'credit_cost')  int creditCost,  String status, @JsonKey(name: 'created_at')  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GeneratedVideo() when $default != null:
return $default(_that.id,_that.characterId,_that.userId,_that.sourceImageUrl,_that.prompt,_that.duration,_that.resolution,_that.audio,_that.videoUrl,_that.creditCost,_that.status,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'character_id')  String characterId, @JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'source_image_url')  String sourceImageUrl,  String prompt,  int duration,  int resolution,  bool audio, @JsonKey(name: 'video_url')  String? videoUrl, @JsonKey(name: 'credit_cost')  int creditCost,  String status, @JsonKey(name: 'created_at')  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _GeneratedVideo():
return $default(_that.id,_that.characterId,_that.userId,_that.sourceImageUrl,_that.prompt,_that.duration,_that.resolution,_that.audio,_that.videoUrl,_that.creditCost,_that.status,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'character_id')  String characterId, @JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'source_image_url')  String sourceImageUrl,  String prompt,  int duration,  int resolution,  bool audio, @JsonKey(name: 'video_url')  String? videoUrl, @JsonKey(name: 'credit_cost')  int creditCost,  String status, @JsonKey(name: 'created_at')  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _GeneratedVideo() when $default != null:
return $default(_that.id,_that.characterId,_that.userId,_that.sourceImageUrl,_that.prompt,_that.duration,_that.resolution,_that.audio,_that.videoUrl,_that.creditCost,_that.status,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GeneratedVideo implements GeneratedVideo {
  const _GeneratedVideo({required this.id, @JsonKey(name: 'character_id') required this.characterId, @JsonKey(name: 'user_id') required this.userId, @JsonKey(name: 'source_image_url') required this.sourceImageUrl, required this.prompt, required this.duration, required this.resolution, this.audio = false, @JsonKey(name: 'video_url') this.videoUrl, @JsonKey(name: 'credit_cost') this.creditCost = 50, this.status = 'pending', @JsonKey(name: 'created_at') required this.createdAt});
  factory _GeneratedVideo.fromJson(Map<String, dynamic> json) => _$GeneratedVideoFromJson(json);

@override final  String id;
@override@JsonKey(name: 'character_id') final  String characterId;
@override@JsonKey(name: 'user_id') final  String userId;
@override@JsonKey(name: 'source_image_url') final  String sourceImageUrl;
@override final  String prompt;
/// Süre (saniye): 4–16
@override final  int duration;
/// Çözünürlük: 540, 720, 1080
@override final  int resolution;
/// Ses açık/kapalı
@override@JsonKey() final  bool audio;
/// Oluşturulan video URL'si (Replicate → Supabase Storage veya remote)
@override@JsonKey(name: 'video_url') final  String? videoUrl;
/// Harcanan kredi miktarı
@override@JsonKey(name: 'credit_cost') final  int creditCost;
/// pending, processing, succeeded, failed
@override@JsonKey() final  String status;
@override@JsonKey(name: 'created_at') final  DateTime createdAt;

/// Create a copy of GeneratedVideo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GeneratedVideoCopyWith<_GeneratedVideo> get copyWith => __$GeneratedVideoCopyWithImpl<_GeneratedVideo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GeneratedVideoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _GeneratedVideo&&(identical(other.id, id) || other.id == id)&&(identical(other.characterId, characterId) || other.characterId == characterId)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.sourceImageUrl, sourceImageUrl) || other.sourceImageUrl == sourceImageUrl)&&(identical(other.prompt, prompt) || other.prompt == prompt)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.resolution, resolution) || other.resolution == resolution)&&(identical(other.audio, audio) || other.audio == audio)&&(identical(other.videoUrl, videoUrl) || other.videoUrl == videoUrl)&&(identical(other.creditCost, creditCost) || other.creditCost == creditCost)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,characterId,userId,sourceImageUrl,prompt,duration,resolution,audio,videoUrl,creditCost,status,createdAt);

@override
String toString() {
  return 'GeneratedVideo(id: $id, characterId: $characterId, userId: $userId, sourceImageUrl: $sourceImageUrl, prompt: $prompt, duration: $duration, resolution: $resolution, audio: $audio, videoUrl: $videoUrl, creditCost: $creditCost, status: $status, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$GeneratedVideoCopyWith<$Res> implements $GeneratedVideoCopyWith<$Res> {
  factory _$GeneratedVideoCopyWith(_GeneratedVideo value, $Res Function(_GeneratedVideo) _then) = __$GeneratedVideoCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'character_id') String characterId,@JsonKey(name: 'user_id') String userId,@JsonKey(name: 'source_image_url') String sourceImageUrl, String prompt, int duration, int resolution, bool audio,@JsonKey(name: 'video_url') String? videoUrl,@JsonKey(name: 'credit_cost') int creditCost, String status,@JsonKey(name: 'created_at') DateTime createdAt
});




}
/// @nodoc
class __$GeneratedVideoCopyWithImpl<$Res>
    implements _$GeneratedVideoCopyWith<$Res> {
  __$GeneratedVideoCopyWithImpl(this._self, this._then);

  final _GeneratedVideo _self;
  final $Res Function(_GeneratedVideo) _then;

/// Create a copy of GeneratedVideo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? characterId = null,Object? userId = null,Object? sourceImageUrl = null,Object? prompt = null,Object? duration = null,Object? resolution = null,Object? audio = null,Object? videoUrl = freezed,Object? creditCost = null,Object? status = null,Object? createdAt = null,}) {
  return _then(_GeneratedVideo(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,characterId: null == characterId ? _self.characterId : characterId // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,sourceImageUrl: null == sourceImageUrl ? _self.sourceImageUrl : sourceImageUrl // ignore: cast_nullable_to_non_nullable
as String,prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as int,resolution: null == resolution ? _self.resolution : resolution // ignore: cast_nullable_to_non_nullable
as int,audio: null == audio ? _self.audio : audio // ignore: cast_nullable_to_non_nullable
as bool,videoUrl: freezed == videoUrl ? _self.videoUrl : videoUrl // ignore: cast_nullable_to_non_nullable
as String?,creditCost: null == creditCost ? _self.creditCost : creditCost // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
