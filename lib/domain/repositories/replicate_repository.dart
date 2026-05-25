import 'package:ai_influencer/domain/entities/character.dart';
import 'package:ai_influencer/domain/entities/generated_image.dart';
import 'package:ai_influencer/domain/entities/generated_video.dart';
import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';

abstract class ReplicateRepository {
  Future<Either<Failure, Character>> createCharacter({
    required String name,
    required Map<String, dynamic> dnaJson,
  });

  Future<Either<Failure, List<GeneratedImage>>> generateScene({
    required String characterId,
    required Map<String, dynamic> sceneJson,
    required Map<String, dynamic> characterLock,
    String quality = 'low',
    int? seed,
  });

  /// Vidu Q3 Turbo ile image-to-video oluştur.
  Future<Either<Failure, GeneratedVideo>> generateVideo({
    required String characterId,
    required String sourceImageUrl,
    required String prompt,
    required int duration,
    required int resolution,
    required bool audio,
  });
}
