import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/character.dart';
import '../../domain/entities/generated_image.dart';
import '../../domain/entities/generated_video.dart';
import '../../domain/entities/user.dart' as app;

/// Supabase veritabanı ve auth işlemlerini yöneten merkezi servis.
class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  static const _lastUserIdKey = 'supabase_last_user_id';

  /// Son bilinen user ID ile mevcut user ID eşleşiyor mu kontrol et.
  /// Eşleşmiyorsa oturum kaybı var demektir — veri kaybı riski!
  bool _sessionMismatch = false;
  bool get hasSessionMismatch => _sessionMismatch;

  SupabaseClient get _client => Supabase.instance.client;

  SupabaseClient? get _clientOrNull {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Mevcut auth kullanıcısının UUID'si. Giriş yapılmamışsa null.
  String? get currentUserId => _clientOrNull?.auth.currentUser?.id;

  /// Supabase hazır mı ve oturum var mı?
  bool get isReady {
    return _clientOrNull?.auth.currentUser != null;
  }

  // ─────────────────────────────────────────────
  // AUTH
  // ─────────────────────────────────────────────

  /// Anonim giriş yap ve profil kaydını garantile.
  /// Oturum kaybını tespit edip _sessionMismatch flag'ini set eder.
  Future<String?> ensureAuthenticated({String? appUserId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastUserId = prefs.getString(_lastUserIdKey);

      if (_client.auth.currentUser == null) {
        await _client.auth.signInAnonymously(
          data: {
            if (appUserId != null && appUserId.trim().isNotEmpty)
              'app_user_id': appUserId.trim(),
          },
        );
      }
      final uid = _client.auth.currentUser?.id;

      if (uid != null) {
        // Oturum kaybı kontrolü: eski user ID ile yeni user ID farklıysa
        // bu durumda Supabase'deki veriler başka kullanıcıya ait,
        // lokal SharedPreferences verisini korumamız gerekiyor.
        if (lastUserId != null && lastUserId != uid) {
          _sessionMismatch = true;
          debugPrint(
            'SupabaseService: SESSION MISMATCH! '
            'Eski userId=$lastUserId, yeni userId=$uid. '
            'Lokal veri korunacak, Supabase sync devre dışı.',
          );
        }

        // Her zaman mevcut user ID'yi kaydet
        await prefs.setString(_lastUserIdKey, uid);
        await ensureUserProfile(uid, appUserId: appUserId);
      }
      return uid;
    } catch (e) {
      debugPrint('SupabaseService.ensureAuthenticated: $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────
  // USERS
  // ─────────────────────────────────────────────

  /// Kullanıcı profili yoksa oluştur (trigger da oluşturur ama yedek).
  Future<void> ensureUserProfile(String uid, {String? appUserId}) async {
    try {
      final existing = await _client
          .from('users')
          .select('id')
          .eq('id', uid)
          .maybeSingle();

      if (existing == null) {
        await _client.from('users').insert({
          'id': uid,
          'email': _client.auth.currentUser?.email ?? '',
          'subscription_tier': 'free',
          'generations_today': 0,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      }
      await _tryPersistAppUserId(uid, appUserId);
    } catch (e) {
      debugPrint('SupabaseService.ensureUserProfile: $e');
    }
  }

  Future<void> _tryPersistAppUserId(String uid, String? appUserId) async {
    final trimmed = appUserId?.trim();
    if (trimmed == null || trimmed.isEmpty) return;

    try {
      await _client
          .from('users')
          .update({'app_user_id': trimmed})
          .eq('id', uid);
    } catch (_) {
      // Older Supabase schemas do not have app_user_id yet. The app can still
      // persist data through auth.uid(); the SQL setup file documents the column.
    }
  }

  /// Mevcut kullanıcının profilini getir.
  Future<app.User?> getUserProfile() async {
    if (!isReady) return null;
    try {
      final data = await _client
          .from('users')
          .select()
          .eq('id', currentUserId!)
          .single();
      return app.User.fromJson(data);
    } catch (e) {
      debugPrint('SupabaseService.getUserProfile: $e');
      return null;
    }
  }

  /// Kullanıcı profilini güncelle.
  Future<void> updateUserProfile({
    String? subscriptionTier,
    int? generationsToday,
    DateTime? lastGenerationDate,
  }) async {
    if (!isReady) return;
    try {
      final updates = <String, dynamic>{};
      if (subscriptionTier != null) {
        updates['subscription_tier'] = subscriptionTier;
      }
      if (generationsToday != null) {
        updates['generations_today'] = generationsToday;
      }
      if (lastGenerationDate != null) {
        updates['last_generation_date'] = lastGenerationDate
            .toUtc()
            .toIso8601String();
      }
      if (updates.isNotEmpty) {
        await _client.from('users').update(updates).eq('id', currentUserId!);
      }
    } catch (e) {
      debugPrint('SupabaseService.updateUserProfile: $e');
    }
  }

  // ─────────────────────────────────────────────
  // CHARACTERS
  // ─────────────────────────────────────────────

  /// Yeni karakter kaydet.
  Future<bool> insertCharacter(Character character) async {
    if (!isReady) return false;
    try {
      final json = character.toJson();
      // user_id olarak gerçek auth uid kullan
      json['user_id'] = currentUserId;
      await _client.from('characters').upsert(json, onConflict: 'id');
      return true;
    } catch (e) {
      debugPrint('SupabaseService.insertCharacter: $e');
      return false;
    }
  }

  /// Kullanıcının tüm karakterlerini getir.
  Future<List<Character>> fetchCharacters() async {
    if (!isReady) return [];
    try {
      final data = await _client
          .from('characters')
          .select()
          .eq('user_id', currentUserId!)
          .order('created_at', ascending: false);
      return data.map((json) => Character.fromJson(json)).toList();
    } catch (e) {
      debugPrint('SupabaseService.fetchCharacters: $e');
      return [];
    }
  }

  /// Karakter güncelle.
  Future<bool> updateCharacter(Character character) async {
    if (!isReady) return false;
    try {
      final json = character.toJson();
      json['user_id'] = currentUserId;
      await _client.from('characters').update(json).eq('id', character.id);
      return true;
    } catch (e) {
      debugPrint('SupabaseService.updateCharacter: $e');
      return false;
    }
  }

  /// Karakter sil.
  Future<bool> deleteCharacter(String characterId) async {
    if (!isReady) return false;
    try {
      await _client.from('characters').delete().eq('id', characterId);
      return true;
    } catch (e) {
      debugPrint('SupabaseService.deleteCharacter: $e');
      return false;
    }
  }

  /// Tüm karakterleri sil.
  Future<bool> deleteAllCharacters() async {
    if (!isReady) return false;
    try {
      await _client.from('characters').delete().eq('user_id', currentUserId!);
      return true;
    } catch (e) {
      debugPrint('SupabaseService.deleteAllCharacters: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // GENERATED IMAGES
  // ─────────────────────────────────────────────

  /// Yeni üretilmiş görsel kaydet.
  Future<bool> insertGeneratedImage(GeneratedImage image) async {
    if (!isReady) return false;
    try {
      final json = image.toJson();
      json['user_id'] = currentUserId;
      await _client.from('generated_images').upsert(json, onConflict: 'id');
      return true;
    } catch (e) {
      debugPrint('SupabaseService.insertGeneratedImage: $e');
      return false;
    }
  }

  /// Bir karaktere ait tüm görselleri getir.
  Future<List<GeneratedImage>> fetchImagesForCharacter(
    String characterId,
  ) async {
    if (!isReady) return [];
    try {
      final data = await _client
          .from('generated_images')
          .select()
          .eq('character_id', characterId)
          .eq('user_id', currentUserId!)
          .order('created_at', ascending: true);
      return data.map((json) => GeneratedImage.fromJson(json)).toList();
    } catch (e) {
      debugPrint('SupabaseService.fetchImagesForCharacter: $e');
      return [];
    }
  }

  /// Kullanıcının tüm görsellerini karakter bazlı grupla.
  Future<Map<String, List<GeneratedImage>>> fetchAllImagesByCharacter() async {
    if (!isReady) return {};
    try {
      final data = await _client
          .from('generated_images')
          .select()
          .eq('user_id', currentUserId!)
          .order('created_at', ascending: true);
      final images = data.map((json) => GeneratedImage.fromJson(json)).toList();
      final grouped = <String, List<GeneratedImage>>{};
      for (final img in images) {
        grouped.putIfAbsent(img.characterId, () => []).add(img);
      }
      return grouped;
    } catch (e) {
      debugPrint('SupabaseService.fetchAllImagesByCharacter: $e');
      return {};
    }
  }

  /// Görsel sil.
  Future<bool> deleteGeneratedImage(String imageId) async {
    if (!isReady) return false;
    try {
      await _client.from('generated_images').delete().eq('id', imageId);
      return true;
    } catch (e) {
      debugPrint('SupabaseService.deleteGeneratedImage: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // GENERATED VIDEOS
  // ─────────────────────────────────────────────

  /// Yeni video kaydı oluştur.
  Future<bool> insertGeneratedVideo(GeneratedVideo video) async {
    if (!isReady) return false;
    try {
      final json = video.toJson();
      json['user_id'] = currentUserId;
      // Freezed'in ürettiği JSON'da DateTime ISO string olarak gelir.
      await _client.from('generated_videos').upsert(json, onConflict: 'id');
      return true;
    } catch (e) {
      debugPrint('SupabaseService.insertGeneratedVideo: $e');
      return false;
    }
  }

  /// Bir karaktere ait tüm videoları getir.
  Future<List<GeneratedVideo>> fetchVideosForCharacter(
    String characterId,
  ) async {
    if (!isReady) return [];
    try {
      final data = await _client
          .from('generated_videos')
          .select()
          .eq('character_id', characterId)
          .eq('user_id', currentUserId!)
          .order('created_at', ascending: true);
      return data.map((json) => GeneratedVideo.fromJson(json)).toList();
    } catch (e) {
      debugPrint('SupabaseService.fetchVideosForCharacter: $e');
      return [];
    }
  }

  /// Kullanıcının tüm videolarını karakter bazlı grupla.
  Future<Map<String, List<GeneratedVideo>>> fetchAllVideosByCharacter() async {
    if (!isReady) return {};
    try {
      final data = await _client
          .from('generated_videos')
          .select()
          .eq('user_id', currentUserId!)
          .order('created_at', ascending: true);
      final videos = data.map((json) => GeneratedVideo.fromJson(json)).toList();
      final grouped = <String, List<GeneratedVideo>>{};
      for (final v in videos) {
        grouped.putIfAbsent(v.characterId, () => []).add(v);
      }
      return grouped;
    } catch (e) {
      debugPrint('SupabaseService.fetchAllVideosByCharacter: $e');
      return {};
    }
  }

  /// Video kaydını sil.
  Future<bool> deleteGeneratedVideo(String videoId) async {
    if (!isReady) return false;
    try {
      await _client.from('generated_videos').delete().eq('id', videoId);
      return true;
    } catch (e) {
      debugPrint('SupabaseService.deleteGeneratedVideo: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // PROMPT TEMPLATES
  // ─────────────────────────────────────────────

  /// Supabase'den aktif prompt template'leri çek.
  /// Auth gerekmez — RLS herkese SELECT izni verir.
  Future<List<Map<String, dynamic>>> fetchPromptTemplates() async {
    try {
      final data = await _client
          .from('prompt_templates')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('SupabaseService.fetchPromptTemplates: $e');
      return [];
    }
  }

  // ─────────────────────────────────────────────
  // SYNC: Supabase'den tüm veriyi çek
  // ─────────────────────────────────────────────

  /// Uygulama açılışında Supabase'den tüm veriyi çek.
  /// Dönen map: { 'characters': [...], 'characterImages': {...}, 'characterVideos': {...} }
  /// Session mismatch varsa null döner — lokal veri korunur.
  Future<Map<String, dynamic>?> fetchFullState() async {
    if (!isReady) return null;

    // Oturum kaybı varsa Supabase'den çekme — yeni kullanıcının boş
    // verisi lokal verilerin üzerine yazılmasın.
    if (_sessionMismatch) {
      debugPrint(
        'SupabaseService.fetchFullState: Session mismatch, '
        'Supabase sync atlanıyor. Lokal veri korunacak.',
      );
      return null;
    }

    try {
      final characters = await fetchCharacters();
      final imagesByCharacter = await fetchAllImagesByCharacter();
      final videosByCharacter = await fetchAllVideosByCharacter();
      return {
        'characters': characters,
        'characterImages': imagesByCharacter,
        'characterVideos': videosByCharacter,
      };
    } catch (e) {
      debugPrint('SupabaseService.fetchFullState: $e');
      return null;
    }
  }

  /// Lokal yedekten gelen tüm state'i mevcut Supabase kullanıcısına yazar.
  /// Önce karakterler, sonra görseller, sonra videolar yazılır; böylece FK hatası oluşmaz.
  Future<bool> syncFullState({
    required List<Character> characters,
    required Map<String, List<GeneratedImage>> characterImages,
    Map<String, List<GeneratedVideo>> characterVideos = const {},
  }) async {
    if (!isReady) return false;

    try {
      for (final character in characters) {
        final ok = await insertCharacter(character);
        if (!ok) return false;
      }

      for (final images in characterImages.values) {
        for (final image in images) {
          final ok = await insertGeneratedImage(image);
          if (!ok) return false;
        }
      }

      for (final videos in characterVideos.values) {
        for (final video in videos) {
          final ok = await insertGeneratedVideo(video);
          if (!ok) return false;
        }
      }

      _sessionMismatch = false;
      return true;
    } catch (e) {
      debugPrint('SupabaseService.syncFullState: $e');
      return false;
    }
  }
}
