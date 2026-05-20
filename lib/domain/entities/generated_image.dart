import 'package:freezed_annotation/freezed_annotation.dart';

part 'generated_image.freezed.dart';
part 'generated_image.g.dart';

@freezed
abstract class GeneratedImage with _$GeneratedImage {
  const factory GeneratedImage({
    required String id,
    @JsonKey(name: 'character_id')
    required String characterId,
    @JsonKey(name: 'user_id')
    required String userId,
    @JsonKey(name: 'scene_json')
    required Map<String, dynamic> sceneJson,
    @JsonKey(name: 'full_prompt_payload')
    required Map<String, dynamic> fullPromptPayload,
    @JsonKey(name: 'image_url')
    required String imageUrl,
    required String style,
    @JsonKey(name: 'created_at')
    required DateTime createdAt,
  }) = _GeneratedImage;

  factory GeneratedImage.fromJson(Map<String, dynamic> json) =>
      _$GeneratedImageFromJson(json);
}
