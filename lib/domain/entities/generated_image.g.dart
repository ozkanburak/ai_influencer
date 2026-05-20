// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'generated_image.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GeneratedImage _$GeneratedImageFromJson(Map<String, dynamic> json) =>
    _GeneratedImage(
      id: json['id'] as String,
      characterId: json['character_id'] as String,
      userId: json['user_id'] as String,
      sceneJson: json['scene_json'] as Map<String, dynamic>,
      fullPromptPayload: json['full_prompt_payload'] as Map<String, dynamic>,
      imageUrl: json['image_url'] as String,
      style: json['style'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$GeneratedImageToJson(_GeneratedImage instance) =>
    <String, dynamic>{
      'id': instance.id,
      'character_id': instance.characterId,
      'user_id': instance.userId,
      'scene_json': instance.sceneJson,
      'full_prompt_payload': instance.fullPromptPayload,
      'image_url': instance.imageUrl,
      'style': instance.style,
      'created_at': instance.createdAt.toIso8601String(),
    };
