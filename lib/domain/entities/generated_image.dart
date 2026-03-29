import 'package:freezed_annotation/freezed_annotation.dart';

part 'generated_image.freezed.dart';
part 'generated_image.g.dart';

@freezed
abstract class GeneratedImage with _$GeneratedImage {
  const factory GeneratedImage({
    required String id,
    required String characterId,
    required String userId,
    required Map<String, dynamic> sceneJson,
    required Map<String, dynamic> fullPromptPayload,
    required String imageUrl,
    required String style,
    required DateTime createdAt,
  }) = _GeneratedImage;

  factory GeneratedImage.fromJson(Map<String, dynamic> json) =>
      _$GeneratedImageFromJson(json);
}
