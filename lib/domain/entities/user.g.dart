// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_User _$UserFromJson(Map<String, dynamic> json) => _User(
  id: json['id'] as String,
  email: json['email'] as String,
  subscriptionTier: json['subscription_tier'] as String? ?? 'free',
  generationsToday: (json['generations_today'] as num?)?.toInt() ?? 0,
  lastGenerationDate: json['last_generation_date'] == null
      ? null
      : DateTime.parse(json['last_generation_date'] as String),
  createdAt: DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$UserToJson(_User instance) => <String, dynamic>{
  'id': instance.id,
  'email': instance.email,
  'subscription_tier': instance.subscriptionTier,
  'generations_today': instance.generationsToday,
  'last_generation_date': instance.lastGenerationDate?.toIso8601String(),
  'created_at': instance.createdAt.toIso8601String(),
};
