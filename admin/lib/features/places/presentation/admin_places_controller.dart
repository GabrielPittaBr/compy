import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/lists/admin_paged_list.dart';
import '../data/admin_place_model.dart';
import '../data/admin_places_repository.dart';

class AdminPlacesController extends ChangeNotifier {
  AdminPlacesController(
    this._repository, {
    AdminPlaceStatusFilter initialStatus = AdminPlaceStatusFilter.all,
  }) : _filters = AdminPlacesFilters(status: initialStatus);

  final AdminPlacesRepository _repository;
  AdminPlacesFilters _filters;
  AdminPagedState<AdminPlaceSummary> _state =
      const AdminPagedState<AdminPlaceSummary>();
  final List<StreamSubscription<AdminListPage<AdminPlaceSummary>>?>
  _subscriptions = <StreamSubscription<AdminListPage<AdminPlaceSummary>>?>[];
  final List<AdminListPage<AdminPlaceSummary>?> _pages =
      <AdminListPage<AdminPlaceSummary>?>[];
  int _generation = 0;
  bool _started = false;

  AdminPlacesFilters get filters => _filters;
  AdminPagedState<AdminPlaceSummary> get state => _state;

  void start() {
    if (_started) return;
    _started = true;
    _watchFirstPage();
  }

  void updateFilters(AdminPlacesFilters filters) {
    if (filters == _filters) return;
    _filters = filters;
    _watchFirstPage();
  }

  void retry() => _watchFirstPage();

  void loadNextPage() {
    final cursor = _state.cursor;
    if (cursor == null || _state.isLoadingMore) return;
    final index = _pages.length;
    _show(_state.loadingMore());
    _watchPage(index, cursor, _generation);
  }

  void _watchFirstPage() {
    _generation += 1;
    final generation = _generation;
    _cancelPages();
    _pages.clear();
    _subscriptions.clear();
    _show(const AdminPagedState<AdminPlaceSummary>());
    _watchPage(0, null, generation);
  }

  void _watchPage(int index, AdminPageCursor? cursor, int generation) {
    while (_subscriptions.length <= index) {
      _subscriptions.add(null);
      _pages.add(null);
    }
    _subscriptions[index] = _repository
        .watchPage(_filters, after: cursor)
        .listen(
          (page) {
            if (generation != _generation) return;
            final previous = _pages[index];
            if (previous != null &&
                !_sameQueryPosition(previous.items, page.items)) {
              // Mudança de ordenação ou membership invalida cursores posteriores.
              // Reinicia a partir da primeira página para não ocultar/duplicar itens.
              _watchFirstPage();
              return;
            }
            _pages[index] = page;
            _publishPages();
          },
          onError: (Object error) {
            if (generation != _generation) return;
            _show(_state.failed(error));
          },
        );
  }

  void _publishPages() {
    final pages = _pages.whereType<AdminListPage<AdminPlaceSummary>>().toList();
    final byId = <String, AdminPlaceSummary>{
      for (final page in pages)
        for (final place in page.items) place.id: place,
    };
    _show(
      AdminPagedState<AdminPlaceSummary>(
        items: List<AdminPlaceSummary>.unmodifiable(byId.values),
        isLoading: false,
        isFromCache: pages.any((page) => page.isFromCache),
        cursor: pages.lastOrNull?.cursor,
      ),
    );
  }

  void _show(AdminPagedState<AdminPlaceSummary> state) {
    _state = state;
    notifyListeners();
  }

  bool _sameQueryPosition(
    List<AdminPlaceSummary> left,
    List<AdminPlaceSummary> right,
  ) {
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      if (left[i].id != right[i].id ||
          left[i].nameLower != right[i].nameLower) {
        return false;
      }
    }
    return true;
  }

  void _cancelPages() {
    for (final subscription in _subscriptions) {
      unawaited(subscription?.cancel());
    }
  }

  @override
  void dispose() {
    _cancelPages();
    super.dispose();
  }
}

class AdminPlacesMapState {
  const AdminPlacesMapState({
    this.places = const <AdminPlaceRecord>[],
    this.isLoading = true,
    this.isFromCache = false,
    this.error,
  });

  final List<AdminPlaceRecord> places;
  final bool isLoading;
  final bool isFromCache;
  final Object? error;
}

/// Acompanha todos os locais dos filtros atuais para o mapa geral, sem a
/// paginação da lista.
class AdminPlacesMapController extends ChangeNotifier {
  AdminPlacesMapController(this._repository);

  final AdminPlacesRepository _repository;
  AdminPlacesMapState _state = const AdminPlacesMapState();
  StreamSubscription<AdminPlacesCollectionSnapshot>? _subscription;
  AdminPlacesFilters? _filters;

  AdminPlacesMapState get state => _state;

  void watch(AdminPlacesFilters filters) {
    if (filters == _filters) return;
    _filters = filters;
    _subscribe();
  }

  void retry() {
    if (_filters != null) _subscribe();
  }

  void _subscribe() {
    unawaited(_subscription?.cancel());
    _state = const AdminPlacesMapState();
    notifyListeners();
    _subscription = _repository
        .watchAll(_filters!)
        .listen(
          (snapshot) {
            _state = AdminPlacesMapState(
              places: List<AdminPlaceRecord>.unmodifiable(snapshot.places),
              isLoading: false,
              isFromCache: snapshot.isFromCache,
            );
            notifyListeners();
          },
          onError: (Object error) {
            _state = AdminPlacesMapState(
              places: _state.places,
              isLoading: false,
              isFromCache: _state.isFromCache,
              error: error,
            );
            notifyListeners();
          },
        );
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
