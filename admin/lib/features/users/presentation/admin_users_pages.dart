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
import '../../events/data/admin_events_repository.dart';
import '../../events/presentation/admin_events_pages.dart';
import '../data/admin_users_repository.dart';
import 'admin_users_controller.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({this.repository, super.key});

  final AdminUsersRepository? repository;

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> with AdminPageVisits {
  late final AdminUsersRepository _repository =
      widget.repository ?? FirebaseAdminUsersRepository();
  late final AdminUsersController _controller = AdminUsersController(
    _repository,
  )..addListener(_onChanged);
  final TextEditingController _queryController = TextEditingController();
  AdminUserSearchType _selectedType = AdminUserSearchType.name;

  @override
  void onVisit({required bool returning}) {
    if (!returning) {
      _controller.reload();
    } else if (_controller.isExact) {
      // A consulta exata já levou ao usuário; a volta é para a lista.
      _clearSearch();
    } else {
      _controller.refresh();
    }
  }

  void _clearSearch() {
    _queryController.clear();
    _selectedType = AdminUserSearchType.name;
    _controller.search(AdminUserSearchType.name, '');
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _queryController.dispose();
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final result = await _controller.search(
      _selectedType,
      _queryController.text,
    );
    if (!mounted || result == null) return;
    context.go('/users/${Uri.encodeComponent(result.uid)}', extra: result);
  }

  @override
  Widget build(BuildContext context) {
    final state = _controller.state;
    final query = _queryController.text;
    return ListView(
      padding: adminPagePadding(context),
      children: <Widget>[
        Text('Usuários', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            AdminFilterField(
              label: 'Tipo de pesquisa',
              width: 190,
                child: DropdownButtonFormField<AdminUserSearchType>(
                  key: ValueKey<AdminUserSearchType>(_selectedType),
                  initialValue: _selectedType,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Pesquisar por'),
                  items: const <DropdownMenuItem<AdminUserSearchType>>[
                    DropdownMenuItem(
                      value: AdminUserSearchType.name,
                      child: Text('Nome'),
                    ),
                    DropdownMenuItem(
                      value: AdminUserSearchType.handle,
                      child: Text('Handle'),
                    ),
                    DropdownMenuItem(
                      value: AdminUserSearchType.uid,
                      child: Text('UID'),
                    ),
                    DropdownMenuItem(
                      value: AdminUserSearchType.email,
                      child: Text('E-mail'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _selectedType = value);
                  },
                ),
            ),
            AdminFilterField(
              label: _selectedType == AdminUserSearchType.email
                  ? 'Consultar e-mail exato'
                  : _selectedType == AdminUserSearchType.uid
                  ? 'Consultar UID exato'
                  : 'Buscar prefixo de ${_selectedType == AdminUserSearchType.name ? 'nome' : 'handle'}',
              isTextField: true,
              width: 320,
                child: TextField(
                  controller: _queryController,
                  decoration: InputDecoration(
                    labelText: switch (_selectedType) {
                      AdminUserSearchType.name => 'Nome (prefixo)',
                      AdminUserSearchType.handle => 'Handle (prefixo)',
                      AdminUserSearchType.uid => 'UID exato',
                      AdminUserSearchType.email => 'E-mail exato',
                    },
                    hintText: _selectedType == AdminUserSearchType.handle
                        ? '@maria'
                        : null,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  keyboardType: _selectedType == AdminUserSearchType.email
                      ? TextInputType.emailAddress
                      : TextInputType.text,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                ),
            ),
            FilledButton.icon(
              onPressed: state.isLoading ? null : _search,
              icon: const Icon(Icons.search),
              label: const Text('Buscar'),
            ),
          ],
        ),
        AdminPagedListBody<AdminUserListItem>(
          state: state,
          singular: 'usuário',
          plural: 'usuários',
          loadingLabel: 'Carregando usuários',
          skeletonLeading: const CircleAvatar(radius: 22),
          offlineBanner: const AdminOfflineBanner(message: _offlineMessage),
          onRetry: _controller.retry,
          onLoadMore: _controller.loadNextPage,
          itemBuilder: (item) => _AdminUserTile(
            item: item,
            onTap: () => context.go(
              '/users/${Uri.encodeComponent(item.profile.uid)}',
            ),
          ),
          empty: AdminMessageCard(
            icon: Icons.person_search_outlined,
            message: _controller.exactNotFound
                ? 'Nenhuma conta encontrada.'
                : query.trim().isEmpty
                ? 'Nenhum perfil encontrado.'
                : 'Nenhum usuário encontrado para esta busca.',
            action: query.isEmpty
                ? null
                : TextButton(
                    onPressed: _clearSearch,
                    child: const Text('Limpar busca'),
                  ),
          ),
        ),
      ],
    );
  }
}

class AdminUserDetailsPage extends StatefulWidget {
  const AdminUserDetailsPage({
    required this.uid,
    this.repository,
    this.eventsRepository,
    this.initialDetails,
    super.key,
  });

  final String uid;
  final AdminUsersRepository? repository;

  /// Fonte da seção "Eventos organizados"; sem ela, a seção não aparece.
  final AdminEventsRepository? eventsRepository;
  final AdminUserDetailsResult? initialDetails;

  @override
  State<AdminUserDetailsPage> createState() => _AdminUserDetailsPageState();
}

class _AdminUserDetailsPageState extends State<AdminUserDetailsPage>
    with AdminPageVisits {
  late final AdminUsersRepository _repository =
      widget.repository ?? FirebaseAdminUsersRepository();
  Future<AdminUserDetailsResult>? _details;

  /// O resultado da consulta exata vale só na chegada; na volta, lê de novo.
  @override
  void onVisit({required bool returning}) {
    final initial = returning ? null : widget.initialDetails;
    _details = initial != null
        ? Future<AdminUserDetailsResult>.value(initial)
        : _repository.loadDetails(widget.uid);
  }

  void _retry() =>
      setState(() => _details = _repository.loadDetails(widget.uid));

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: adminPagePadding(context),
      children: <Widget>[
        const AdminDetailsHeader(
          title: 'Detalhes do Usuário',
          backLabel: 'Voltar para Usuários',
          backRoute: '/users',
        ),
        const SizedBox(height: 24),
        FutureBuilder<AdminUserDetailsResult>(
          future: _details,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return AdminLoadError(
                message: 'Não foi possível carregar os detalhes do usuário.',
                onRetry: _retry,
              );
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const AdminListSkeleton(
                label: 'Carregando usuário',
                leading: CircleAvatar(radius: 22),
              );
            }
            return _AdminUserDetailsContent(
              result: snapshot.data!,
              repository: _repository,
              eventsRepository: widget.eventsRepository,
            );
          },
        ),
      ],
    );
  }
}

class _AdminUserDetailsContent extends StatefulWidget {
  const _AdminUserDetailsContent({
    required this.result,
    required this.repository,
    required this.eventsRepository,
  });

  final AdminUserDetailsResult result;
  final AdminUsersRepository repository;
  final AdminEventsRepository? eventsRepository;

  @override
  State<_AdminUserDetailsContent> createState() =>
      _AdminUserDetailsContentState();
}

class _AdminUserDetailsContentState extends State<_AdminUserDetailsContent> {
  late AdminUserDetailsResult _result = widget.result;
  late final AdminReasonedOperation _operation = AdminReasonedOperation()
    ..addListener(_onOperation);

  /// Preenchido quando a conta deixa de existir: excluída aqui ou antes.
  String? _goneMessage;

  void _onOperation() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _operation
      ..removeListener(_onOperation)
      ..dispose();
    super.dispose();
  }

  void _announce(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _delete() async {
    final reason = _operation.takeReason();
    if (reason == null) return;
    final uid = _result.uid;
    final profile = _result.profile;
    final confirmed = await confirmAdminDeletion(
      context,
      title: 'Excluir conta?',
      details: <String>[
        if (profile != null)
          'Usuário: ${profile.name.isEmpty ? 'Sem nome' : profile.name} '
              '(${profile.handle.isEmpty ? 'sem handle' : profile.handle})',
        'UID: $uid',
        'Motivo: $reason',
      ],
      consequences: _accountDeletionConsequences,
      confirmLabel: 'Excluir conta',
    );
    if (!mounted || !confirmed) return;
    final deleted = await _operation.run(
      _deletion,
      target: uid,
      reason: reason,
      send: (operationId) async {
        final response = await widget.repository.deleteUserAccount(
          uid: uid,
          reason: reason,
          operationId: operationId,
        );
        if (response.id != uid) {
          throw const FormatException(
            'A resposta da exclusão não corresponde à conta.',
          );
        }
        return response;
      },
      describe: (error) => describeAdminFailure(
        error,
        action: 'a exclusão',
        byCode: const <String, String>{
          'not-found': 'A conta e o perfil já não existem.',
          'permission-denied': 'Esta conta não pode ser excluída pelo painel.',
          'failed-precondition':
              'Você não pode excluir a sua própria conta administrativa.',
        },
      ),
      blockedBy: const <String>{'permission-denied', 'failed-precondition'},
      onFailure: (code) async {
        if (code == 'not-found') {
          _goneMessage = 'A conta e o perfil já não existem.';
        }
      },
    );
    if (!mounted || deleted == null) return;
    setState(() => _goneMessage = 'Conta excluída.');
    _announce('Conta excluída.');
  }

  Future<void> _changeSuspension(AdminUserSuspensionAction action) async {
    final reason = _operation.takeReason();
    if (reason == null) return;
    final uid = _result.uid;
    final suspending = action == AdminUserSuspensionAction.suspend;
    final confirmLabel = suspending
        ? 'Confirmar suspensão'
        : 'Confirmar reativação';
    final confirmed = await confirmAdminAction(
      context,
      title: confirmLabel,
      confirmLabel: confirmLabel,
      destructive: suspending,
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SelectableText('UID: $uid'),
            const SizedBox(height: 12),
            Text('Motivo: $reason'),
            const SizedBox(height: 12),
            Text(
              suspending
                  ? 'Novos logins e renovações de sessão serão impedidos após a operação. Um ID token já emitido ainda pode ser aceito até expirar; esta ação não é um bloqueio instantâneo de todas as sessões.'
                  : 'A conta poderá fazer login novamente. Tokens de sessões anteriores não serão restaurados.',
            ),
          ],
        ),
      ),
    );
    if (!mounted || !confirmed) return;
    final changed = await _operation.run(
      action.name,
      target: uid,
      reason: reason,
      send: (operationId) async {
        final response = await widget.repository.setUserSuspension(
          uid: uid,
          action: action,
          reason: reason,
          operationId: operationId,
        );
        if (response.uid != uid ||
            response.action != action ||
            response.disabled != suspending) {
          throw const FormatException(
            'A resposta da operação não corresponde à ação solicitada.',
          );
        }
        return response;
      },
      describe: (error) => describeAdminFailure(
        error,
        action: 'a operação',
        byCode: const <String, String>{
          'not-found': 'A conta Auth não foi encontrada.',
          'permission-denied': 'Esta conta não pode ser alterada pelo painel.',
          'failed-precondition':
              'A ação não pode ser aplicada: a conta já está nesse estado ou é a sua própria conta administrativa.',
        },
      ),
      onFailure: (code) async {
        if (code == 'not-found') _result = _result.withAuth(null);
        if (code == 'failed-precondition') await _reloadAfterConflict();
      },
    );
    if (!mounted || changed == null) return;
    setState(
      () => _result = _result.withAuth(
        _result.auth!.withDisabled(changed.disabled),
      ),
    );
    _announce(suspending ? 'Conta suspensa.' : 'Conta reativada.');
  }

  /// O servidor recusou porque a conta já está nesse estado: mostra o atual
  /// ou, se nada mudou, trava as ações.
  Future<void> _reloadAfterConflict() async {
    try {
      final current = await widget.repository.loadDetails(_result.uid);
      final auth = current.auth;
      if (auth != null && auth.disabled != _result.auth?.disabled) {
        _result = current;
        return;
      }
    } on Object {
      // Sem o estado atual, resta travar.
    }
    _operation.block();
  }

  @override
  Widget build(BuildContext context) {
    final goneMessage = _goneMessage;
    if (goneMessage != null) {
      return AdminGoneCard(
        icon: Icons.person_off_outlined,
        message: goneMessage,
        backLabel: 'Voltar para Usuários',
        backRoute: '/users',
      );
    }

    final result = _result;
    final profile = result.profile;
    final auth = result.auth;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final eventsRepository = widget.eventsRepository;
    // Perfil sem conta no Auth é registro órfão: só a exclusão faz sentido.
    final canDelete = auth != null || (profile != null && result.authNotFound);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (result.profileFromCache)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: AdminOfflineBanner(message: _offlineMessage),
          ),
        if (result.authUnavailable) const _StatusBanner('Estado indisponível'),
        if (result.authNotFound) const _StatusBanner('Conta não encontrada'),
        if (result.profileNotFound)
          const _StatusBanner('Perfil não encontrado'),
        if (result.profileUnavailable)
          const _StatusBanner('Perfil indisponível nesta sessão em cache'),
        if (profile != null) ...<Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: <Widget>[
                  AdminAvatar(
                    name: profile.name,
                    url: profile.avatarUrl,
                    radius: 32,
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          profile.name.isEmpty ? 'Sem nome' : profile.name,
                          style: textTheme.headlineSmall,
                        ),
                        Text(
                          profile.handle.isEmpty
                              ? 'Sem handle'
                              : profile.handle,
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        AdminDetailLine(
                          label: 'Modalidades favoritas',
                          value: _sportsLabel(profile.favoriteSports),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (auth != null) ...<Widget>[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Conta Firebase Auth', style: textTheme.titleLarge),
                  const SizedBox(height: 12),
                  AdminDetailLine(label: 'UID', value: auth.uid),
                  AdminDetailLine(
                    label: 'E-mail principal',
                    value: auth.email ?? 'Não informado',
                  ),
                  AdminDetailLine(
                    label: 'E-mail verificado',
                    value: auth.emailVerified ? 'Sim' : 'Não',
                  ),
                  AdminDetailLine(
                    label: 'Provedores',
                    value: auth.providerIds.isEmpty
                        ? 'Não informado'
                        : auth.providerIds.join(', '),
                  ),
                  AdminDetailLine(
                    label: 'Criação da conta',
                    value: adminDateTimeLabel(auth.createdAt),
                  ),
                  AdminDetailLine(
                    label: 'Último login',
                    value: adminDateTimeLabel(auth.lastSignInAt),
                  ),
                  AdminDetailLine(
                    label: 'Estado',
                    value: auth.disabled ? 'Suspensa' : 'Ativa',
                    valueColor: auth.disabled ? colors.error : colors.secondary,
                  ),
                ],
              ),
            ),
          ),
        ] else if (profile == null &&
            !result.authUnavailable &&
            !result.profileUnavailable) ...<Widget>[
          const _StatusBanner('Usuário não encontrado'),
          AdminDetailLine(label: 'UID', value: result.uid),
        ],
        if (eventsRepository != null &&
            (profile != null || auth != null)) ...<Widget>[
          const SizedBox(height: 16),
          _OrganizedEventsCard(uid: result.uid, repository: eventsRepository),
        ],
        if (canDelete) ...<Widget>[
          const SizedBox(height: 16),
          _buildAccountActions(context, auth),
        ],
      ],
    );
  }

  /// Um motivo para todas as ações: suspender ou reativar (quando há conta
  /// no Auth) e excluir definitivamente.
  Widget _buildAccountActions(
    BuildContext context,
    AdminUserAuthDetails? auth,
  ) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final muted = TextStyle(color: colors.onSurfaceVariant);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Ações administrativas da conta', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Toda ação exige um motivo, registrado junto com a operação.',
              style: muted,
            ),
            const SizedBox(height: 20),
            AdminReasonField(
              operation: _operation,
              hint: 'Descreva o motivo da ação administrativa',
              blockedMessage:
                  'A ação está indisponível para esta conta. Recarregue os detalhes antes de tentar novamente.',
            ),
            if (auth != null) ...<Widget>[
              const SizedBox(height: 16),
              Text('Suspensão', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Text(
                  'Suspender impede novos logins e revoga refresh tokens. Um ID token já emitido pode continuar válido até expirar; isto não é um bloqueio instantâneo.',
                  style: muted,
                ),
              ),
              const SizedBox(height: 12),
              _buildSuspensionButton(auth),
              const SizedBox(height: 24),
              const Divider(),
            ],
            const SizedBox(height: 20),
            Text('Exclusão definitiva', style: textTheme.titleMedium),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Text(_accountDeletionConsequences, style: muted),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.error,
                side: BorderSide(color: colors.error),
              ),
              onPressed: _operation.canStart ? _delete : null,
              icon: AdminBusyIcon(
                Icons.delete_forever_outlined,
                busy: _operation.runs(_deletion),
              ),
              label: const Text('Excluir conta'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuspensionButton(AdminUserAuthDetails auth) {
    final action = auth.disabled
        ? AdminUserSuspensionAction.reactivate
        : AdminUserSuspensionAction.suspend;
    final suspending = action == AdminUserSuspensionAction.suspend;
    return FilledButton.icon(
      style: suspending ? AdminTheme.destructiveButton(context) : null,
      onPressed: _operation.canStart ? () => _changeSuspension(action) : null,
      icon: AdminBusyIcon(
        suspending ? Icons.person_off_outlined : Icons.person_outline,
        busy: _operation.isRunning && !_operation.runs(_deletion),
      ),
      label: Text(suspending ? 'Suspender conta' : 'Reativar conta'),
    );
  }
}

/// Nome da exclusão em [AdminReasonedOperation]; as demais usam o da ação.
const String _deletion = 'delete';

const String _offlineMessage =
    'Exibindo dados em cache. Algumas informações Auth podem estar indisponíveis offline.';

const String _accountDeletionConsequences =
    'Apaga de vez a conta de acesso, o perfil com os dados privados, as '
    'fotos, a reserva do username e as notificações; a pessoa não consegue '
    'mais entrar. Eventos organizados, participações, mensagens e avaliações '
    'continuam, como na exclusão feita pelo próprio app. A exclusão não pode '
    'ser desfeita.';

/// Os eventos mais recentes que a pessoa organizou, com atalho para cada um
/// — útil para revisar ou excluir antes de excluir a conta, que os mantém.
class _OrganizedEventsCard extends StatefulWidget {
  const _OrganizedEventsCard({required this.uid, required this.repository});

  final String uid;
  final AdminEventsRepository repository;

  @override
  State<_OrganizedEventsCard> createState() => _OrganizedEventsCardState();
}

class _OrganizedEventsCardState extends State<_OrganizedEventsCard> {
  late Future<List<AdminEventRecord>> _events = _load();

  Future<List<AdminEventRecord>> _load() =>
      widget.repository.loadOrganizedBy(widget.uid);

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
            child: Text(
              'Eventos organizados',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          FutureBuilder<List<AdminEventRecord>>(
            future: _events,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      const Text(
                        'Não foi possível carregar os eventos organizados.',
                      ),
                      TextButton(
                        onPressed: () => setState(() => _events = _load()),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: LinearProgressIndicator(),
                );
              }
              final events = snapshot.data!;
              if (events.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Text('Nenhum evento organizado.'),
                );
              }
              final now = DateTime.now();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final event in events) ...<Widget>[
                    const Divider(),
                    AdminEventTile(
                      event: event,
                      now: now,
                      showOrganizer: false,
                      onTap: () => context.go(
                        '/events/${Uri.encodeComponent(event.id)}',
                      ),
                    ),
                  ],
                  if (events.length >= AdminEventsQueryPlan.pageSize) ...<Widget>[
                    const Divider(),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(24, 12, 24, 16),
                      child: Text('Mostrando os 20 mais recentes.'),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AdminUserTile extends StatelessWidget {
  const _AdminUserTile({required this.item, required this.onTap});

  final AdminUserListItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final profile = item.profile;
    final (status, tone) = switch (item.authState) {
      AdminUserAuthState.loading => ('Verificando…', AdminStatusTone.neutral),
      AdminUserAuthState.active => ('Ativa', AdminStatusTone.positive),
      AdminUserAuthState.suspended => ('Suspensa', AdminStatusTone.negative),
      AdminUserAuthState.notFound => (
        'Conta não encontrada',
        AdminStatusTone.neutral,
      ),
      AdminUserAuthState.unavailable => (
        'Estado indisponível',
        AdminStatusTone.neutral,
      ),
    };
    return AdminListTile(
      onTap: onTap,
      leading: AdminAvatar(
        name: profile.name,
        url: profile.avatarUrl,
        radius: 22,
      ),
      pill: AdminStatusPill(label: status, tone: tone),
      children: <Widget>[
        Text(
          profile.name.isEmpty ? 'Sem nome' : profile.name,
          style: theme.textTheme.titleMedium,
        ),
        Text(
          profile.handle.isEmpty ? 'Sem handle' : profile.handle,
          style: muted,
        ),
        if (profile.favoriteSports.isNotEmpty)
          Text(
            _sportsLabel(profile.favoriteSports),
            style: muted.copyWith(fontSize: 13),
          ),
      ],
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AdminNotice(
        color: colors.surfaceContainerHighest,
        foreground: colors.onSurface,
        icon: Icons.info_outline,
        child: Semantics(liveRegion: true, child: Text(message)),
      ),
    );
  }
}

String _sportsLabel(List<String> sports) {
  if (sports.isEmpty) return 'Nenhuma selecionada';
  return sports.map(adminSportLabel).join(', ');
}
