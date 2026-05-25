// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Karakter bazlı video listesi. Map<characterId, List<GeneratedVideo>>

@ProviderFor(VideoController)
final videoControllerProvider = VideoControllerProvider._();

/// Karakter bazlı video listesi. Map<characterId, List<GeneratedVideo>>
final class VideoControllerProvider
    extends
        $NotifierProvider<VideoController, Map<String, List<GeneratedVideo>>> {
  /// Karakter bazlı video listesi. Map<characterId, List<GeneratedVideo>>
  VideoControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoControllerHash();

  @$internal
  @override
  VideoController create() => VideoController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, List<GeneratedVideo>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, List<GeneratedVideo>>>(
        value,
      ),
    );
  }
}

String _$videoControllerHash() => r'e19e1bdb77b81ce2bb1094ae1c072373d45165b3';

/// Karakter bazlı video listesi. Map<characterId, List<GeneratedVideo>>

abstract class _$VideoController
    extends $Notifier<Map<String, List<GeneratedVideo>>> {
  Map<String, List<GeneratedVideo>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<String, List<GeneratedVideo>>,
              Map<String, List<GeneratedVideo>>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<String, List<GeneratedVideo>>,
                Map<String, List<GeneratedVideo>>
              >,
              Map<String, List<GeneratedVideo>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
