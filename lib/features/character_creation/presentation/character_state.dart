import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/utils/app_doc_dir.dart';
import '../../../domain/entities/character.dart';
import '../../../domain/entities/generated_image.dart';
import '../../../domain/entities/generated_video.dart';
import '../../video/presentation/video_state.dart';

part 'character_state.freezed.dart';
part 'character_state.g.dart';

@freezed
abstract class CharacterState with _$CharacterState {
  const factory CharacterState({
    @Default([]) List<Character> characters,
    String? activeCharacterId,
    @Default({}) Map<String, List<GeneratedImage>> characterImages,
  }) = _CharacterState;
}

@Riverpod(keepAlive: true)
class CharacterController extends _$CharacterController {
  final _supabase = SupabaseService.instance;

  /// Supabase sync tamamlandı mı? Splash screen bu flag'i bekler.
  bool _supabaseSyncDone = false;
  bool get isSupabaseSyncDone => _supabaseSyncDone;

  @override
  CharacterState build() {
    final localState = _loadLocalState();
    Future.microtask(_tryLoadFromSupabase);
    return localState;
  }

  CharacterState _loadLocalState() {
    final savedState = ref.watch(appPreferencesProvider).characterStateJson;

    if (savedState == null || savedState.isEmpty) {
      return const CharacterState();
    }

    try {
      final json = jsonDecode(savedState) as Map<String, dynamic>;
      final characters = <Character>[];
      final characterList = json['characters'] as List<dynamic>? ?? [];
      for (final item in characterList) {
        try {
          characters.add(
            Character.fromJson(_migrateKeys(item as Map<String, dynamic>)),
          );
        } catch (e) {
          debugPrint('Tekil karakter yükleme hatası: $e');
        }
      }

      final characterImages = <String, List<GeneratedImage>>{};
      final imagesMap = json['characterImages'] as Map<String, dynamic>? ?? {};
      for (final entry in imagesMap.entries) {
        final imageList = <GeneratedImage>[];
        for (final item in (entry.value as List<dynamic>)) {
          try {
            imageList.add(
              GeneratedImage.fromJson(
                _migrateKeys(item as Map<String, dynamic>),
              ),
            );
          } catch (e) {
            debugPrint('Tekil görsel yükleme hatası: $e');
          }
        }
        characterImages[entry.key] = imageList;
      }

      final loadedState = CharacterState(
        characters: characters,
        activeCharacterId: json['activeCharacterId'] as String?,
        characterImages: characterImages,
      );
      final sanitizedState = _sanitizeLoadedState(loadedState);

      if (sanitizedState != loadedState) {
        // Sanitize sonucu sadece state'i güncelle,
        // SharedPreferences'ı EZME — aksi halde veri kalıcı olarak kaybolur.
        Future.microtask(() {
          state = sanitizedState;
        });
      }

      return sanitizedState;
    } catch (e, stackTrace) {
      debugPrint('🚨 YEREL VERİ OKUMA HATASI (SharedPreferences) 🚨');
      debugPrint('Hata: $e');
      debugPrint('Stacktrace: $stackTrace');
      // Eski veri uyumsuzsa veya bozuksa, boş state dönüyoruz
      // Ancak loglardan neden bozulduğunu artık görebileceğiz.
      return const CharacterState();
    }
  }

  /// Supabase'den veri çekip state'i güncelle (arka planda).
  Future<void> _tryLoadFromSupabase() async {
    try {
      final localState = state;

      if (_supabase.hasSessionMismatch && localState.characters.isNotEmpty) {
        await _pushLocalStateToSupabase(localState);
        return;
      }

      final fullState = await _supabase.fetchFullState();
      if (fullState == null) {
        if (localState.characters.isNotEmpty) {
          await _pushLocalStateToSupabase(localState);
        }
        _supabaseSyncDone = true;
        return;
      }

      final characters = fullState['characters'] as List<Character>;
      final characterImages =
          fullState['characterImages'] as Map<String, List<GeneratedImage>>;
      final characterVideos =
          fullState['characterVideos'] as Map<String, List<GeneratedVideo>>? ?? {};

      if (characters.isEmpty) {
        // Supabase'de veri yok — mevcut lokal veriyi koru, EZME.
        if (localState.characters.isNotEmpty) {
          await _pushLocalStateToSupabase(localState);
        }
        _supabaseSyncDone = true;
        return;
      }

      final remoteState = CharacterState(
        characters: characters,
        activeCharacterId: localState.activeCharacterId,
        characterImages: characterImages,
      );
      final mergedState = _mergeStates(localState, remoteState);
      final sanitizedState = _sanitizeLoadedState(mergedState);

      state = sanitizedState;
      await _persistStateLocal(); // SharedPreferences'a da yaz (offline yedek)

      // Videoları da senkronize et
      if (characterVideos.isNotEmpty) {
        _syncVideosFromSupabase(characterVideos);
      }

      if (_hasLocalOnlyData(localState, remoteState)) {
        await _pushLocalStateToSupabase(sanitizedState);
      }
    } catch (e) {
      debugPrint('CharacterController._tryLoadFromSupabase: $e');
    } finally {
      _supabaseSyncDone = true;
    }
  }

  Future<void> _pushLocalStateToSupabase(CharacterState localState) async {
    if (localState.characters.isEmpty) return;

    final sanitizedState = _sanitizeLoadedState(localState);

    // Lokal videoları da Supabase'e gönder
    final localVideos = ref.read(videoControllerProvider);

    final synced = await _supabase.syncFullState(
      characters: sanitizedState.characters,
      characterImages: sanitizedState.characterImages,
      characterVideos: localVideos,
    );

    if (synced) {
      state = sanitizedState;
      await _persistStateLocal();
    }
  }

  /// Supabase'den gelen videoları VideoController'a aktar.
  void _syncVideosFromSupabase(Map<String, List<GeneratedVideo>> remoteVideos) {
    try {
      final videoController = ref.read(videoControllerProvider.notifier);
      final localVideos = ref.read(videoControllerProvider);

      for (final entry in remoteVideos.entries) {
        final characterId = entry.key;
        final remoteList = entry.value;
        final localList = localVideos[characterId] ?? [];
        final localIds = localList.map((v) => v.id).toSet();

        for (final video in remoteList) {
          if (!localIds.contains(video.id)) {
            videoController.addVideo(video);
          }
        }
      }
    } catch (e) {
      debugPrint('CharacterController._syncVideosFromSupabase: $e');
    }
  }

  CharacterState _mergeStates(CharacterState local, CharacterState remote) {
    if (local.characters.isEmpty) {
      return _withValidActiveCharacter(remote);
    }
    if (remote.characters.isEmpty) {
      return _withValidActiveCharacter(local);
    }

    final charactersById = <String, Character>{
      for (final character in remote.characters) character.id: character,
    };
    for (final character in local.characters) {
      charactersById.putIfAbsent(character.id, () => character);
    }

    final imagesByCharacter = <String, List<GeneratedImage>>{};
    final characterIds = <String>{
      ...remote.characterImages.keys,
      ...local.characterImages.keys,
      ...charactersById.keys,
    };

    for (final characterId in characterIds) {
      final imagesById = <String, GeneratedImage>{
        for (final image
            in remote.characterImages[characterId] ?? const <GeneratedImage>[])
          image.id: image,
      };
      for (final image
          in local.characterImages[characterId] ?? const <GeneratedImage>[]) {
        imagesById.putIfAbsent(image.id, () => image);
      }

      final images = imagesById.values.toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      imagesByCharacter[characterId] = images;
    }

    return _withValidActiveCharacter(
      CharacterState(
        characters: charactersById.values.toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        activeCharacterId: local.activeCharacterId ?? remote.activeCharacterId,
        characterImages: imagesByCharacter,
      ),
    );
  }

  CharacterState _withValidActiveCharacter(CharacterState value) {
    final activeExists = value.characters.any(
      (character) => character.id == value.activeCharacterId,
    );
    if (activeExists) return value;

    return value.copyWith(activeCharacterId: value.characters.firstOrNull?.id);
  }

  bool _hasLocalOnlyData(CharacterState local, CharacterState remote) {
    final remoteCharacterIds = remote.characters.map((item) => item.id).toSet();
    if (local.characters.any((item) => !remoteCharacterIds.contains(item.id))) {
      return true;
    }

    for (final entry in local.characterImages.entries) {
      final remoteImageIds =
          (remote.characterImages[entry.key] ?? const <GeneratedImage>[])
              .map((item) => item.id)
              .toSet();
      if (entry.value.any((item) => !remoteImageIds.contains(item.id))) {
        return true;
      }
    }

    return false;
  }

  CharacterState _sanitizeLoadedState(CharacterState loadedState) {
    var changed = false;

    final sanitizedImages = <String, List<GeneratedImage>>{};
    for (final entry in loadedState.characterImages.entries) {
      final validImages = entry.value
          .where((image) {
            final path = image.imageUrl.trim();
            if (path.isEmpty) {
              changed = true;
              return false;
            }
            return true;
          })
          .map((image) {
            final resolvedPath = AppDocDir.resolveImagePath(image.imageUrl);
            if (resolvedPath != image.imageUrl) {
              changed = true;
              return image.copyWith(imageUrl: resolvedPath);
            }
            return image;
          })
          .toList();

      if (validImages.length != entry.value.length) {
        changed = true;
      }
      sanitizedImages[entry.key] = validImages;
    }

    final sanitizedCharacters = loadedState.characters.map((character) {
      final images = sanitizedImages[character.id] ?? const <GeneratedImage>[];
      final reference = character.referenceImageUrl?.trim();

      final resolvedReference = reference != null
          ? AppDocDir.resolveImagePath(reference)
          : null;

      if (resolvedReference != reference) {
        changed = true;
      }

      final hasValidReference =
          resolvedReference != null &&
          resolvedReference.isNotEmpty &&
          _isUsableImagePath(resolvedReference);

      if (hasValidReference) {
        return character.copyWith(referenceImageUrl: resolvedReference);
      }

      changed = true;
      return character.copyWith(
        referenceImageUrl: images.isNotEmpty ? images.first.imageUrl : null,
      );
    }).toList();

    final activeCharacterStillExists = sanitizedCharacters.any(
      (character) => character.id == loadedState.activeCharacterId,
    );
    final nextActiveCharacterId = activeCharacterStillExists
        ? loadedState.activeCharacterId
        : sanitizedCharacters.firstOrNull?.id;

    if (nextActiveCharacterId != loadedState.activeCharacterId) {
      changed = true;
    }

    if (!changed) {
      return loadedState;
    }

    return loadedState.copyWith(
      characters: sanitizedCharacters,
      activeCharacterId: nextActiveCharacterId,
      characterImages: sanitizedImages,
    );
  }

  bool _isUsableImagePath(String path) {
    // Hem remote URL hem lokal path'leri kabul et.
    // Lokal dosya silinmiş olsa bile path'i koruyoruz,
    // yoksa veri kalıcı olarak kaybediliyor.
    return path.trim().isNotEmpty;
  }

  void addCharacter(Character character, String initialImageUrl) {
    final ownerId = _supabase.currentUserId ?? character.userId;
    final ownedCharacter = character.copyWith(userId: ownerId);
    final initialImage = GeneratedImage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      characterId: ownedCharacter.id,
      userId: ownerId,
      sceneJson: {'subject': 'Initial Avatar'},
      fullPromptPayload: {},
      imageUrl: initialImageUrl,
      style: 'Initial',
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      characters: [...state.characters, ownedCharacter],
      activeCharacterId: ownedCharacter.id,
      characterImages: {
        ...state.characterImages,
        ownedCharacter.id: [initialImage],
      },
    );
    _persistState();

    // Supabase'e arka planda kaydet
    _persistCharacterWithInitialImage(ownedCharacter, initialImage);
  }

  void deleteCharacter(String characterId) {
    final updatedCharacters = state.characters
        .where((c) => c.id != characterId)
        .toList();
    final updatedImages = Map<String, List<GeneratedImage>>.from(
      state.characterImages,
    )..remove(characterId);

    String? nextActiveId = state.activeCharacterId;
    if (nextActiveId == characterId) {
      nextActiveId = updatedCharacters.firstOrNull?.id;
    }

    state = state.copyWith(
      characters: updatedCharacters,
      activeCharacterId: nextActiveId,
      characterImages: updatedImages,
    );
    _persistState();

    // Supabase'den de sil (cascade ile görseller de silinir)
    _supabase.deleteCharacter(characterId);
  }

  void deleteAllCharacters() {
    state = const CharacterState();
    _persistState();

    // Supabase'den de sil
    _supabase.deleteAllCharacters();
  }

  void setActiveCharacter(String id) {
    state = state.copyWith(activeCharacterId: id);
    _persistState();
  }

  void addImageToActiveCharacter(GeneratedImage image) {
    if (state.activeCharacterId == null) return;

    final character = activeCharacter;
    final ownedImage = image.copyWith(
      userId: _supabase.currentUserId ?? image.userId,
    );
    final currentImages = state.characterImages[state.activeCharacterId] ?? [];
    state = state.copyWith(
      characterImages: {
        ...state.characterImages,
        state.activeCharacterId!: [...currentImages, ownedImage],
      },
    );
    _persistState();

    // Supabase'e arka planda kaydet
    _persistGeneratedImage(character, ownedImage);
  }

  Future<void> _persistCharacterWithInitialImage(
    Character character,
    GeneratedImage initialImage,
  ) async {
    final characterSaved = await _supabase.insertCharacter(character);
    if (characterSaved) {
      await _supabase.insertGeneratedImage(initialImage);
    }
  }

  Future<void> _persistGeneratedImage(
    Character? character,
    GeneratedImage image,
  ) async {
    if (character != null) {
      await _supabase.insertCharacter(character);
    }
    await _supabase.insertGeneratedImage(image);
  }

  Character? get activeCharacter {
    if (state.activeCharacterId == null) return null;
    return state.characters
        .where((item) => item.id == state.activeCharacterId)
        .firstOrNull;
  }

  List<GeneratedImage> get activeCharacterImages {
    if (state.activeCharacterId == null) return [];
    return state.characterImages[state.activeCharacterId] ?? [];
  }

  /// Eski camelCase JSON key'lerini yeni snake_case formatına dönüştür.
  /// Supabase'le uyum için @JsonKey(name: 'snake_case') ekledik,
  /// ama SharedPreferences'ta eski camelCase veriler olabilir.
  static Map<String, dynamic> _migrateKeys(Map<String, dynamic> json) {
    const keyMap = {
      'userId': 'user_id',
      'dnaJson': 'dna_json',
      'referenceImageUrl': 'reference_image_url',
      'styleTags': 'style_tags',
      'isMainCharacter': 'is_main_character',
      'createdAt': 'created_at',
      'characterId': 'character_id',
      'sceneJson': 'scene_json',
      'fullPromptPayload': 'full_prompt_payload',
      'imageUrl': 'image_url',
      'subscriptionTier': 'subscription_tier',
      'generationsToday': 'generations_today',
      'lastGenerationDate': 'last_generation_date',
    };
    final migrated = <String, dynamic>{};
    for (final entry in json.entries) {
      final newKey = keyMap[entry.key] ?? entry.key;
      // Eğer yeni key zaten varsa onu kullan (snake_case öncelikli)
      if (!migrated.containsKey(newKey)) {
        migrated[newKey] = entry.value;
      }
    }
    return migrated;
  }

  /// SharedPreferences'a kaydet (offline yedek + hızlı açılış).
  Future<void> _persistState() => _persistStateLocal();

  Future<void> _persistStateLocal() {
    final payload = jsonEncode({
      'characters': state.characters.map((item) => item.toJson()).toList(),
      'activeCharacterId': state.activeCharacterId,
      'characterImages': state.characterImages.map(
        (key, value) =>
            MapEntry(key, value.map((item) => item.toJson()).toList()),
      ),
    });

    return ref.read(appPreferencesProvider).setCharacterStateJson(payload);
  }
}
