import 'package:ai_influencer/core/api/api_client.dart';
import 'package:ai_influencer/core/prompts/prompt_catalog.dart';
import 'package:ai_influencer/data/repositories/replicate_repository_impl.dart';
import 'package:ai_influencer/domain/repositories/replicate_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'repository_providers.g.dart';

@riverpod
ApiClient apiClient(Ref ref) {
  return ApiClient();
}

@riverpod
ReplicateRepository replicateRepository(Ref ref) {
  final client = ref.watch(apiClientProvider);
  final promptCatalog = ref.watch(promptCatalogProvider);
  return ReplicateRepositoryImpl(client, promptCatalog);
}
