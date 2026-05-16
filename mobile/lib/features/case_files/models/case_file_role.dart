/// Rol del usuario autenticado sobre un expediente.
///
/// El backend lo expone como string en `role` o `current_user_role` dentro de
/// los serializers de CaseFile. La app lo usa para mostrar/ocultar acciones
/// en la UI.
///
/// SEGURIDAD: validar permisos en frontend es una mejora de UX, no una
/// medida de seguridad. El backend siempre re-valida el rol del usuario
/// sobre el expediente antes de ejecutar cualquier mutación.
enum CaseFileRole {
  owner,
  admin,
  viewer,
  unknown;

  static CaseFileRole fromString(String? raw) {
    switch (raw) {
      case 'owner':
        return CaseFileRole.owner;
      case 'admin':
        return CaseFileRole.admin;
      case 'viewer':
        return CaseFileRole.viewer;
      default:
        return CaseFileRole.unknown;
    }
  }

  String get label {
    switch (this) {
      case CaseFileRole.owner:
        return 'Propietario';
      case CaseFileRole.admin:
        return 'Administrador';
      case CaseFileRole.viewer:
        return 'Lector';
      case CaseFileRole.unknown:
        return 'Sin rol';
    }
  }

  /// Capacidades derivadas del rol.
  bool get canEdit => this == owner || this == admin;
  bool get canDelete => this == owner;
  bool get canShare => this == owner || this == admin;
  bool get canChangeRoles => this == owner;
  bool get canViewNotifications =>
      this == owner || this == admin || this == viewer;
}
