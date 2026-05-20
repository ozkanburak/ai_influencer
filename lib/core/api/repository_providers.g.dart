// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'repository_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(apiClient)
final apiClientProvider = ApiClientProvider._();

final class ApiClientProvider
    extends $FunctionalProvider<ApiClient, ApiClient, ApiClient>
    with $Provider<ApiClient> {
  ApiClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'apiClientProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$apiClientHash();

  @$internal
  @override
  $ProviderElement<ApiClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ApiClient create(Ref ref) {
    return apiClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ApiClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ApiClient>(value),
    );
  }
}

String _$apiClientHash() => r'a0eb8837fc3cfc2ac414f9bdd23761e2186e929e';

@ProviderFor(replicateRepository)
final replicateRepositoryProvider = ReplicateRepositoryProvider._();

final class ReplicateRepositoryProvider
    extends
        $FunctionalProvider<
          ReplicateRepository,
          ReplicateRepository,
          ReplicateRepository
        >
    with $Provider<ReplicateRepository> {
  ReplicateRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'replicateRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$replicateRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReplicateRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReplicateRepository create(Ref ref) {
    return replicateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReplicateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReplicateRepository>(value),
    );
  }
}

String _$replicateRepositoryHash() =>
    r'4126f6a5c11b4bb48f18ec9c16fe215fddf3bb1e';
