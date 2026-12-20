import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/repository_providers.dart';
import '../../../core/billing/credit_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../../domain/entities/generated_video.dart';
import '../presentation/video_state.dart';

/// Video üretimini ekrandan bağımsız, arka planda yürütür.
///
/// - Kredi iş başlarken düşülür (aynı krediyle birden fazla video başlatılamaz).
/// - Üretim başarısız olursa kredi iade edilir.
/// - Galeride iş boyunca "processing" durumlu bir kart görünür.
/// - Kullanıcı görsel ekranından çıksa bile iş devam eder ve sonuç kaydedilir.
final videoJobServiceProvider = Provider<VideoJobService>((ref) {
  return VideoJobService(ref);
});

class VideoJobService {
  VideoJobService(this._ref);

  final Ref _ref;
  final Set<String> _activeJobs = <String>{};

  bool get hasActiveJob => _activeJobs.isNotEmpty;

  /// İşi başlatır. Yeterli kredi yoksa `null` döner.
  String? start({
    required String characterId,
    required String sourceImageUrl,
    required String prompt,
    required int duration,
    required int resolution,
    required bool audio,
    required int creditCost,
  }) {
    final credits = _ref.read(creditServiceProvider.notifier);
    if (!credits.consumeCredits(creditCost)) return null;

    final jobId = 'job_${DateTime.now().millisecondsSinceEpoch}';
    _ref
        .read(videoControllerProvider.notifier)
        .addVideo(
          GeneratedVideo(
            id: jobId,
            characterId: characterId,
            userId: '',
            sourceImageUrl: sourceImageUrl,
            prompt: prompt,
            duration: duration,
            resolution: resolution,
            audio: audio,
            creditCost: creditCost,
            status: 'processing',
            createdAt: DateTime.now(),
          ),
        );

    _activeJobs.add(jobId);
    unawaited(
      _run(
        jobId: jobId,
        characterId: characterId,
        sourceImageUrl: sourceImageUrl,
        prompt: prompt,
        duration: duration,
        resolution: resolution,
        audio: audio,
        creditCost: creditCost,
      ),
    );
    return jobId;
  }

  Future<void> _run({
    required String jobId,
    required String characterId,
    required String sourceImageUrl,
    required String prompt,
    required int duration,
    required int resolution,
    required bool audio,
    required int creditCost,
  }) async {
    final videos = _ref.read(videoControllerProvider.notifier);
    try {
      final result = await _ref
          .read(replicateRepositoryProvider)
          .generateVideo(
            characterId: characterId,
            sourceImageUrl: sourceImageUrl,
            prompt: prompt,
            duration: duration,
            resolution: resolution,
            audio: audio,
          );

      result.fold(
        (failure) {
          debugPrint('VideoJob $jobId failed: ${failure.message}');
          _fail(jobId, creditCost);
        },
        (video) {
          final saved = video.copyWith(
            creditCost: creditCost,
            status: 'succeeded',
          );
          videos.replaceVideo(jobId, saved);
          unawaited(SupabaseService.instance.insertGeneratedVideo(saved));
        },
      );
    } catch (e) {
      debugPrint('VideoJob $jobId error: $e');
      _fail(jobId, creditCost);
    } finally {
      _activeJobs.remove(jobId);
    }
  }

  void _fail(String jobId, int creditCost) {
    _ref.read(videoControllerProvider.notifier).updateVideoStatus(jobId, 'failed');
    _ref.read(creditServiceProvider.notifier).addCredits(creditCost);
  }
}
