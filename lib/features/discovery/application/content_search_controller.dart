import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/media_item.dart';
import '../domain/media_provider.dart';
import 'content_providers.dart';

class SearchQuery {
  const SearchQuery({required this.category, this.text = '', this.kind});
  final MediaCategory category;
  final String text;
  final MediaKind? kind;

  @override
  bool operator ==(Object other) =>
      other is SearchQuery &&
      other.category == category &&
      other.text == text &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(category, text, kind);
}

class SearchState {
  const SearchState({
    this.loading = false,
    this.items = const [],
    this.warnings = const [],
    this.notConfigured = const [],
    this.query = '',
    this.error,
  });

  final bool loading;
  final List<MediaItem> items;
  final List<String> warnings;
  final List<String> notConfigured;
  final String query;
  final String? error;

  bool get hasSearched => query.isNotEmpty && !loading;
}

class ContentSearchController
    extends AutoDisposeFamilyAsyncNotifier<SearchState, SearchQuery> {
  @override
  Future<SearchState> build(SearchQuery arg) async {
    if (arg.text.trim().isEmpty) return const SearchState();
    try {
      final outcome = await ref
          .read(contentSearchServiceProvider)
          .search(arg.category, arg.text, kind: arg.kind);
      return SearchState(
        items: outcome.items,
        warnings: outcome.warnings,
        notConfigured: outcome.notConfigured,
        query: arg.text,
      );
    } on MediaProviderException catch (error) {
      return SearchState(query: arg.text, error: error.message);
    } catch (_) {
      return SearchState(
        query: arg.text,
        error: 'Search failed. Check your connection and try again.',
      );
    }
  }

  Future<void> retry() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }
}

final contentSearchProvider =
    AutoDisposeAsyncNotifierProviderFamily<
      ContentSearchController,
      SearchState,
      SearchQuery
    >(ContentSearchController.new);
