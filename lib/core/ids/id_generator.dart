import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/data.dart';
import 'package:uuid/uuid.dart';

import '../time/clock.dart';

/// Generates UUID v7 ids in Dart before a row is inserted (ADR-0003).
///
/// The timestamp part comes from [Clock], so ids are ordered by creation time.
class IdGenerator {
  IdGenerator(this._clock);

  final Clock _clock;
  static const _uuid = Uuid();

  String next() =>
      _uuid.v7(config: V7Options(_clock.now().millisecondsSinceEpoch, null));
}

final idGeneratorProvider = Provider<IdGenerator>(
  (ref) => IdGenerator(ref.watch(clockProvider)),
);
