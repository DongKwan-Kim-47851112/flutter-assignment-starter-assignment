import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../watchlist/data/providers/watchlist_repository_provider.dart';
import '../../../watchlist/domain/models/watchlist_models.dart';
import '../../../watchlist/domain/repositories/watchlist_repository.dart';
import '../../../watchlist/presentation/providers/favorite_ids_controller.dart';

final searchControllerProvider =
    NotifierProvider<SearchController, SearchUiState>(SearchController.new);

class SearchController extends Notifier<SearchUiState> {
  WatchlistRepository get _repository => ref.read(watchlistRepositoryProvider);

  Timer? _toastTimer;
  int _requestSequence = 0;

  @override
  SearchUiState build() {
    ref.onDispose(() => _toastTimer?.cancel());
    // TODO(assignment): favoriteIdsControllerProvider를 listen해서
    // 즐겨찾기 상태가 바뀔 때마다 현재 검색 결과의 isFavorite를 다시 매핑하세요.
    // 관련 테스트:
    // - test/features/search/presentation/providers/search_controller_test.dart
    ref.listen<AsyncValue<Set<String>>>(
      favoriteIdsControllerProvider,
      (previous, next) => _applyFavoriteIds(next.valueOrNull),
    );
    return const SearchUiState();
  }

  Future<void> setQuery(String query) async {
    _requestSequence += 1;
    final currentRequestId = _requestSequence;
    final trimmedQuery = query.trim();

    if (trimmedQuery.isEmpty) {
      _toastTimer?.cancel();
      state = state.copyWith(
        query: query,
        results: const AsyncData(<StockSearchItem>[]),
        selectedItemId: null,
        toast: null,
      );
      return;
    }

    final existingResults = state.results;
    final loadingResults = existingResults.hasValue
        ? const AsyncLoading<List<StockSearchItem>>().copyWithPrevious(
            existingResults,
          )
        : const AsyncLoading<List<StockSearchItem>>();

    state = state.copyWith(
      query: query,
      results: loadingResults,
      selectedItemId: null,
      toast: null,
    );

    final result = await AsyncValue.guard(
      () => _repository.searchStocks(query: trimmedQuery),
    );
    if (currentRequestId != _requestSequence) {
      return;
    }

    final favoriteIds = await ref.read(favoriteIdsControllerProvider.future);

    state = state.copyWith(
      // TODO(assignment): favoriteIdsControllerProvider의 현재 값을 읽어서
      // 첫 검색 결과에도 isFavorite가 반영되도록 연결하세요.
      // 관련 테스트:
      // - test/features/search/presentation/providers/search_controller_test.dart
      results: result.when(
        data: (items) =>
            AsyncData(_mapResultsWithFavorites(items, favoriteIds)),
        error: (error, stackTrace) => AsyncError<List<StockSearchItem>>(
          error,
          stackTrace,
        ),
        loading: () => loadingResults,
      ),
      selectedItemId: null,
    );
  }

  void clearQuery() {
    _requestSequence += 1;
    _toastTimer?.cancel();
    state = state.copyWith(
      query: '',
      results: const AsyncData(<StockSearchItem>[]),
      selectedItemId: null,
      toast: null,
    );
  }

  void setFocused(bool isFocused) {
    if (state.isFocused == isFocused) {
      return;
    }
    state = state.copyWith(isFocused: isFocused);
  }

  void toggleSelection(StockSearchItem item) {
    state = state.copyWith(
      selectedItemId: state.selectedItemId == item.id ? null : item.id,
    );
  }

  void clearSelection() {
    if (state.selectedItemId == null) {
      return;
    }
    state = state.copyWith(selectedItemId: null);
  }

  Future<bool> toggleFavorite(StockSearchItem item) async {
    final isAdded = await ref
        .read(favoriteIdsControllerProvider.notifier)
        .toggle(item.id);

    // TODO(assignment): toggle 이후 최신 favorite 상태를 현재 검색 결과에 다시
    // 반영하고, 추가 시 토스트를 보여주고 제거 시 토스트를 닫으세요.
    // 관련 테스트:
    // - test/features/search/presentation/providers/search_controller_test.dart
    final favoriteIds = await ref.read(favoriteIdsControllerProvider.future);
    _applyFavoriteIds(favoriteIds);

    if (isAdded) {
      _showToast(const SearchToastData(message: '관심그룹에 추가되었습니다.'));
    } else {
      dismissToast();
    }

    return isAdded;
  }

  void dismissToast() {
    _toastTimer?.cancel();
    if (state.toast == null) {
      return;
    }
    state = state.copyWith(toast: null);
  }

  void _showToast(SearchToastData toast) {
    _toastTimer?.cancel();
    state = state.copyWith(toast: toast);
    _toastTimer = Timer(const Duration(seconds: 2), dismissToast);
  }

  void _applyFavoriteIds(Set<String>? favoriteIds) {
    // TODO(assignment): favoriteIds에 맞게 현재 results의 isFavorite를 다시 매핑하세요.
    // selected item이 사라진 경우 selectedItemId도 정리해 주세요.
    // 관련 테스트:
    // - test/features/search/presentation/providers/search_controller_test.dart
    if (favoriteIds == null) {
      return;
    }

    final currentResults = state.results;
    if (!currentResults.hasValue) {
      return;
    }

    final updatedResults = _mapResultsWithFavorites(
      currentResults.requireValue,
      favoriteIds,
    );
    final selectedItemId = state.selectedItemId;
    final selectedStillExists =
        selectedItemId == null ||
        updatedResults.any((item) => item.id == selectedItemId);

    state = state.copyWith(
      results: AsyncData(updatedResults),
      selectedItemId: selectedStillExists ? selectedItemId : null,
    );
  }

  List<StockSearchItem> _mapResultsWithFavorites(
    List<StockSearchItem> items,
    Set<String> favoriteIds,
  ) {
    return items
        .map(
          (item) => item.copyWith(isFavorite: favoriteIds.contains(item.id)),
        )
        .toList(growable: false);
  }
}

@immutable
class SearchUiState {
  const SearchUiState({
    this.query = '',
    this.results = const AsyncData(<StockSearchItem>[]),
    this.selectedItemId,
    this.isFocused = false,
    this.toast,
  });

  final String query;
  final AsyncValue<List<StockSearchItem>> results;
  final String? selectedItemId;
  final bool isFocused;
  final SearchToastData? toast;

  SearchUiState copyWith({
    String? query,
    AsyncValue<List<StockSearchItem>>? results,
    Object? selectedItemId = _sentinel,
    bool? isFocused,
    Object? toast = _sentinel,
  }) {
    return SearchUiState(
      query: query ?? this.query,
      results: results ?? this.results,
      selectedItemId: selectedItemId == _sentinel
          ? this.selectedItemId
          : selectedItemId as String?,
      isFocused: isFocused ?? this.isFocused,
      toast: toast == _sentinel ? this.toast : toast as SearchToastData?,
    );
  }
}

@immutable
class SearchToastData {
  const SearchToastData({required this.message});

  final String message;
}

const _sentinel = Object();
