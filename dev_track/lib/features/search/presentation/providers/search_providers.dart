import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/search/data/repositories/global_search_repository.dart';
import 'package:dev_track/features/search/domain/entities/search_result_entity.dart';

final globalSearchRepositoryProvider = Provider<GlobalSearchRepository>((ref) {
  return GlobalSearchRepository(ref.watch(appDatabaseProvider));
});

final globalSearchQueryProvider = StateProvider<String>((ref) => '');

final globalSearchCategoryProvider = StateProvider<SearchResultCategory>(
  (ref) => SearchResultCategory.all,
);

final globalSearchResultsProvider =
    FutureProvider<List<GlobalSearchResult>>((ref) async {
  final query = ref.watch(globalSearchQueryProvider);
  final category = ref.watch(globalSearchCategoryProvider);
  final repo = ref.watch(globalSearchRepositoryProvider);
  return repo.search(query, category: category);
});
