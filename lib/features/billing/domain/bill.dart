import 'drive_status.dart';
import 'service_job.dart';

enum BillStatus {
  draft,
  issued,
  cancelled;

  static BillStatus parse(Object? raw) => BillStatus.values.firstWhere(
    (s) => s.name == raw,
    orElse: () => BillStatus.draft,
  );

  String get label => switch (this) {
    BillStatus.draft => 'Draft',
    BillStatus.issued => 'Issued',
    BillStatus.cancelled => 'Cancelled',
  };
}

/// What the bill is for. Decides the default unit and the printed instructions.
enum ServiceKind {
  printing3d('3D printing', 'gram'),
  laserEngraving('Laser engraving', 'piece'),
  projectGuidance('Project guidance', 'hour'),
  components('Components', 'piece'),
  other('Other', 'unit'),

  /// Only on a bill that mixes services. Not offered when choosing an item.
  mixed('Several services', 'item');

  const ServiceKind(this.label, this.defaultUnit);
  final String label;
  final String defaultUnit;

  /// Work that is usually a flat amount rather than a counted quantity.
  bool get usuallyFixedAmount => this == projectGuidance || this == other;

  static ServiceKind parse(Object? raw) => ServiceKind.values.firstWhere(
    (s) => s.name == raw,
    orElse: () => ServiceKind.other,
  );
}

class BillParty {
  const BillParty({required this.name, this.address = '', this.contact = ''});

  final String name;
  final String address;
  final String contact;

  bool get isEmpty => name.trim().isEmpty;

  Map<String, Object?> toMap() => {
    'name': name,
    'address': address,
    'contact': contact,
  };

  factory BillParty.fromMap(Map<String, Object?>? map) => BillParty(
    name: (map?['name'] as String?) ?? '',
    address: (map?['address'] as String?) ?? '',
    contact: (map?['contact'] as String?) ?? '',
  );
}

class BillLine {
  const BillLine({
    required this.description,
    required this.quantity,
    required this.unit,
    required this.ratePaise,
    this.fixedAmount = false,
    this.kind,
    this.job,
  });

  /// A line with one amount and no quantity or unit, for work that is not
  /// counted (project guidance, a flat fee). Stored as quantity 1.
  const BillLine.fixed({
    required this.description,
    required int amountPaise,
    this.kind,
  }) : quantity = 1,
       unit = '',
       ratePaise = amountPaise,
       fixedAmount = true,
       job = null;

  final String description;
  final double quantity;
  final String unit;
  final int ratePaise;
  final bool fixedAmount;

  /// Which service this item is. Optional for older bills.
  final ServiceKind? kind;

  /// For 3D printing and laser engraving: the inputs this line was made from,
  /// so the draft can be edited again.
  final ServiceJob? job;

  int get amountPaise => (quantity * ratePaise).round();

  Map<String, Object?> toMap() => {
    'description': description,
    'quantity': quantity,
    'unit': unit,
    'ratePaise': ratePaise,
    'fixed': fixedAmount,
    'kind': kind?.name,
    'job': job?.toMap(),
  };

  factory BillLine.fromMap(Map<String, Object?> map) => BillLine(
    description: (map['description'] as String?) ?? '',
    quantity: ((map['quantity'] as num?) ?? 0).toDouble(),
    unit: (map['unit'] as String?) ?? '',
    ratePaise: ((map['ratePaise'] as num?) ?? 0).toInt(),
    fixedAmount: (map['fixed'] as bool?) ?? false,
    kind: map['kind'] == null ? null : ServiceKind.parse(map['kind']),
    job: map['job'] is Map && map['kind'] != null
        ? ServiceJob.fromMap(
            ServiceKind.parse(map['kind']),
            (map['job'] as Map).cast(),
          )
        : null,
  );
}

class Bill {
  const Bill({
    required this.id,
    required this.status,
    required this.service,
    required this.billTo,
    required this.deliveredTo,
    required this.lines,
    this.instructions = '',
    this.number,
    this.isPaid = false,
    this.createdBy = '',
    this.createdAt,
    this.issuedAt,
    this.paidAt,
    this.localArchived = false,
    this.driveStatus,
    this.driveFileId,
  });

  final String id;
  final BillStatus status;
  final ServiceKind service;
  final BillParty billTo;
  final BillParty deliveredTo;
  final List<BillLine> lines;
  final String instructions;

  /// `YYYYMMDD` plus a 3-digit day sequence. Only issued bills have one.
  final String? number;
  final bool isPaid;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? issuedAt;
  final DateTime? paidAt;

  /// Archive state, written by the admin's app after issue.
  final bool localArchived;
  final String? driveStatus;
  final String? driveFileId;

  /// The service for the whole bill: the one every item shares, or "several".
  static ServiceKind serviceFor(List<BillLine> lines) {
    final kinds = {for (final l in lines) l.kind ?? ServiceKind.other};
    if (kinds.isEmpty) return ServiceKind.other;
    return kinds.length == 1 ? kinds.first : ServiceKind.mixed;
  }

  bool get isDraft => status == BillStatus.draft;
  bool get isIssued => status == BillStatus.issued;
  bool get isUnpaid => isIssued && !isPaid;

  /// The local PDF copy is missing.
  bool get archivePending => isIssued && !localArchived;

  DriveStatus get drive => DriveStatus.parse(driveStatus);

  /// The Drive copy is missing or failed.
  bool get drivePending => isIssued && drive != DriveStatus.uploaded;

  int get subtotalPaise => lines.fold(0, (sum, l) => sum + l.amountPaise);

  /// The total is rounded to the nearest rupee; the difference is shown as
  /// the round off line (half a rupee rounds up).
  int get totalPaise => ((subtotalPaise + 50) ~/ 100) * 100;
  int get roundOffPaise => totalPaise - subtotalPaise;

  /// Name shown in lists: who the bill is addressed to.
  String get title => billTo.name.isEmpty ? 'Untitled bill' : billTo.name;

  Bill copyWith({
    BillStatus? status,
    ServiceKind? service,
    BillParty? billTo,
    BillParty? deliveredTo,
    List<BillLine>? lines,
    String? instructions,
    String? number,
    bool? isPaid,
    DateTime? issuedAt,
    DateTime? paidAt,
    bool? localArchived,
    String? driveStatus,
    String? driveFileId,
  }) => Bill(
    id: id,
    status: status ?? this.status,
    service: service ?? this.service,
    billTo: billTo ?? this.billTo,
    deliveredTo: deliveredTo ?? this.deliveredTo,
    lines: lines ?? this.lines,
    instructions: instructions ?? this.instructions,
    number: number ?? this.number,
    isPaid: isPaid ?? this.isPaid,
    createdBy: createdBy,
    createdAt: createdAt,
    issuedAt: issuedAt ?? this.issuedAt,
    paidAt: paidAt ?? this.paidAt,
    localArchived: localArchived ?? this.localArchived,
    driveStatus: driveStatus ?? this.driveStatus,
    driveFileId: driveFileId ?? this.driveFileId,
  );

  /// What a draft needs before an admin can issue it.
  List<String> get problems => [
    if (billTo.isEmpty) 'Add who the bill is for.',
    if (lines.isEmpty) 'Add at least one item.',
    if (lines.isNotEmpty && subtotalPaise <= 0) 'The bill total is zero.',
    for (var i = 0; i < lines.length; i++) ...[
      if (lines[i].description.trim().isEmpty)
        'Item ${i + 1} needs a description.',
      if (lines[i].quantity <= 0) 'Item ${i + 1} needs a quantity.',
    ],
  ];
}

/// `YYYYMMDD` + 3-digit sequence for the day, for example `20260926001`.
class BillNumber {
  const BillNumber._();

  static String dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}'
      '${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';

  static String format(DateTime date, int sequence) =>
      '${dayKey(date)}${sequence.toString().padLeft(3, '0')}';

  /// The day counter document id, for example `bill-20260926`.
  static String counterId(DateTime date) => 'bill-${dayKey(date)}';
}
