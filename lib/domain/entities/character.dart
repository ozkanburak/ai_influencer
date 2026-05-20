import 'package:freezed_annotation/freezed_annotation.dart';

part 'character.freezed.dart';
part 'character.g.dart';

@freezed
abstract class Character with _$Character {
  const factory Character({
    required String id,
    @JsonKey(name: 'user_id')
    required String userId,
    required String name,
    @JsonKey(name: 'dna_json')
    required Map<String, dynamic> dnaJson,
    @JsonKey(name: 'reference_image_url')
    String? referenceImageUrl,
    @JsonKey(name: 'style_tags')
    @Default([]) List<String> styleTags,
    @JsonKey(name: 'is_main_character')
    @Default(false) bool isMainCharacter,
    @JsonKey(name: 'created_at')
    required DateTime createdAt,
  }) = _Character;

  factory Character.fromJson(Map<String, dynamic> json) =>
      _$CharacterFromJson(json);
}
