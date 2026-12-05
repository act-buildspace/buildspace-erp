import 'dart:async';

import '../domain/billing_settings.dart';
import '../domain/billing_settings_repository.dart';

class FakeBillingSettingsRepository implements BillingSettingsRepository {
  FakeBillingSettingsRepository([this._current = const BillingSettings()]);
  BillingSettings _current;
  final _controller = StreamController<BillingSettings>.broadcast();

  @override
  Stream<BillingSettings> watch() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<void> save(BillingSettings settings) async {
    _current = settings;
    _controller.add(settings);
  }
}
