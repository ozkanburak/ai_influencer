import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';

abstract class AIAnalysisRepository {
  /// Analyzes an image and returns a structured JSON DNA.
  /// This follows the "Vision2JSON" strategy.
  Future<Either<Failure, Map<String, dynamic>>> analyzeReferenceImage(
    String imagePathOrUrl,
  );

  /// Validates if a pasted JSON string follows the required DNA structure.
  Either<Failure, Map<String, dynamic>> validateDnaJson(String jsonString);
}
