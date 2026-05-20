import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';
part 'user.g.dart';

@freezed
abstract class User with _$User {
  const factory User({
    required String id,
    required String email,
    @Default('free')
    @JsonKey(name: 'subscription_tier')
    String subscriptionTier,
    @Default(0)
    @JsonKey(name: 'generations_today')
    int generationsToday,
    @JsonKey(name: 'last_generation_date')
    DateTime? lastGenerationDate,
    @JsonKey(name: 'created_at')
    required DateTime createdAt,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
}
