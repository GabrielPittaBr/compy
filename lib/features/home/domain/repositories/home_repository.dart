import '../../../../shared/models/event.dart';
import '../../../../shared/models/sport.dart';
import '../entities/sport_category.dart';

/// Contrato de dados da Home.
///
/// Os eventos vêm de uma leitura pontual (a Home atualiza ao puxar para
/// baixo); listas de categorias são síncronas.
abstract interface class HomeRepository {
  /// Categorias do carrossel da Home. Com [favoriteSports] preenchido o
  /// carrossel reflete o perfil do usuário; vazio cai no trio padrão.
  List<SportCategory> getCategories({List<Sport> favoriteSports});

  /// Próximos eventos ainda não encerrados, na ordem da data. Não recebe a
  /// posição: a consulta é a mesma para qualquer uma, e o recorte por
  /// distância é do `GetNearbyEvents`.
  Future<List<Event>> fetchOpenEvents();
}
