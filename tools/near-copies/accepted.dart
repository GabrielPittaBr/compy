/// Pares quase iguais que ficam como estão, e por quê.
///
/// Só entra aqui o par em que a semelhança é de forma: juntar os dois criaria
/// uma peça mais difícil de usar do que as duas separadas. A chave é a que o
/// `near_copies.dart` mostra embaixo do par.
const Map<String, String> acceptedNearCopies = <String, String>{
  'admin/lib/features/users/data/admin_users_repository.dart#FirebaseAdminUsersRepository.deleteUserAccount ~ admin/lib/features/users/data/admin_users_repository.dart#FirebaseAdminUsersRepository.setUserSuspension':
      'Repassam ao cliente das Callables os parâmetros de duas operações.',
  'functions/src/avatar_cleanup.ts#onProfileAvatarChanged ~ functions/src/event_notifications.ts#onEventEnded':
      'Registro de dois gatilhos; a regra de cada um está no handler.',
  'gestor/lib/core/layout.dart#openForm ~ gestor/lib/core/layout.dart#replaceForm':
      'Abrir empilha uma tela e trocar não; cada um decide de um jeito se o '
          'formulário vai para o painel lateral.',
  'gestor/lib/features/agenda/presentation/block_form.dart#BlockForm ~ gestor/lib/features/agenda/presentation/booking_form.dart#BookingForm':
      'Dois formulários que abrem a partir do mesmo horário da agenda; o que '
          'têm em comum são os três parâmetros.',
  'lib/features/events/data/datasources/events_remote_datasource.dart#EventsRemoteDataSource.fetchCreatedBy ~ lib/features/events/data/datasources/events_remote_datasource.dart#EventsRemoteDataSource.watchJoinedBy':
      'Um lê uma vez e o outro acompanha; o que é comum já está em `_whole`.',
  'lib/features/events/data/datasources/events_remote_datasource.dart#EventsRemoteDataSource.searchByTitlePrefix ~ lib/features/profile/data/datasources/profile_remote_datasource.dart#ProfileRemoteDataSource.searchByHandlePrefix':
      'Cada um sabe a sua coleção e o seu campo; o que é comum já está em '
          '`startingWith`.',
  'lib/features/notifications/data/datasources/notifications_remote_datasource.dart#NotificationsRemoteDataSource._of ~ lib/features/safety/data/datasources/safety_remote_datasource.dart#SafetyRemoteDataSource._blocks':
      'Caminho de duas subcoleções do usuário, numa linha cada.',
};
