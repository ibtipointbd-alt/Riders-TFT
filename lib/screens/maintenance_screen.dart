import 'package:apex_blade_tft/models/app_settings.dart';
import 'package:apex_blade_tft/models/maintenance_item.dart';
import 'package:material_ui/material_ui.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({
    super.key,
    required this.palette,
    required this.odoKm,
    required this.bikeName,
    required this.items,
    required this.onUpdateOdo,
    required this.onUpdateBikeName,
    required this.onUpdateItems,
    required this.onResetAll,
  });

  final CockpitPalette palette;
  final double odoKm;
  final String bikeName;
  final List<MaintenanceItem> items;
  final ValueChanged<double> onUpdateOdo;
  final ValueChanged<String> onUpdateBikeName;
  final ValueChanged<List<MaintenanceItem>> onUpdateItems;
  final VoidCallback onResetAll;

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  late double _odoKm;
  late String _bikeName;
  late List<MaintenanceItem> _items;

  @override
  void initState() {
    super.initState();
    _odoKm = widget.odoKm;
    _bikeName = widget.bikeName;
    _items = List<MaintenanceItem>.from(widget.items);
  }

  Color _statusColor(MaintenanceStatus status, CockpitPalette p) {
    switch (status) {
      case MaintenanceStatus.ok:
        return p.ok;
      case MaintenanceStatus.dueSoon:
        return p.warn;
      case MaintenanceStatus.overdue:
        return p.danger;
    }
  }

  void _markServiced(MaintenanceItem item) {
    final DateTime now = DateTime.now();
    final String dateIso =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    setState(() {
      final int idx = _items.indexWhere((MaintenanceItem e) => e.id == item.id);
      if (idx != -1) {
        _items[idx] = item.copyWith(
          lastServiceOdoKm: _odoKm,
          lastServiceDateIso: dateIso,
        );
      }
    });
    widget.onUpdateItems(_items);
  }

  void _deleteItem(MaintenanceItem item) {
    setState(() {
      _items.removeWhere((MaintenanceItem e) => e.id == item.id);
    });
    widget.onUpdateItems(_items);
  }

  Future<void> _showEditOdoDialog() async {
    final TextEditingController odoCtrl = TextEditingController(
      text: _odoKm.toStringAsFixed(0),
    );
    final TextEditingController bikeCtrl = TextEditingController(
      text: _bikeName,
    );

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        final CockpitPalette p = widget.palette;
        return AlertDialog(
          backgroundColor: p.panelStrong,
          title: Text(
            'Update Bike & Odometer',
            style: TextStyle(color: p.textPrimary, fontSize: 16.0),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: bikeCtrl,
                style: TextStyle(color: p.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Bike Model (optional)',
                  labelStyle: TextStyle(color: p.textSoft),
                ),
              ),
              const SizedBox(height: 12.0),
              TextField(
                controller: odoCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: p.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Current Odometer (km)',
                  labelStyle: TextStyle(color: p.textSoft),
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Cancel', style: TextStyle(color: p.textSoft)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.accentOnContrast,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (saved == true) {
      final double? parsed = double.tryParse(odoCtrl.text.trim());
      if (parsed != null && parsed >= 0.0) {
        setState(() => _odoKm = parsed);
        widget.onUpdateOdo(parsed);
      }
      final String name = bikeCtrl.text.trim();
      setState(() => _bikeName = name);
      widget.onUpdateBikeName(name);
    }
    odoCtrl.dispose();
    bikeCtrl.dispose();
  }

  Future<void> _showAddOrEditItemDialog({MaintenanceItem? existing}) async {
    final TextEditingController nameCtrl = TextEditingController(
      text: existing?.name ?? '',
    );
    final TextEditingController intervalCtrl = TextEditingController(
      text: existing != null ? existing.intervalKm.toStringAsFixed(0) : '1000',
    );
    final TextEditingController noteCtrl = TextEditingController(
      text: existing?.note ?? '',
    );

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        final CockpitPalette p = widget.palette;
        return AlertDialog(
          backgroundColor: p.panelStrong,
          title: Text(
            existing == null ? 'Add Maintenance Item' : 'Edit Maintenance Item',
            style: TextStyle(color: p.textPrimary, fontSize: 16.0),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: p.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Service Name',
                  labelStyle: TextStyle(color: p.textSoft),
                ),
              ),
              const SizedBox(height: 10.0),
              TextField(
                controller: intervalCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: p.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Service Interval (km)',
                  labelStyle: TextStyle(color: p.textSoft),
                ),
              ),
              const SizedBox(height: 10.0),
              TextField(
                controller: noteCtrl,
                style: TextStyle(color: p.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Note (optional)',
                  labelStyle: TextStyle(color: p.textSoft),
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Cancel', style: TextStyle(color: p.textSoft)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.accentOnContrast,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (saved == true) {
      final String name = nameCtrl.text.trim();
      final double interval = double.tryParse(intervalCtrl.text.trim()) ?? 0.0;
      if (name.isNotEmpty && interval > 0.0) {
        setState(() {
          if (existing == null) {
            _items.add(
              MaintenanceItem(
                id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                name: name,
                intervalKm: interval,
                lastServiceOdoKm: _odoKm,
                note: noteCtrl.text.trim(),
              ),
            );
          } else {
            final int idx = _items.indexWhere(
              (MaintenanceItem e) => e.id == existing.id,
            );
            if (idx != -1) {
              _items[idx] = existing.copyWith(
                name: name,
                intervalKm: interval,
                note: noteCtrl.text.trim(),
              );
            }
          }
        });
        widget.onUpdateItems(_items);
      }
    }

    nameCtrl.dispose();
    intervalCtrl.dispose();
    noteCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CockpitPalette p = widget.palette;
    int overdueCount = 0;
    int dueSoonCount = 0;
    int okCount = 0;

    for (final MaintenanceItem item in _items) {
      switch (item.statusFor(_odoKm)) {
        case MaintenanceStatus.overdue:
          overdueCount += 1;
        case MaintenanceStatus.dueSoon:
          dueSoonCount += 1;
        case MaintenanceStatus.ok:
          okCount += 1;
      }
    }

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.panelStrong,
        foregroundColor: p.textPrimary,
        elevation: 0,
        title: const Text(
          'BIKE MAINTENANCE',
          style: TextStyle(
            fontSize: 14.0,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Edit Bike & Odometer',
            onPressed: _showEditOdoDialog,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Reset Maintenance Data',
            onPressed: () {
              widget.onResetAll();
              Navigator.of(context).pop();
            },
            icon: Icon(Icons.delete_sweep_outlined, color: p.warn),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: p.accent,
        foregroundColor: p.accentOnContrast,
        onPressed: () => _showAddOrEditItemDialog(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'ADD ITEM',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14.0, 14.0, 14.0, 88.0),
        children: <Widget>[
          // Odometer summary header
          Container(
            padding: const EdgeInsets.all(14.0),
            decoration: BoxDecoration(
              color: p.panel,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        _bikeName.isEmpty
                            ? 'CURRENT ODOMETER'
                            : _bikeName.toUpperCase(),
                        style: TextStyle(
                          color: p.textDim,
                          fontSize: 10.0,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        '${_odoKm.toStringAsFixed(0)} km',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 28.0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                _SummaryBadge(p: p, label: 'OK', count: okCount, color: p.ok),
                const SizedBox(width: 8.0),
                _SummaryBadge(
                  p: p,
                  label: 'SOON',
                  count: dueSoonCount,
                  color: p.warn,
                ),
                const SizedBox(width: 8.0),
                _SummaryBadge(
                  p: p,
                  label: 'DUE',
                  count: overdueCount,
                  color: p.danger,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14.0),
          ..._items.map((MaintenanceItem item) {
            final MaintenanceStatus status = item.statusFor(_odoKm);
            final Color statusColor = _statusColor(status, p);
            final double remaining = item.remainingKm(_odoKm);
            final double progress = item.progressFraction(_odoKm);

            return Container(
              margin: const EdgeInsets.only(bottom: 10.0),
              padding: const EdgeInsets.all(14.0),
              decoration: BoxDecoration(
                color: p.panel,
                border: Border.all(
                  color: status == MaintenanceStatus.overdue
                      ? p.danger
                      : p.border,
                ),
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          item.name,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 15.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8.0,
                          vertical: 3.0,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.16),
                          border: Border.all(color: statusColor),
                          borderRadius: BorderRadius.circular(6.0),
                        ),
                        child: Text(
                          status.label,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'Interval: ${item.intervalKm.toStringAsFixed(0)} km',
                        style: TextStyle(color: p.textSoft, fontSize: 11.5),
                      ),
                      Text(
                        remaining >= 0
                            ? '${remaining.toStringAsFixed(0)} km left'
                            : '${remaining.abs().toStringAsFixed(0)} km overdue',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4.0),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6.0,
                      backgroundColor: p.trackBg,
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          item.lastServiceOdoKm == null
                              ? 'Not logged yet'
                              : 'Last: ${item.lastServiceOdoKm!.toStringAsFixed(0)} km'
                                  '${item.lastServiceDateIso != null ? ' · ${item.lastServiceDateIso}' : ''}',
                          style: TextStyle(color: p.textDim, fontSize: 11.0),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Edit item',
                        onPressed: () =>
                            _showAddOrEditItemDialog(existing: item),
                        icon: Icon(Icons.edit_outlined,
                            color: p.textSoft, size: 18.0),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Delete item',
                        onPressed: () => _deleteItem(item),
                        icon: Icon(Icons.delete_outline_rounded,
                            color: p.textSoft, size: 18.0),
                      ),
                      const SizedBox(width: 4.0),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: p.panelStrong,
                          foregroundColor: p.textPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 6.0,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6.0),
                            side: BorderSide(color: p.accent),
                          ),
                        ),
                        onPressed: () => _markServiced(item),
                        child: Text(
                          'LOG DONE',
                          style: TextStyle(
                            color: p.accent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _SummaryBadge extends StatelessWidget {
  const _SummaryBadge({
    required this.p,
    required this.label,
    required this.count,
    required this.color,
  });

  final CockpitPalette p;
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Column(
        children: <Widget>[
          Text(
            count.toString(),
            style: TextStyle(
              color: color,
              fontSize: 15.0,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: p.textSoft,
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
