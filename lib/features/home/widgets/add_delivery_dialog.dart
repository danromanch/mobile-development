import 'package:flutter/material.dart';

import '../../../core/models/delivery_model.dart';

class AddDeliveryDialog extends StatefulWidget {
  const AddDeliveryDialog({super.key, required this.emptyCells});

  final List<int> emptyCells;

  @override
  State<AddDeliveryDialog> createState() => _AddDeliveryDialogState();
}

class _AddDeliveryDialogState extends State<AddDeliveryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _senderController = TextEditingController();
  final _itemController = TextEditingController();
  late int _selectedCell;

  @override
  void initState() {
    super.initState();
    _selectedCell = widget.emptyCells.first;
  }

  @override
  void dispose() {
    _senderController.dispose();
    _itemController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      DeliveryModel(
        cell: _selectedCell,
        senderName: _senderController.text.trim(),
        itemDescription: _itemController.text.trim(),
        addedAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add delivery'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _selectedCell,
              decoration: const InputDecoration(labelText: 'Cell'),
              items: widget.emptyCells
                  .map((c) => DropdownMenuItem(value: c, child: Text('Cell $c')))
                  .toList(),
              onChanged: (v) => setState(() => _selectedCell = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _senderController,
              decoration: const InputDecoration(labelText: 'Sender name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _itemController,
              decoration: const InputDecoration(labelText: 'Item description'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}
