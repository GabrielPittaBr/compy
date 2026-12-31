import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/admin_sports.dart';

/// Filtros de uma lista, com o botão que desfaz todos.
class AdminFilterBar extends StatelessWidget {
  const AdminFilterBar({
    required this.onClear,
    required this.children,
    super.key,
  });

  final VoidCallback onClear;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: <Widget>[
      ...children,
      TextButton.icon(
        onPressed: onClear,
        icon: const Icon(Icons.clear),
        label: const Text('Limpar filtros'),
      ),
    ],
  );
}

/// Campo de filtro com largura fixa e nome para o leitor de tela.
class AdminFilterField extends StatelessWidget {
  const AdminFilterField({
    required this.label,
    required this.width,
    required this.child,
    this.isTextField = false,
    super.key,
  });

  final String label;
  final double width;
  final bool isTextField;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: label,
    textField: isTextField ? true : null,
    child: SizedBox(width: width, child: child),
  );
}

/// Busca que só dispara quando a pessoa para de digitar.
class AdminSearchField extends StatefulWidget {
  const AdminSearchField({
    required this.controller,
    required this.label,
    required this.onSearch,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onSearch;

  @override
  State<AdminSearchField> createState() => _AdminSearchFieldState();
}

class _AdminSearchFieldState extends State<AdminSearchField> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AdminFilterField(
    label: widget.label,
    isTextField: true,
    width: 260,
    child: TextField(
      controller: widget.controller,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.search),
      ),
      onChanged: (_) {
        _debounce?.cancel();
        // Lê o campo só na hora: "Limpar filtros" pode ter passado no meio.
        _debounce = Timer(
          const Duration(milliseconds: 300),
          () => widget.onSearch(widget.controller.text),
        );
      },
    ),
  );
}

/// Filtro de modalidade; `null` é "Todas".
class AdminSportFilter extends StatelessWidget {
  const AdminSportFilter({
    required this.sport,
    required this.onChanged,
    super.key,
  });

  final String? sport;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => AdminFilterField(
    label: 'Filtro: Modalidade',
    width: 210,
    child: DropdownButtonFormField<String>(
      key: ValueKey<String>(sport ?? ''),
      initialValue: sport ?? '',
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Modalidade'),
      items: <DropdownMenuItem<String>>[
        const DropdownMenuItem(value: '', child: Text('Todas')),
        for (final MapEntry(key: value, value: label)
            in adminSportLabels.entries)
          DropdownMenuItem(value: value, child: Text(label)),
      ],
      onChanged: (value) =>
          onChanged(value == null || value.isEmpty ? null : value),
    ),
  );
}
