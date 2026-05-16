import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../controllers/case_files_controllers.dart';
import '../models/case_file.dart';

/// Formulario de creación o edición de expediente.
///
/// Endpoints consumidos:
/// - POST  /api/case-files/        (modo creación)
/// - PATCH /api/case-files/{id}/   (modo edición; requiere rol owner/admin)
///
/// Si `existing` es null, está en modo creación. Si no, edita el expediente
/// recibido. La validación de permisos se realiza también en backend.
class CaseFileFormScreen extends ConsumerStatefulWidget {
  const CaseFileFormScreen({super.key, this.existing});

  final CaseFile? existing;

  @override
  ConsumerState<CaseFileFormScreen> createState() => _CaseFileFormScreenState();
}

class _CaseFileFormScreenState extends ConsumerState<CaseFileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _courtCtrl;
  late final TextEditingController _descriptionCtrl;
  bool _submitting = false;
  String? _serverError;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController(text: widget.existing?.code ?? '');
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _courtCtrl = TextEditingController(text: widget.existing?.court ?? '');
    _descriptionCtrl =
        TextEditingController(text: widget.existing?.description ?? '');
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _titleCtrl.dispose();
    _courtCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _serverError = null;
    });
    final mutator = ref.read(caseFilesMutatorProvider);
    try {
      if (_isEditing) {
        await mutator.update(
          widget.existing!.id,
          code: _codeCtrl.text.trim(),
          title: _titleCtrl.text.trim(),
          court: _courtCtrl.text.trim(),
          description: _descriptionCtrl.text.trim(),
        );
      } else {
        await mutator.create(
          code: _codeCtrl.text.trim(),
          title: _titleCtrl.text.trim(),
          court: _courtCtrl.text.trim(),
          description: _descriptionCtrl.text.trim(),
        );
      }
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
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar expediente' : 'Nuevo expediente'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _codeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Código / número de expediente *',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Ingrese el código del expediente';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(labelText: 'Título'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _courtCtrl,
                  decoration: const InputDecoration(labelText: 'Juzgado'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionCtrl,
                  decoration: const InputDecoration(labelText: 'Descripción'),
                  maxLines: 4,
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
                      : Text(_isEditing ? 'Guardar cambios' : 'Crear'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
