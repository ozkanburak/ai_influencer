import 'package:ai_influencer/domain/entities/character.dart';
import 'package:ai_influencer/domain/entities/generated_image.dart';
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
    int? seed,
  });
}
