import 'dart:convert';
import 'dart:io';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../domain/entities/character.dart';
import '../../../domain/entities/generated_image.dart';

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
  @override
  CharacterState build() {
    final savedState = ref.watch(appPreferencesProvider).characterStateJson;

    if (savedState == null || savedState.isEmpty) {
      return const CharacterState();
    }

    try {
      final json = jsonDecode(savedState) as Map<String, dynamic>;
      final characters = (json['characters'] as List<dynamic>? ?? [])
          .map((item) => Character.fromJson(item as Map<String, dynamic>))
          .toList();
      final characterImages =
          (json['characterImages'] as Map<String, dynamic>? ?? {}).map(
            (key, value) => MapEntry(
              key,
              (value as List<dynamic>)
                  .map(
                    (item) =>
                        GeneratedImage.fromJson(item as Map<String, dynamic>),
                  )
                  .toList(),
            ),
          );

      final loadedState = CharacterState(
        characters: characters,
        activeCharacterId: json['activeCharacterId'] as String?,
        characterImages: characterImages,
      );
      final sanitizedState = _sanitizeLoadedState(loadedState);

      if (sanitizedState != loadedState) {
        Future.microtask(() {
          state = sanitizedState;
          _persistState();
        });
      }

      return sanitizedState;
    } catch (_) {
      return const CharacterState();
    }
  }

  CharacterState _sanitizeLoadedState(CharacterState loadedState) {
    var changed = false;

    final sanitizedImages = <String, List<GeneratedImage>>{};
    for (final entry in loadedState.characterImages.entries) {
      final validImages = entry.value.where((image) {
        final path = image.imageUrl.trim();
        if (path.isEmpty) {
          changed = true;
          return false;
        }

        final uri = Uri.tryParse(path);
        final isRemote =
            uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
        if (isRemote) {
          return true;
        }

        final exists = File(path).existsSync();
        if (!exists) {
          changed = true;
        }
        return exists;
      }).toList();

      if (validImages.length != entry.value.length) {
        changed = true;
      }
      sanitizedImages[entry.key] = validImages;
    }

    final sanitizedCharacters = loadedState.characters.map((character) {
      final images = sanitizedImages[character.id] ?? const <GeneratedImage>[];
      final reference = character.referenceImageUrl?.trim();
      final hasValidReference =
          reference != null &&
          reference.isNotEmpty &&
          _isUsableImagePath(reference);

      if (hasValidReference) {
        return character;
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
    final uri = Uri.tryParse(path);
    final isRemote =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    if (isRemote) {
      return true;
    }
    return File(path).existsSync();
  }

  void addCharacter(Character character, String initialImageUrl) {
    final images = [
      GeneratedImage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        characterId: character.id,
        userId: character.userId,
        sceneJson: {'subject': 'Initial Avatar'},
        fullPromptPayload: {},
        imageUrl: initialImageUrl,
        style: 'Initial',
        createdAt: DateTime.now(),
      ),
    ];

    state = state.copyWith(
      characters: [...state.characters, character],
      activeCharacterId: character.id,
      characterImages: {...state.characterImages, character.id: images},
    );
    _persistState();
  }

  void deleteCharacter(String characterId) {
    final updatedCharacters =
        state.characters.where((c) => c.id != characterId).toList();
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
  }

  void deleteAllCharacters() {
    state = const CharacterState();
    _persistState();
  }

  void setActiveCharacter(String id) {
    state = state.copyWith(activeCharacterId: id);
    _persistState();
  }

  void addImageToActiveCharacter(GeneratedImage image) {
    if (state.activeCharacterId == null) return;

    final currentImages = state.characterImages[state.activeCharacterId] ?? [];
    state = state.copyWith(
      characterImages: {
        ...state.characterImages,
        state.activeCharacterId!: [...currentImages, image],
      },
    );
    _persistState();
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

  Future<void> _persistState() {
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
