import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/admin_sports.dart';
import '../../../core/lists/admin_paged_list_body.dart';
import '../../../core/shell/admin_page_visits.dart';
import '../../../core/shell/admin_shell.dart';
import '../../../core/widgets/admin_details.dart';
import '../../../core/widgets/admin_feedback.dart';
import '../../../core/widgets/admin_filters.dart';
import '../../../core/widgets/admin_status_pill.dart';
import '../data/admin_places_repository.dart';
import 'admin_places_controller.dart';
import 'admin_places_map.dart';

class AdminPlacesPage extends StatefulWidget {
  const AdminPlacesPage({
    this.repository,
    this.requestedStatus,
    this.mapTileLayer,
    super.key,
  });

  final AdminPlacesRepository? repository;

  /// Status pedido pelo endereço (`/places?status=inactive`). Sem pedido, vale
  /// o que a pessoa escolheu.
  final AdminPlaceStatusFilter? requestedStatus;
  final Widget? mapTileLayer;

  @override
  State<AdminPlacesPage> createState() => _AdminPlacesPageState();
}

enum _PlacesView { list, map }

class _AdminPlacesPageState extends State<AdminPlacesPage>
    with AdminPageVisits {
  late final AdminPlacesRepository _repository =
      widget.repository ?? FirebaseAdminPlacesRepository();
  late final AdminPlacesController _controller = AdminPlacesController(
    _repository,
    initialStatus: widget.requestedStatus ?? AdminPlaceStatusFilter.all,
  )..addListener(_onChanged);
  // Só passa a ler todos os locais quando o mapa é aberto pela primeira vez.
  AdminPlacesMapController? _mapController;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  _PlacesView _view = _PlacesView.list;
  bool _showNamesOnMap = false;

  /// Os locais são acompanhados ao vivo: na volta, só falta o que o endereço
  /// pede.
  @override
  void onVisit({required bool returning}) =>
      returning ? _applyRequestedStatus() : _controller.start();

  @override
  void didUpdateWidget(AdminPlacesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requestedStatus != oldWidget.requestedStatus) {
      _applyRequestedStatus();
    }
  }

  void _applyRequestedStatus() {
    final status = widget.requestedStatus;
    if (status != null) _replaceFilters(AdminPlacesFilters(status: status));
  }

  /// Troca todos os filtros de uma vez, inclusive o que está digitado.
  void _replaceFilters(AdminPlacesFilters filters) {
    _searchController.clear();
    _cityController.clear();
    _updateFilters(filters);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    _cityController.dispose();
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    _mapController
      ?..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  void _updateFilters(AdminPlacesFilters filters) {
    _controller.updateFilters(filters);
    _mapController?.watch(filters);
  }

  void _selectView(_PlacesView view) {
    setState(() => _view = view);
    if (view == _PlacesView.map) {
      (_mapController ??= AdminPlacesMapController(
        _repository,
      )..addListener(_onChanged)).watch(_controller.filters);
    }
  }

  void _openPlace(String id) =>
      context.go('/places/${Uri.encodeComponent(id)}');

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: adminPagePadding(context),
      children: <Widget>[
        Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              'Locais Esportivos',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                SegmentedButton<_PlacesView>(
                  segments: const <ButtonSegment<_PlacesView>>[
                    ButtonSegment<_PlacesView>(
                      value: _PlacesView.list,
                      icon: Icon(Icons.view_list_outlined),
                      label: Text('Lista'),
                    ),
                    ButtonSegment<_PlacesView>(
                      value: _PlacesView.map,
                      icon: Icon(Icons.map_outlined),
                      label: Text('Mapa'),
                    ),
                  ],
                  selected: <_PlacesView>{_view},
                  onSelectionChanged: (selection) =>
                      _selectView(selection.single),
                ),
                FilledButton.icon(
                  onPressed: () => context.go('/places/new'),
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: const Text('Cadastrar local'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        _buildFilters(_controller.filters),
        if (_view == _PlacesView.map)
          ..._buildMap(_mapController!)
        else
          _buildList(),
      ],
    );
  }

  Widget _buildList() {
    final unfiltered = _controller.filters == const AdminPlacesFilters();
    return AdminPagedListBody<AdminPlaceSummary>(
      state: _controller.state,
      singular: 'local',
      plural: 'locais',
      loadingLabel: 'Carregando Locais Esportivos',
      onRetry: _controller.retry,
      onLoadMore: _controller.loadNextPage,
      itemBuilder: (place) =>
          _PlaceTile(place: place, onTap: () => _openPlace(place.id)),
      empty: AdminMessageCard(
        icon: Icons.search_off,
        message: unfiltered
            ? 'Nenhum Local Esportivo cadastrado.'
            : 'Nenhum local corresponde aos filtros.',
        action: unfiltered
            ? FilledButton.icon(
                onPressed: () => context.go('/places/new'),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Cadastrar primeiro local'),
              )
            : null,
      ),
    );
  }

  List<Widget> _buildMap(AdminPlacesMapController mapController) {
    final state = mapController.state;
    final offlineWithoutCache =
        state.isFromCache && state.places.isEmpty && !state.isLoading;
    return <Widget>[
      if (state.isFromCache && !offlineWithoutCache) ...<Widget>[
        const SizedBox(height: 12),
        const AdminOfflineBanner(),
      ],
      const SizedBox(height: 16),
      if (state.isLoading && state.places.isEmpty)
        const _MapSkeleton()
      else if (state.error != null && state.places.isEmpty)
        AdminLoadError(
          onRetry: mapController.retry,
          message: 'Não foi possível carregar o mapa dos locais.',
        )
      else if (offlineWithoutCache)
        AdminLoadError(
          onRetry: mapController.retry,
          message: 'Sem conexão e nenhum local salvo neste navegador.',
        )
      else ...<Widget>[
        if (state.error != null) AdminInlineError(onRetry: mapController.retry),
        AdminPlacesMap(
          places: state.places,
          showNames: _showNamesOnMap,
          onShowNamesChanged: (value) =>
              setState(() => _showNamesOnMap = value),
          onOpenPlace: _openPlace,
          tileLayer: widget.mapTileLayer,
        ),
      ],
    ];
  }

  Widget _buildFilters(AdminPlacesFilters filters) => AdminFilterBar(
    onClear: () => _replaceFilters(const AdminPlacesFilters()),
    children: <Widget>[
      AdminSearchField(
        controller: _searchController,
        label: 'Buscar por nome',
        onSearch: (value) => _updateFilters(
          _controller.filters.copyWith(namePrefix: normalizeAdminSearch(value)),
        ),
      ),
      AdminFilterField(
        label: 'Filtro: Status',
        width: 190,
        child: DropdownButtonFormField<AdminPlaceStatusFilter>(
          key: ValueKey<AdminPlaceStatusFilter>(filters.status),
          initialValue: filters.status,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Status'),
          items: const <DropdownMenuItem<AdminPlaceStatusFilter>>[
            DropdownMenuItem(
              value: AdminPlaceStatusFilter.all,
              child: Text('Todos'),
            ),
            DropdownMenuItem(
              value: AdminPlaceStatusFilter.active,
              child: Text('Ativos'),
            ),
            DropdownMenuItem(
              value: AdminPlaceStatusFilter.inactive,
              child: Text('Inativos'),
            ),
          ],
          onChanged: (value) {
            if (value != null) _updateFilters(filters.copyWith(status: value));
          },
        ),
      ),
      AdminSportFilter(
        sport: filters.sport,
        onChanged: (sport) => _updateFilters(
          filters.copyWith(sport: sport, clearSport: sport == null),
        ),
      ),
      AdminFilterField(
        label: 'Filtro: Cidade exata',
        isTextField: true,
        width: 210,
        child: TextField(
          controller: _cityController,
          decoration: const InputDecoration(
            labelText: 'Cidade exata',
            prefixIcon: Icon(Icons.location_city_outlined),
          ),
          onSubmitted: (value) => _updateFilters(
            filters.copyWith(cityLower: normalizeAdminSearch(value)),
          ),
        ),
      ),
    ],
  );
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({required this.place, required this.onTap});

  final AdminPlaceSummary place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = place.status == 'active';
    final pill = AdminStatusPill(
      label: active ? 'Ativo' : 'Inativo',
      tone: active ? AdminStatusTone.positive : AdminStatusTone.neutral,
    );
    // Em telas estreitas o estado vai junto das modalidades, sob o nome.
    final compact = AdminListTile.isCompact(context);
    return AdminListTile(
      onTap: onTap,
      pill: compact ? null : pill,
      children: <Widget>[
        Text(place.name, style: theme.textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(
          '${place.city}, ${place.state}',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        if (place.sports.isNotEmpty || compact) ...<Widget>[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (compact) pill,
              for (final sport in place.sports) AdminTag(adminSportLabel(sport)),
            ],
          ),
        ],
      ],
    );
  }
}

class _MapSkeleton extends StatelessWidget {
  const _MapSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Carregando mapa dos locais',
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: adminPlacesMapHeight(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const LinearProgressIndicator(),
            Expanded(
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
