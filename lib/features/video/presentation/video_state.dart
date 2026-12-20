import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/billing/credit_service.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../domain/entities/generated_video.dart';

part 'video_state.g.dart';

/// Karakter bazlı video listesi. Map<characterId, List<GeneratedVideo>>
@Riverpod(keepAlive: true)
class VideoController extends _$VideoController {
  static const _storageKey = 'character_videos_v1';

  @override
  Map<String, List<GeneratedVideo>> build() {
    final loaded = _loadFromPrefs();
    return _recoverInterruptedJobs(loaded);
  }

  /// Uygulama kapanırken yarım kalan işler ("processing") devam ettirilemez:
  /// başarısız say ve kredisini iade et.
  Map<String, List<GeneratedVideo>> _recoverInterruptedJobs(
    Map<String, List<GeneratedVideo>> loaded,
  ) {
    var refund = 0;
    final recovered = <String, List<GeneratedVideo>>{};
    for (final entry in loaded.entries) {
      recovered[entry.key] = entry.value.map((v) {
        if (v.status == 'processing' || v.status == 'pending') {
          refund += v.creditCost;
          return v.copyWith(status: 'failed');
        }
        return v;
      }).toList();
    }
    if (refund > 0) {
      Future.microtask(() {
        ref.read(creditServiceProvider.notifier).addCredits(refund);
        _persist();
      });
    }
    return recovered;
  }

  /// Arka plan işinin geçici kaydını gerçek videoyla değiştir.
  void replaceVideo(String oldId, GeneratedVideo video) {
    final updated = <String, List<GeneratedVideo>>{};
    var replaced = false;
    for (final entry in state.entries) {
      updated[entry.key] = entry.value.map((v) {
        if (v.id == oldId) {
          replaced = true;
          return video;
        }
        return v;
      }).toList();
    }
    if (!replaced) {
      final list = updated[video.characterId] ?? [];
      updated[video.characterId] = [...list, video];
    }
    state = updated;
    _persist();
  }

  /// Videoyu listeden kaldır (ör. başarısız kayıtlar).
  void removeVideo(String videoId) {
    state = {
      for (final entry in state.entries)
        entry.key: entry.value.where((v) => v.id != videoId).toList(),
    };
    _persist();
  }

  Map<String, List<GeneratedVideo>> _loadFromPrefs() {
    final prefs = ref.watch(appPreferencesProvider);
    final raw = prefs.prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return {};

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, List<GeneratedVideo>>{};
      for (final entry in json.entries) {
        final videos = <GeneratedVideo>[];
        for (final item in (entry.value as List<dynamic>)) {
          try {
            videos.add(
              GeneratedVideo.fromJson(item as Map<String, dynamic>),
            );
          } catch (e) {
            debugPrint('Video yükleme hatası: $e');
          }
        }
        result[entry.key] = videos;
      }
      return result;
    } catch (e) {
      debugPrint('Video state yükleme hatası: $e');
      return {};
    }
  }

  /// Yeni video ekle
  void addVideo(GeneratedVideo video) {
    final currentList = state[video.characterId] ?? [];
    state = {
      ...state,
      video.characterId: [...currentList, video],
    };
    _persist();
  }

  /// Video durumunu güncelle (örn: processing → succeeded)
  void updateVideoStatus(String videoId, String newStatus, {String? videoUrl}) {
    final updatedState = <String, List<GeneratedVideo>>{};
    for (final entry in state.entries) {
      updatedState[entry.key] = entry.value.map((v) {
        if (v.id == videoId) {
          return v.copyWith(
            status: newStatus,
            videoUrl: videoUrl ?? v.videoUrl,
          );
        }
        return v;
      }).toList();
    }
    state = updatedState;
    _persist();
  }

  /// Karakter bazlı videoları getir
  List<GeneratedVideo> videosForCharacter(String characterId) {
    return state[characterId] ?? [];
  }

  Future<void> _persist() async {
    try {
      final prefs = ref.read(appPreferencesProvider);
      final payload = jsonEncode(
        state.map(
          (key, value) => MapEntry(
            key,
            value.map((v) => v.toJson()).toList(),
          ),
        ),
      );
      await prefs.prefs.setString(_storageKey, payload);
    } catch (e) {
      debugPrint('Video state kaydetme hatası: $e');
    }
  }
}
