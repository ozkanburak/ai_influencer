// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'character.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Character _$CharacterFromJson(Map<String, dynamic> json) => _Character(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  name: json['name'] as String,
  dnaJson: json['dna_json'] as Map<String, dynamic>,
  referenceImageUrl: json['reference_image_url'] as String?,
  styleTags:
      (json['style_tags'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  isMainCharacter: json['is_main_character'] as bool? ?? false,
  createdAt: DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$CharacterToJson(_Character instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'name': instance.name,
      'dna_json': instance.dnaJson,
      'reference_image_url': instance.referenceImageUrl,
      'style_tags': instance.styleTags,
      'is_main_character': instance.isMainCharacter,
      'created_at': instance.createdAt.toIso8601String(),
    };
