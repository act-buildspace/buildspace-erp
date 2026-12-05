import 'bill.dart';
import 'money.dart';

/// A 3D print or laser engraving job, billed as one entity: how many items,
/// how long each takes, the material (grams) or the cost of the item being
/// engraved, and an optional discount.
///
/// Per item: hours x hourly rate, plus grams x gram rate (3D printing) or the
/// item's own cost (laser engraving). The bill gets a single line.
class ServiceJob {
  const ServiceJob({
    required this.kind,
    this.items = 1,
    this.hours = 0,
    this.hourRatePaise = defaultHourRatePaise,
    this.grams = 0,
    this.gramRatePaise = defaultGramRatePaise,
    this.itemCostPaise = 0,
    this.discountPaise = 0,
    this.rateAfterDiscountPaise,
    this.title = '',
  });

  /// Rates the club charges today: Rs 50 an hour and Rs 2 a gram.
  static const defaultHourRatePaise = 5000;
  static const defaultGramRatePaise = 200;

  static bool supports(ServiceKind kind) =>
      kind == ServiceKind.printing3d || kind == ServiceKind.laserEngraving;

  final ServiceKind kind;
  final int items;
  final double hours;
  final int hourRatePaise;
  final double grams;
  final int gramRatePaise;

  /// Cost of each item being engraved (laser engraving only).
  final int itemCostPaise;

  /// Discount off the whole job. Optional.
  final int discountPaise;

  /// When set, this is the rate per item and the discount is ignored.
  final int? rateAfterDiscountPaise;

  /// What the item is, e.g. "Chassis bracket". Optional.
  final String title;

  /// Total time per item in whole seconds.
  int get seconds => (hours * 3600).round();

  /// Hours as a number for the multiplication: 1 h 30 min is 1.5.
  static double hoursFrom({int hours = 0, int minutes = 0, int seconds = 0}) =>
      (hours * 3600 + minutes * 60 + seconds) / 3600;

  /// The time per item as printed on the bill, e.g. "1 h 30 min" or
  /// "2 min 15 s". Empty when there is no time.
  String get durationLabel {
    final total = seconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    return [
      if (h > 0) '$h h',
      if (m > 0) '$m min',
      if (s > 0) '$s s',
    ].join(' ');
  }

  bool get isPrinting => kind == ServiceKind.printing3d;

  int get timeCostPaise => (hours * hourRatePaise).round();
  int get materialCostPaise =>
      isPrinting ? (grams * gramRatePaise).round() : itemCostPaise;

  /// Cost of one item before any discount.
  int get perItemPaise => timeCostPaise + materialCostPaise;

  int get grossPaise => perItemPaise * items;

  /// Rate per item that goes on the bill.
  int get ratePaise {
    final override = rateAfterDiscountPaise;
    if (override != null) return override;
    if (items <= 0) return perItemPaise;
    final net = (grossPaise - discountPaise).clamp(0, grossPaise);
    return (net / items).round();
  }

  bool get hasInput =>
      items > 0 && (perItemPaise > 0 || rateAfterDiscountPaise != null);

  /// The single bill line for this job.
  BillLine toLine() {
    final parts = <String>[
      if (seconds > 0)
        '$durationLabel ${isPrinting ? 'print time' : 'engraving time'}',
      if (isPrinting && grams > 0) '${_n(grams)} g filament',
      if (!isPrinting && itemCostPaise > 0)
        'item cost ${Money.formatRupees(itemCostPaise)}',
    ];
    final discounted = rateAfterDiscountPaise == null && discountPaise > 0;
    return BillLine(
      description: [
        kind.label,
        if (title.isNotEmpty) ' - $title',
        if (parts.isNotEmpty) ': ${parts.join(', ')}',
        ' per item',
        if (discounted)
          ' (after ${Money.formatRupees(discountPaise)} discount)',
      ].join(),
      quantity: items.toDouble(),
      unit: 'item',
      ratePaise: ratePaise,
      kind: kind,
      job: this,
    );
  }

  Map<String, Object?> toMap() => {
    'items': items,
    'hours': hours,
    'hourRatePaise': hourRatePaise,
    'grams': grams,
    'gramRatePaise': gramRatePaise,
    'itemCostPaise': itemCostPaise,
    'discountPaise': discountPaise,
    'rateAfterDiscountPaise': rateAfterDiscountPaise,
    'title': title,
  };

  factory ServiceJob.fromMap(ServiceKind kind, Map<String, Object?> m) =>
      ServiceJob(
        kind: kind,
        items: ((m['items'] as num?) ?? 1).toInt(),
        hours: ((m['hours'] as num?) ?? 0).toDouble(),
        hourRatePaise: ((m['hourRatePaise'] as num?) ?? defaultHourRatePaise)
            .toInt(),
        grams: ((m['grams'] as num?) ?? 0).toDouble(),
        gramRatePaise: ((m['gramRatePaise'] as num?) ?? defaultGramRatePaise)
            .toInt(),
        itemCostPaise: ((m['itemCostPaise'] as num?) ?? 0).toInt(),
        discountPaise: ((m['discountPaise'] as num?) ?? 0).toInt(),
        rateAfterDiscountPaise: (m['rateAfterDiscountPaise'] as num?)?.toInt(),
        title: (m['title'] as String?) ?? '',
      );

  static String _n(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}
