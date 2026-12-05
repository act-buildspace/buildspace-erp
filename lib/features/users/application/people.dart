import '../../../core/auth/app_user.dart';

/// The People screen's data, split the way the admin works through it.
/// Pure, so it is tested without Flutter.
class PeopleView {
  const PeopleView({required this.waiting, required this.others});

  factory PeopleView.from(List<AppUser> all) {
    bool isWaiting(AppUser u) => u.active && u.role == Role.pending;
    final others = all.where((u) => !isWaiting(u)).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final waiting = all.where(isWaiting).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return PeopleView(waiting: waiting, others: others);
  }

  final List<AppUser> waiting;
  final List<AppUser> others;

  int get total => waiting.length + others.length;
}
