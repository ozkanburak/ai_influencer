// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'character.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Character _$CharacterFromJson(Map<String, dynamic> json) => _Character(
  id: json['id'] as String,
  userId: json['userId'] as String,
  name: json['name'] as String,
  dnaJson: json['dnaJson'] as Map<String, dynamic>,
  referenceImageUrl: json['referenceImageUrl'] as String?,
  styleTags:
      (json['styleTags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  isMainCharacter: json['isMainCharacter'] as bool? ?? false,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$CharacterToJson(_Character instance) =>
    <String, dynamic>{
      'id': instance.id,
      'userId': instance.userId,
      'name': instance.name,
      'dnaJson': instance.dnaJson,
      'referenceImageUrl': instance.referenceImageUrl,
      'styleTags': instance.styleTags,
      'isMainCharacter': instance.isMainCharacter,
      'createdAt': instance.createdAt.toIso8601String(),
    };
