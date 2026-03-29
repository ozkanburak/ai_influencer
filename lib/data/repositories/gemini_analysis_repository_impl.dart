import 'dart:convert';
import 'package:ai_influencer/core/errors/failures.dart';
import 'package:ai_influencer/domain/repositories/ai_analysis_repository.dart';
import 'package:dartz/dartz.dart';

class GeminiAnalysisRepositoryImpl implements AIAnalysisRepository {
  @override
  Future<Either<Failure, Map<String, dynamic>>> analyzeReferenceImage(
    String imagePathOrUrl,
  ) async {
    try {
      // In a real implementation, we would send the image to Gemini Vision API
      // For now, return a mock response based on the Vision2JSON pattern
      await Future.delayed(const Duration(seconds: 2));

      return const Right({
        "character_lock": {
          "age": "mid 20s",
          "ethnicity": "Mediterranean brunette",
          "hair": {"color": "dark brown", "style": "long loose waves"},
          "eyes": "hazel",
          "body": {
            "type": "curvy hourglass",
            "chest": "full natural",
            "waist": "small",
            "hips": "round",
          },
          "vibe": "dominant brat, confident, untouchable",
        },
      });
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Either<Failure, Map<String, dynamic>> validateDnaJson(String jsonString) {
    try {
      final decoded = json.decode(jsonString);
      if (decoded is Map<String, dynamic> &&
          decoded.containsKey('character_lock')) {
        return Right(decoded);
      }
      return const Left(
        ServerFailure('Invalid DNA format. Missing character_lock.'),
      );
    } catch (e) {
      return Left(ServerFailure('Invalid JSON: $e'));
    }
  }
}
