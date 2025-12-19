/// ============================================================================
/// EasyStocktake - Modelo de Usuário
/// ============================================================================
/// Este arquivo define a classe User que representa um usuário do sistema.
/// Os usuários podem ter dois perfis:
/// - Operador: realiza contagens (1ª e 2ª)
/// - Supervisor: pode revisar, fazer a 3ª contagem e fechar inventário
/// ============================================================================
library;

/// Enumeração dos perfis de usuário disponíveis no sistema
enum UserRole {
  /// Operador: pode realizar 1ª e 2ª contagens
  operator,

  /// Supervisor: pode realizar 3ª contagem, revisar e fechar inventário
  supervisor,
}

/// Extensão para converter UserRole para/de String
extension UserRoleExtension on UserRole {
  /// Converte o enum para String para armazenamento no banco
  String get value {
    switch (this) {
      case UserRole.operator:
        return 'operator';
      case UserRole.supervisor:
        return 'supervisor';
    }
  }

  /// Retorna o nome de exibição do perfil
  String get displayName {
    switch (this) {
      case UserRole.operator:
        return 'Operador';
      case UserRole.supervisor:
        return 'Supervisor';
    }
  }

  /// Cria um UserRole a partir de uma String
  static UserRole fromString(String value) {
    switch (value.toLowerCase()) {
      case 'supervisor':
        return UserRole.supervisor;
      case 'operator':
      default:
        return UserRole.operator;
    }
  }
}

/// Classe que representa um usuário do sistema
class User {
  /// Identificador único do usuário (UUID)
  final String id;

  /// Nome completo do usuário
  final String name;

  /// Email do usuário (usado para login via Azure AD)
  final String email;

  /// Perfil do usuário (operador ou supervisor)
  final UserRole role;

  /// Token de acesso do Azure AD (opcional, usado para autenticação)
  final String? accessToken;

  /// Data de criação do registro
  final DateTime createdAt;

  /// Indica se o usuário está ativo
  final bool isActive;

  /// Construtor da classe User
  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.accessToken,
    DateTime? createdAt,
    this.isActive = true,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Cria uma instância de User a partir de um Map (usado ao ler do banco)
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as String,
      name: map['name'] as String,
      email: map['email'] as String,
      role: UserRoleExtension.fromString(map['role'] as String),
      accessToken: map['access_token'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      isActive: (map['is_active'] as int) == 1,
    );
  }

  /// Converte a instância para um Map (usado ao salvar no banco)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.value,
      'access_token': accessToken,
      'created_at': createdAt.toIso8601String(),
      'is_active': isActive ? 1 : 0,
    };
  }

  /// Cria uma cópia do usuário com alguns campos alterados
  User copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    String? accessToken,
    DateTime? createdAt,
    bool? isActive,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      accessToken: accessToken ?? this.accessToken,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Verifica se o usuário é um supervisor
  bool get isSupervisor => role == UserRole.supervisor;

  /// Verifica se o usuário é um operador
  bool get isOperator => role == UserRole.operator;

  @override
  String toString() {
    return 'User(id: $id, name: $name, email: $email, role: ${role.displayName})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is User && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
