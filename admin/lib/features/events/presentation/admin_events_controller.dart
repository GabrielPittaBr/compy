import '../../../core/lists/admin_paged_list.dart';
import '../data/admin_events_repository.dart';

/// Lista paginada de Eventos Esportivos. Leitura única por página: a lista
/// administrativa não precisa acompanhar cada join em tempo real.
class AdminEventsController extends AdminPagedController<AdminEventRecord> {
  AdminEventsController(this._repository);

  final AdminEventsRepository _repository;
  AdminEventsFilters _filters = const AdminEventsFilters();

  AdminEventsFilters get filters => _filters;

  void updateFilters(AdminEventsFilters filters) {
    if (filters == _filters) return;
    _filters = filters;
    reload();
  }

  @override
  Future<AdminListPage<AdminEventRecord>> readPage(AdminPageCursor? after) =>
      _repository.searchEvents(_filters, after: after);

  @override
  String idOf(AdminEventRecord item) => item.id;
}
