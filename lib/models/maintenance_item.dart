enum MaintenanceStatus {
  ok('OK'),
  dueSoon('DUE SOON'),
  overdue('OVERDUE');

  const MaintenanceStatus(this.label);
  final String label;
}

class MaintenanceItem {
  const MaintenanceItem({
    required this.id,
    required this.name,
    required this.intervalKm,
    this.lastServiceOdoKm,
    this.lastServiceDateIso,
    this.note = '',
  });

  final String id;
  final String name;
  final double intervalKm;
  final double? lastServiceOdoKm;
  final String? lastServiceDateIso;
  final String note;

  double kmSinceLastService(double currentOdoKm) {
    final double base = lastServiceOdoKm ?? 0.0;
    final double diff = currentOdoKm - base;
    return diff < 0.0 ? 0.0 : diff;
  }

  double remainingKm(double currentOdoKm) {
    return intervalKm - kmSinceLastService(currentOdoKm);
  }

  double progressFraction(double currentOdoKm) {
    if (intervalKm <= 0.0) return 0.0;
    return (kmSinceLastService(currentOdoKm) / intervalKm).clamp(0.0, 1.0);
  }

  MaintenanceStatus statusFor(double currentOdoKm) {
    final double rem = remainingKm(currentOdoKm);
    if (rem <= 0.0) return MaintenanceStatus.overdue;
    if (rem <= intervalKm * 0.15) return MaintenanceStatus.dueSoon;
    return MaintenanceStatus.ok;
  }

  MaintenanceItem copyWith({
    String? id,
    String? name,
    double? intervalKm,
    double? lastServiceOdoKm,
    bool clearLastServiceOdo = false,
    String? lastServiceDateIso,
    bool clearLastServiceDate = false,
    String? note,
  }) {
    return MaintenanceItem(
      id: id ?? this.id,
      name: name ?? this.name,
      intervalKm: intervalKm ?? this.intervalKm,
      lastServiceOdoKm: clearLastServiceOdo
          ? null
          : (lastServiceOdoKm ?? this.lastServiceOdoKm),
      lastServiceDateIso: clearLastServiceDate
          ? null
          : (lastServiceDateIso ?? this.lastServiceDateIso),
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'intervalKm': intervalKm,
      'lastServiceOdoKm': lastServiceOdoKm,
      'lastServiceDateIso': lastServiceDateIso,
      'note': note,
    };
  }

  factory MaintenanceItem.fromJson(Map<String, dynamic> json) {
    return MaintenanceItem(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Service Item',
      intervalKm: (json['intervalKm'] as num?)?.toDouble() ?? 1000.0,
      lastServiceOdoKm: (json['lastServiceOdoKm'] as num?)?.toDouble(),
      lastServiceDateIso: json['lastServiceDateIso'] as String?,
      note: (json['note'] as String?) ?? '',
    );
  }
}
