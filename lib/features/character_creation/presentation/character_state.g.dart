// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'character_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CharacterController)
final characterControllerProvider = CharacterControllerProvider._();

final class CharacterControllerProvider
    extends $NotifierProvider<CharacterController, CharacterState> {
  CharacterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'characterControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$characterControllerHash();

  @$internal
  @override
  CharacterController create() => CharacterController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CharacterState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CharacterState>(value),
    );
  }
}

String _$characterControllerHash() =>
    r'9223e9cc1761a9e7f7a09bcfda2c8ece7ac4eceb';

abstract class _$CharacterController extends $Notifier<CharacterState> {
  CharacterState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<CharacterState, CharacterState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CharacterState, CharacterState>,
              CharacterState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
