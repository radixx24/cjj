import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../case_files/models/case_file_role.dart';
import '../controllers/members_controllers.dart';

/// Pantalla para agregar (compartir) un expediente con otro usuario.
///
/// Endpoint: POST /api/case-files/{id}/members/
/// Solo accesible si el usuario actual tiene rol owner o admin sobre el
/// expediente (validación tanto en UI como en backend).
class AddMemberScreen extends ConsumerStatefulWidget {
  const AddMemberScreen({super.key, required this.caseFileId});

  final int caseFileId;

  @override
  ConsumerState<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends ConsumerState<AddMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  String _role = 'viewer';
  bool _submitting = false;
  String? _serverError;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _serverError = null;
    });
    try {
      await ref.read(membersMutatorProvider).add(
            caseFileId: widget.caseFileId,
            username: _usernameCtrl.text.trim(),
            role: _role,
          );
      if (mounted) context.pop();
    } on ApiException catch (e) {
      setState(() => _serverError = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compartir expediente')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _usernameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Usuario *',
                    helperText: 'Nombre de usuario registrado en el sistema',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Ingrese un usuario';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _role,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: const [
                    DropdownMenuItem(value: 'admin', child: Text('Administrador')),
                    DropdownMenuItem(value: 'viewer', child: Text('Lector')),
                  ],
                  onChanged: (v) => setState(() => _role = v ?? 'viewer'),
                ),
                const SizedBox(height: 8),
                Text(
                  _roleDescription(_role),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_serverError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _serverError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Agregar miembro'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _roleDescription(String role) {
    switch (CaseFileRole.fromString(role)) {
      case CaseFileRole.admin:
        return 'Administrador: puede editar el expediente, agregar miembros y consultar notificaciones.';
      case CaseFileRole.viewer:
        return 'Lector: solo puede consultar el expediente y sus notificaciones.';
      case CaseFileRole.owner:
      case CaseFileRole.unknown:
        return '';
    }
  }
}
