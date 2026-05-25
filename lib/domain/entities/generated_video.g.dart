// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'generated_video.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GeneratedVideo _$GeneratedVideoFromJson(Map<String, dynamic> json) =>
    _GeneratedVideo(
      id: json['id'] as String,
      characterId: json['character_id'] as String,
      userId: json['user_id'] as String,
      sourceImageUrl: json['source_image_url'] as String,
      prompt: json['prompt'] as String,
      duration: (json['duration'] as num).toInt(),
      resolution: (json['resolution'] as num).toInt(),
      audio: json['audio'] as bool? ?? false,
      videoUrl: json['video_url'] as String?,
      creditCost: (json['credit_cost'] as num?)?.toInt() ?? 50,
      status: json['status'] as String? ?? 'pending',
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$GeneratedVideoToJson(_GeneratedVideo instance) =>
    <String, dynamic>{
      'id': instance.id,
      'character_id': instance.characterId,
      'user_id': instance.userId,
      'source_image_url': instance.sourceImageUrl,
      'prompt': instance.prompt,
      'duration': instance.duration,
      'resolution': instance.resolution,
      'audio': instance.audio,
      'video_url': instance.videoUrl,
      'credit_cost': instance.creditCost,
      'status': instance.status,
      'created_at': instance.createdAt.toIso8601String(),
    };
