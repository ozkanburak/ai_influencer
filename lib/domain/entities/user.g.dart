// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_User _$UserFromJson(Map<String, dynamic> json) => _User(
  id: json['id'] as String,
  email: json['email'] as String,
  subscriptionTier: json['subscriptionTier'] as String? ?? 'free',
  generationsToday: (json['generationsToday'] as num?)?.toInt() ?? 0,
  lastGenerationDate: json['lastGenerationDate'] == null
      ? null
      : DateTime.parse(json['lastGenerationDate'] as String),
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$UserToJson(_User instance) => <String, dynamic>{
  'id': instance.id,
  'email': instance.email,
  'subscriptionTier': instance.subscriptionTier,
  'generationsToday': instance.generationsToday,
  'lastGenerationDate': instance.lastGenerationDate?.toIso8601String(),
  'createdAt': instance.createdAt.toIso8601String(),
};
