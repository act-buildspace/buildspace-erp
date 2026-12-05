import 'package:flutter/material.dart';

import '../domain/bill.dart';
import '../domain/contact_check.dart';
import '../domain/money.dart';
import '../domain/service_job.dart';

/// Services offered when adding an item. [ServiceKind.mixed] only describes a
/// whole bill, so it is not one of them.
final itemKinds = [
  for (final k in ServiceKind.values)
    if (k != ServiceKind.mixed) k,
];

String plainNumber(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

bool isBlank(TextEditingController c) => c.text.trim().isEmpty;

/// The error under a required field, shown once the person has tried to save.
String? requiredError(TextEditingController c, bool show, String fix) =>
    show && isBlank(c) ? fix : null;

class LineFields {
  LineFields({
    String description = '',
    String qty = '',
    String unit = '',
    String rate = '',
    this.fixed = false,
  }) : description = TextEditingController(text: description),
       quantity = TextEditingController(text: qty),
       unit = TextEditingController(text: unit),
       rate = TextEditingController(text: rate);

  factory LineFields.from(BillLine l) => LineFields(
    description: l.description,
    qty: plainNumber(l.quantity),
    unit: l.unit,
    rate: Money.format(l.ratePaise),
    fixed: l.fixedAmount,
  );

  final TextEditingController description;
  final TextEditingController quantity;
  final TextEditingController unit;
  final TextEditingController rate;

  /// One amount, no quantity or unit.
  bool fixed;

  BillLine toLine(ServiceKind kind) => fixed
      ? BillLine.fixed(
          description: description.text.trim(),
          amountPaise: Money.parsePaise(rate.text) ?? 0,
          kind: kind,
        )
      : BillLine(
          description: description.text.trim(),
          quantity: double.tryParse(quantity.text.trim()) ?? 0,
          unit: unit.text.trim(),
          ratePaise: Money.parsePaise(rate.text) ?? 0,
          kind: kind,
        );

  bool get isComplete =>
      !isBlank(description) &&
      !isBlank(rate) &&
      (fixed ||
          (!isBlank(unit) && (double.tryParse(quantity.text.trim()) ?? 0) > 0));

  void dispose() {
    description.dispose();
    quantity.dispose();
    unit.dispose();
    rate.dispose();
  }
}

/// Inputs for a 3D printing or laser engraving item.
class JobFields {
  JobFields([ServiceJob? j])
    : title = TextEditingController(text: j?.title ?? ''),
      items = TextEditingController(text: '${j?.items ?? 1}'),
      hrs = TextEditingController(
        text: j == null ? '' : '${j.seconds ~/ 3600}',
      ),
      mins = TextEditingController(
        text: j == null ? '' : '${(j.seconds % 3600) ~/ 60}',
      ),
      secs = TextEditingController(text: j == null ? '' : '${j.seconds % 60}'),
      hourRate = TextEditingController(
        text: Money.format(j?.hourRatePaise ?? ServiceJob.defaultHourRatePaise),
      ),
      grams = TextEditingController(
        text: j != null && j.grams > 0 ? plainNumber(j.grams) : '',
      ),
      gramRate = TextEditingController(
        text: Money.format(j?.gramRatePaise ?? ServiceJob.defaultGramRatePaise),
      ),
      itemCost = TextEditingController(
        text: j != null && j.itemCostPaise > 0
            ? Money.format(j.itemCostPaise)
            : '',
      ),
      discount = TextEditingController(
        text: j != null && j.discountPaise > 0
            ? Money.format(j.discountPaise)
            : '',
      ),
      rateAfter = TextEditingController(
        text: j?.rateAfterDiscountPaise == null
            ? ''
            : Money.format(j!.rateAfterDiscountPaise!),
      );

  final TextEditingController title;
  final TextEditingController items;
  final TextEditingController hrs;
  final TextEditingController mins;
  final TextEditingController secs;
  final TextEditingController hourRate;
  final TextEditingController grams;
  final TextEditingController gramRate;
  final TextEditingController itemCost;
  final TextEditingController discount;
  final TextEditingController rateAfter;

  ServiceJob toJob(ServiceKind kind) => ServiceJob(
    kind: kind,
    title: title.text.trim(),
    items: int.tryParse(items.text.trim()) ?? 0,
    hours: ServiceJob.hoursFrom(
      hours: int.tryParse(hrs.text.trim()) ?? 0,
      minutes: int.tryParse(mins.text.trim()) ?? 0,
      seconds: kind == ServiceKind.laserEngraving
          ? int.tryParse(secs.text.trim()) ?? 0
          : 0,
    ),
    hourRatePaise: Money.parsePaise(hourRate.text) ?? 0,
    grams: double.tryParse(grams.text.trim()) ?? 0,
    gramRatePaise: Money.parsePaise(gramRate.text) ?? 0,
    itemCostPaise: Money.parsePaise(itemCost.text) ?? 0,
    discountPaise: Money.parsePaise(discount.text) ?? 0,
    rateAfterDiscountPaise: rateAfter.text.trim().isEmpty
        ? null
        : Money.parsePaise(rateAfter.text),
  );

  /// Whether every required input is filled in and sensible.
  bool isComplete(ServiceKind kind) {
    final engraving = kind == ServiceKind.laserEngraving;
    final required = [
      items,
      hrs,
      mins,
      if (engraving) secs,
      hourRate,
      if (engraving) itemCost else ...[grams, gramRate],
    ];
    return required.every((c) => !isBlank(c)) &&
        (int.tryParse(items.text.trim()) ?? 0) > 0 &&
        (int.tryParse(mins.text.trim()) ?? 0) < 60 &&
        (!engraving || (int.tryParse(secs.text.trim()) ?? 0) < 60);
  }

  void dispose() {
    for (final c in [
      title,
      items,
      hrs,
      mins,
      secs,
      hourRate,
      grams,
      gramRate,
      itemCost,
      discount,
      rateAfter,
    ]) {
      c.dispose();
    }
  }
}

/// One thing on the bill. Its service decides which inputs it shows, so a
/// single bill can carry a print, an engraving and some guidance.
class EditorItem {
  EditorItem(this.kind, {LineFields? line, JobFields? job})
    : line =
          line ??
          LineFields(unit: kind.defaultUnit, fixed: kind.usuallyFixedAmount),
      job = job ?? JobFields();

  factory EditorItem.from(BillLine l) {
    final kind = l.kind ?? ServiceKind.other;
    return EditorItem(
      kind,
      line: LineFields.from(l),
      job: l.job == null ? null : JobFields(l.job),
    );
  }

  ServiceKind kind;
  final LineFields line;
  final JobFields job;

  bool get isJob => ServiceJob.supports(kind);

  BillLine toLine() => isJob ? job.toJob(kind).toLine() : line.toLine(kind);

  bool get isComplete => isJob ? job.isComplete(kind) : line.isComplete;

  /// Changing the service keeps what was typed, and lets an untouched line
  /// follow the new service's habits.
  void changeKind(ServiceKind next) {
    final untouched = line.description.text.isEmpty && line.rate.text.isEmpty;
    if (line.unit.text.trim().isEmpty || line.unit.text == kind.defaultUnit) {
      line.unit.text = next.defaultUnit;
    }
    if (untouched) line.fixed = next.usuallyFixedAmount;
    kind = next;
  }

  void dispose() {
    line.dispose();
    job.dispose();
  }
}

class PartyFields {
  PartyFields([BillParty? p])
    : name = TextEditingController(text: p?.name ?? ''),
      address = TextEditingController(text: p?.address ?? ''),
      contact = TextEditingController(text: p?.contact ?? '');
  final TextEditingController name;
  final TextEditingController address;
  final TextEditingController contact;

  bool get isComplete =>
      !isBlank(name) &&
      !isBlank(address) &&
      ContactCheck.problem(contact.text) == null;

  BillParty toParty() => BillParty(
    name: name.text.trim(),
    address: address.text.trim(),
    contact: contact.text.trim(),
  );

  void dispose() {
    name.dispose();
    address.dispose();
    contact.dispose();
  }
}
