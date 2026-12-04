import 'package:flutter/material.dart';

/// Shared feedback and actions for task and goal editors.
class SheetActions extends StatelessWidget {
  const SheetActions({
    required this.entity,
    required this.saving,
    required this.onSave,
    this.onDelete,
    this.error,
    super.key,
  });

  final String entity;
  final bool saving;
  final VoidCallback onSave;
  final VoidCallback? onDelete;
  final String? error;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 24),
      FilledButton(
        key: Key('save-$entity'),
        onPressed: saving ? null : onSave,
        child: Text(
          saving
              ? 'Saving…'
              : onDelete == null
              ? 'Add $entity'
              : 'Save changes',
        ),
      ),
      if (onDelete != null)
        TextButton(
          onPressed: saving ? null : onDelete,
          child: Text(
            'Delete $entity',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
    ],
  );
}
