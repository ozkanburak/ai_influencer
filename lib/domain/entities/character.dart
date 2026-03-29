import 'package:freezed_annotation/freezed_annotation.dart';

part 'character.freezed.dart';
part 'character.g.dart';

@freezed
abstract class Character with _$Character {
  const factory Character({
    required String id,
    required String userId,
    required String name,
    required Map<String, dynamic> dnaJson,
    String? referenceImageUrl,
    @Default([]) List<String> styleTags,
    @Default(false) bool isMainCharacter,
    required DateTime createdAt,
  }) = _Character;

  factory Character.fromJson(Map<String, dynamic> json) =>
      _$CharacterFromJson(json);
}
