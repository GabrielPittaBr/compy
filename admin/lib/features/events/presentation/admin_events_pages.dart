import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/admin_sports.dart';
import '../../../core/lists/admin_paged_list_body.dart';
import '../../../core/operations/admin_operations.dart';
import '../../../core/operations/admin_reasoned_operation.dart';
import '../../../core/shell/admin_page_visits.dart';
import '../../../core/shell/admin_shell.dart';
import '../../../core/text/admin_dates.dart';
import '../../../core/theme/admin_theme.dart';
import '../../../core/widgets/admin_details.dart';
import '../../../core/widgets/admin_dialogs.dart';
import '../../../core/widgets/admin_feedback.dart';
import '../../../core/widgets/admin_filters.dart';
import '../../../core/widgets/admin_status_pill.dart';
import '../data/admin_events_repository.dart';
import 'admin_events_controller.dart';

class AdminEventsPage extends StatefulWidget {
  const AdminEventsPage({
    this.repository,
    this.clock = DateTime.now,
    super.key,
  });

  final AdminEventsRepository? repository;

  /// Relógio da fase de cada evento; os testes fixam o instante.
  final DateTime Function() clock;

  @override
  State<AdminEventsPage> createState() => _AdminEventsPageState();
}

class _AdminEventsPageState extends State<AdminEventsPage>
    with AdminPageVisits {
  late final AdminEventsController _controller = AdminEventsController(
    widget.repository ?? FirebaseAdminEventsRepository(),
  )..addListener(_onChanged);
  final TextEditingController _searchController = TextEditingController();

  @override
  void onVisit({required bool returning}) =>
      returning ? _controller.refresh() : _controller.reload();

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    _controller.updateFilters(const AdminEventsFilters());
  }

  @override
  Widget build(BuildContext context) {
    final filters = _controller.filters;
    final unfiltered = filters == const AdminEventsFilters();
    final now = widget.clock();
    return ListView(
      padding: adminPagePadding(context),
      children: <Widget>[
        Text(
          'Eventos Esportivos',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 24),
        _buildFilters(filters),
        AdminPagedListBody<AdminEventRecord>(
          state: _controller.state,
          singular: 'evento',
          plural: 'eventos',
          loadingLabel: 'Carregando Eventos Esportivos',
          skeletonLeading: const AdminSkeletonBar(60, 60),
          onRetry: _controller.retry,
          onLoadMore: _controller.loadNextPage,
          itemBuilder: (event) => AdminEventTile(
            event: event,
            now: now,
            onTap: () =>
                context.go('/events/${Uri.encodeComponent(event.id)}'),
          ),
          empty: AdminMessageCard(
            icon: Icons.event_busy_outlined,
            message: unfiltered
                ? 'Nenhum Evento Esportivo criado ainda.'
                : 'Nenhum evento corresponde aos filtros.',
            action: unfiltered
                ? null
                : TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Limpar filtros'),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilters(AdminEventsFilters filters) => AdminFilterBar(
    onClear: _clearFilters,
    children: <Widget>[
      AdminSearchField(
        controller: _searchController,
        label: 'Buscar por título',
        onSearch: (value) => _controller.updateFilters(
          _controller.filters.copyWith(titlePrefix: value),
        ),
      ),
      AdminSportFilter(
        sport: filters.sport,
        onChanged: (sport) => _controller.updateFilters(
          filters.copyWith(sport: sport, clearSport: sport == null),
        ),
      ),
    ],
  );
}

/// Linha de um Evento Esportivo em listas: data, título, local, quem
/// organizou e vagas, com a fase em pílula.
class AdminEventTile extends StatelessWidget {
  const AdminEventTile({
    required this.event,
    required this.now,
    required this.onTap,
    this.showOrganizer = true,
    super.key,
  });

  final AdminEventRecord event;
  final DateTime now;
  final VoidCallback onTap;

  /// Desligado onde o organizador já é o assunto da página.
  final bool showOrganizer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final organizer = event.organizer;
    return AdminListTile(
      onTap: onTap,
      leading: _DateBadge(date: event.startsAt),
      pill: adminEventStatusPill(event.statusAt(now)),
      children: <Widget>[
        Text(_titleOf(event), style: theme.textTheme.titleMedium),
        const SizedBox(height: 2),
        Text('${_sportLabel(event.sport)} · ${_placeOf(event)}', style: muted),
        Text(
          <String>[
            if (showOrganizer && organizer != null)
              'Organizado por ${_nameOf(organizer)}',
            _spotsLabel(event),
          ].join(' · '),
          style: muted.copyWith(fontSize: 13),
        ),
      ],
    );
  }
}

AdminStatusPill adminEventStatusPill(AdminEventStatus status) =>
    switch (status) {
      AdminEventStatus.scheduled => const AdminStatusPill(
        label: 'Agendado',
        tone: AdminStatusTone.info,
      ),
      AdminEventStatus.happening => const AdminStatusPill(
        label: 'Acontecendo',
        tone: AdminStatusTone.positive,
      ),
      AdminEventStatus.ended => const AdminStatusPill(
        label: 'Encerrado',
        tone: AdminStatusTone.neutral,
      ),
    };

/// Dia e mês em destaque, como numa folhinha, com o horário embaixo.
class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date});

  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final local = date?.toLocal();
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: adminDateTimeLabel(date),
      child: ExcludeSemantics(
        child: Container(
          width: 60,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: <Widget>[
              Text(
                local == null ? '—' : _months[local.month - 1].toUpperCase(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
              Text(
                local == null ? '' : '${local.day}',
                style: const TextStyle(
                  fontFamily: AdminTheme.displayFamily,
                  fontWeight: FontWeight.w600,
                  fontSize: 26,
                  height: 1.1,
                  fontFeatures: AdminTheme.tabularFigures,
                ),
              ),
              if (local != null)
                Text(
                  adminTimeLabel(local),
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                    fontFeatures: AdminTheme.tabularFigures,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminEventDetailsPage extends StatefulWidget {
  const AdminEventDetailsPage({
    required this.eventId,
    this.repository,
    this.clock = DateTime.now,
    super.key,
  });

  final String eventId;
  final AdminEventsRepository? repository;
  final DateTime Function() clock;

  @override
  State<AdminEventDetailsPage> createState() => _AdminEventDetailsPageState();
}

class _AdminEventDetailsPageState extends State<AdminEventDetailsPage>
    with AdminPageVisits {
  late final AdminEventsRepository _repository =
      widget.repository ?? FirebaseAdminEventsRepository();
  Future<AdminEventRecord?>? _event;

  /// Também na volta: em outra seção, o organizador pode ter sido suspenso ou
  /// excluído.
  @override
  void onVisit({required bool returning}) =>
      _event = _repository.loadEvent(widget.eventId);

  void _retry() =>
      setState(() => _event = _repository.loadEvent(widget.eventId));

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: adminPagePadding(context),
      children: <Widget>[
        const AdminDetailsHeader(
          title: 'Detalhes do Evento',
          backLabel: 'Voltar para Eventos',
          backRoute: '/events',
        ),
        const SizedBox(height: 24),
        FutureBuilder<AdminEventRecord?>(
          future: _event,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return AdminLoadError(
                message: 'Não foi possível carregar o evento.',
                onRetry: _retry,
              );
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const AdminListSkeleton(
                label: 'Carregando Eventos Esportivos',
                leading: AdminSkeletonBar(60, 60),
              );
            }
            final event = snapshot.data;
            if (event == null) {
              return const _EventGone('Evento não encontrado.');
            }
            return _AdminEventDetailsContent(
              event: event,
              now: widget.clock(),
              repository: _repository,
            );
          },
        ),
      ],
    );
  }
}

const String _deletionConsequences =
    'A exclusão é definitiva. O evento some do app para todos, junto com as '
    'notificações de fim de evento dos participantes e as avaliações do '
    'próprio evento. As avaliações do local e dos participantes continuam.';

class _AdminEventDetailsContent extends StatefulWidget {
  const _AdminEventDetailsContent({
    required this.event,
    required this.now,
    required this.repository,
  });

  final AdminEventRecord event;
  final DateTime now;
  final AdminEventsRepository repository;

  @override
  State<_AdminEventDetailsContent> createState() =>
      _AdminEventDetailsContentState();
}

class _AdminEventDetailsContentState extends State<_AdminEventDetailsContent> {
  late final AdminReasonedOperation _deletion = AdminReasonedOperation()
    ..addListener(_onDeletion);
  String? _goneMessage;

  AdminEventRecord get _event => widget.event;

  void _onDeletion() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _deletion
      ..removeListener(_onDeletion)
      ..dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final reason = _deletion.takeReason();
    if (reason == null) return;
    final confirmed = await confirmAdminDeletion(
      context,
      title: 'Excluir evento?',
      details: <String>[
        'Evento: ${_titleOf(_event)}',
        'ID: ${_event.id}',
        'Motivo: $reason',
      ],
      consequences: _deletionConsequences,
      confirmLabel: 'Excluir evento',
    );
    if (!mounted || !confirmed) return;
    final deleted = await _deletion.run(
      'delete',
      target: _event.id,
      reason: reason,
      send: (operationId) async {
        final result = await widget.repository.deleteEvent(
          eventId: _event.id,
          reason: reason,
          operationId: operationId,
        );
        if (result.id != _event.id) {
          throw const FormatException(
            'A resposta da exclusão não corresponde ao evento.',
          );
        }
        return result;
      },
      describe: (error) => describeAdminFailure(
        error,
        action: 'a exclusão',
        byCode: const <String, String>{
          'not-found': 'Este evento já não existe.',
          'permission-denied': 'Esta sessão não pode excluir eventos.',
        },
      ),
      onFailure: (code) async {
        if (code == 'not-found') _goneMessage = 'Este evento já não existe.';
      },
    );
    if (!mounted || deleted == null) return;
    setState(() => _goneMessage = 'Evento excluído.');
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Evento excluído.')));
  }

  @override
  Widget build(BuildContext context) {
    final goneMessage = _goneMessage;
    if (goneMessage != null) return _EventGone(goneMessage);

    final event = _event;
    final textTheme = Theme.of(context).textTheme;
    final organizer = event.organizer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(_titleOf(event), style: textTheme.headlineSmall),
                    adminEventStatusPill(event.statusAt(widget.now)),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    AdminTag(_sportLabel(event.sport)),
                    AdminTag(_skillLabel(event.skillLevel)),
                  ],
                ),
                const SizedBox(height: 16),
                AdminDetailLine(
                  label: 'Início',
                  value: adminDateTimeLabel(event.startsAt),
                ),
                AdminDetailLine(
                  label: 'Fim previsto',
                  value: adminDateTimeLabel(event.endsAt),
                ),
                if (event.endedAt != null)
                  AdminDetailLine(
                    label: 'Encerramento',
                    value:
                        '${adminDateTimeLabel(event.endedAt)}, '
                        '${event.endedAutomatically ? 'automático' : 'pelo organizador'}',
                  ),
                AdminDetailLine(label: 'Local', value: _placeOf(event)),
                if (event.placeAddress != null)
                  AdminDetailLine(label: 'Endereço', value: event.placeAddress!),
                AdminDetailLine(label: 'Vagas', value: _spotsLabel(event)),
                AdminDetailLine(
                  label: 'Avaliações enviadas',
                  value: '${event.ratedByCount}',
                ),
                AdminDetailLine(label: 'ID', value: event.id),
                if (event.description.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Text('Descrição', style: textTheme.titleSmall),
                  const SizedBox(height: 4),
                  SelectableText(event.description.trim()),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: Text('Organizador', style: textTheme.titleLarge),
              ),
              if (organizer == null)
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text('Não informado'),
                )
              else
                _PersonTile(person: organizer),
              const Divider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                child: Text(
                  'Participantes (${event.participants.length})',
                  style: textTheme.titleLarge,
                ),
              ),
              if (event.participants.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Text('Nenhum participante.'),
                )
              else ...<Widget>[
                for (final person in event.participants)
                  _PersonTile(
                    person: person,
                    organizer: person.uid == organizer?.uid,
                  ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildDeletionCard(context),
      ],
    );
  }

  Widget _buildDeletionCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Excluir evento',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Text(
                _deletionConsequences,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 20),
            AdminReasonField(
              operation: _deletion,
              hint: 'Descreva o motivo da exclusão',
              blockedMessage:
                  'A exclusão está indisponível nesta sessão. Recarregue a página antes de tentar novamente.',
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: AdminTheme.destructiveButton(context),
              onPressed: _deletion.canStart ? _delete : null,
              icon: AdminBusyIcon(
                Icons.delete_outline,
                busy: _deletion.isRunning,
              ),
              label: const Text('Excluir evento'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventGone extends StatelessWidget {
  const _EventGone(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => AdminGoneCard(
    icon: Icons.event_busy_outlined,
    message: message,
    backLabel: 'Voltar para Eventos',
    backRoute: '/events',
  );
}

/// Organizador ou Participante, com atalho para os detalhes do Usuário.
class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person, this.organizer = false});

  final AdminEventPerson person;
  final bool organizer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => context.go('/users/${Uri.encodeComponent(person.uid)}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 16, 10),
        child: Row(
          children: <Widget>[
            AdminAvatar(name: person.name, url: person.avatarUrl),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(_nameOf(person), style: theme.textTheme.titleSmall),
                  Text(
                    person.handle.isEmpty ? 'Sem handle' : person.handle,
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (organizer) ...<Widget>[
              const AdminTag('Organizador'),
              const SizedBox(width: 8),
            ],
            Icon(
              Icons.chevron_right,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

String _sportLabel(String sport) =>
    sport.isEmpty ? 'Modalidade não informada' : adminSportLabel(sport);

String _skillLabel(String level) => switch (level) {
  'iniciante' => 'Iniciante',
  'intermediario' => 'Intermediário',
  'avancado' => 'Avançado',
  _ => 'Todos os níveis',
};

String _titleOf(AdminEventRecord event) =>
    event.title.trim().isEmpty ? 'Sem título' : event.title.trim();

String _nameOf(AdminEventPerson person) =>
    person.name.trim().isEmpty ? 'Sem nome' : person.name.trim();

String _placeOf(AdminEventRecord event) {
  final place = event.placeName ?? event.location;
  return place.trim().isEmpty ? 'Local não informado' : place.trim();
}

String _spotsLabel(AdminEventRecord event) {
  // Documento malformado não pode virar vaga negativa nem estourar o clamp.
  final total = event.totalSpots < 0 ? 0 : event.totalSpots;
  final filled = (total - event.remainingSpots).clamp(0, total);
  return '$filled de $total vagas preenchidas';
}

const List<String> _months = <String>[
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];
