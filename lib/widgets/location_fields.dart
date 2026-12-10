import 'package:flutter/material.dart';

import '../data/ng_locations.dart';

/// State -> LGA -> Ward pickers. The parent owns the selected values.
/// Choosing a new state clears the LGA and ward; choosing a new LGA clears the ward.
class LocationFields extends StatefulWidget {
  final String? state;
  final String? lga;
  final String? ward;
  final bool showWard;
  final bool showErrors;
  final void Function(String? state, String? lga, String? ward) onChanged;

  const LocationFields({
    super.key,
    required this.state,
    required this.lga,
    required this.ward,
    required this.onChanged,
    this.showWard = true,
    this.showErrors = false,
  });

  @override
  State<LocationFields> createState() => _LocationFieldsState();
}

class _LocationFieldsState extends State<LocationFields> {
  NgLocations? _data;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    NgLocations.load().then((d) {
      if (mounted) setState(() => _data = d);
    }).catchError((_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  Widget _tile({
    required String label,
    required String? value,
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
    String? error,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: const Icon(Icons.arrow_drop_down),
          errorText: error,
          enabled: enabled,
        ),
        child: Text(value ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const Text('Could not load the list of states. Restart the app and try again.');
    }
    final data = _data;
    if (data == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: LinearProgressIndicator(),
      );
    }

    final st = widget.state == null ? null : data.stateByName(widget.state!);
    final lgas = st?.lgas ?? const <NgLga>[];
    final lg = widget.lga == null ? null : lgas.where((l) => l.name == widget.lga).firstOrNull;
    final wards = lg?.wards ?? const <String>[];

    return Column(
      children: [
        _tile(
          label: 'State',
          value: widget.state,
          icon: Icons.map_outlined,
          enabled: true,
          error: widget.showErrors && widget.state == null ? 'Select a state' : null,
          onTap: () async {
            final v = await showPickerSheet(
              context,
              title: 'Select state',
              options: data.states.map((s) => s.name).toList(),
              selected: widget.state,
            );
            if (v != null && v != widget.state) widget.onChanged(v, null, null);
          },
        ),
        const SizedBox(height: 12),
        _tile(
          label: 'Local government area (LGA)',
          value: widget.lga,
          icon: Icons.location_city_outlined,
          enabled: st != null,
          error: widget.showErrors && widget.state != null && widget.lga == null ? 'Select an LGA' : null,
          onTap: () async {
            final v = await showPickerSheet(
              context,
              title: 'Select LGA in ${st!.name}',
              options: lgas.map((l) => l.name).toList(),
              selected: widget.lga,
            );
            if (v != null && v != widget.lga) widget.onChanged(widget.state, v, null);
          },
        ),
        if (widget.showWard) ...[
          const SizedBox(height: 12),
          _tile(
            label: 'Ward (optional)',
            value: widget.ward,
            icon: Icons.holiday_village_outlined,
            enabled: lg != null && wards.isNotEmpty,
            onTap: () async {
              final v = await showPickerSheet(
                context,
                title: 'Select ward in ${lg!.name}',
                options: wards,
                selected: widget.ward,
              );
              if (v != null) widget.onChanged(widget.state, widget.lga, v);
            },
          ),
        ],
      ],
    );
  }
}

/// A searchable list in a bottom sheet. Returns the chosen option, or null.
Future<String?> showPickerSheet(
  BuildContext context, {
  required String title,
  required List<String> options,
  String? selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PickerSheet(title: title, options: options, selected: selected),
  );
}

class _PickerSheet extends StatefulWidget {
  final String title;
  final List<String> options;
  final String? selected;
  const _PickerSheet({required this.title, required this.options, required this.selected});

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final list = q.isEmpty
        ? widget.options
        : widget.options.where((o) => o.toLowerCase().contains(q)).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
            ),
            if (widget.options.length > 8)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _search,
                  decoration: const InputDecoration(
                    hintText: 'Search',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
            Expanded(
              child: list.isEmpty
                  ? const Center(child: Text('No match'))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final o = list[i];
                        return ListTile(
                          title: Text(o),
                          trailing: o == widget.selected ? const Icon(Icons.check) : null,
                          onTap: () => Navigator.pop(context, o),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
