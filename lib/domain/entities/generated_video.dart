import 'package:freezed_annotation/freezed_annotation.dart';

part 'generated_video.freezed.dart';
part 'generated_video.g.dart';

@freezed
abstract class GeneratedVideo with _$GeneratedVideo {
  const factory GeneratedVideo({
    required String id,
    @JsonKey(name: 'character_id') required String characterId,
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'source_image_url') required String sourceImageUrl,
    required String prompt,
    /// Süre (saniye): 4–16
    required int duration,
    /// Çözünürlük: 540, 720, 1080
    required int resolution,
    /// Ses açık/kapalı
    @Default(false) bool audio,
    /// Oluşturulan video URL'si (Replicate → Supabase Storage veya remote)
    @JsonKey(name: 'video_url') String? videoUrl,
    /// Harcanan kredi miktarı
    @JsonKey(name: 'credit_cost') @Default(50) int creditCost,
    /// pending, processing, succeeded, failed
    @Default('pending') String status,
    @JsonKey(name: 'created_at') required DateTime createdAt,
  }) = _GeneratedVideo;

  factory GeneratedVideo.fromJson(Map<String, dynamic> json) =>
      _$GeneratedVideoFromJson(json);
}
