// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'generated_image.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GeneratedImage _$GeneratedImageFromJson(Map<String, dynamic> json) =>
    _GeneratedImage(
      id: json['id'] as String,
      characterId: json['characterId'] as String,
      userId: json['userId'] as String,
      sceneJson: json['sceneJson'] as Map<String, dynamic>,
      fullPromptPayload: json['fullPromptPayload'] as Map<String, dynamic>,
      imageUrl: json['imageUrl'] as String,
      style: json['style'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$GeneratedImageToJson(_GeneratedImage instance) =>
    <String, dynamic>{
      'id': instance.id,
      'characterId': instance.characterId,
      'userId': instance.userId,
      'sceneJson': instance.sceneJson,
      'fullPromptPayload': instance.fullPromptPayload,
      'imageUrl': instance.imageUrl,
      'style': instance.style,
      'createdAt': instance.createdAt.toIso8601String(),
    };
