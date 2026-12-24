import 'dart:async';

import 'package:flutter/foundation.dart';

/// Marker interface for user actions/intents in MVI.
abstract interface class MviIntent {}

/// Marker interface for immutable UI state snapshots in MVI.
abstract interface class MviState {}

/// Marker interface for one-shot side effects (snackbar, navigation, share).
abstract interface class MviEffect {}

/// Lightweight, framework-agnostic MVI state holder matching
/// `apptrace-android`'s `MviStore`.
///
/// Promotes strict unidirectional data flow: `Intent -> Reduce -> State / Effect`.
abstract class MviStore<
  I extends MviIntent,
  S extends MviState,
  E extends MviEffect
> {
  MviStore(S initialState) : _state = ValueNotifier<S>(initialState);

  final ValueNotifier<S> _state;
  final StreamController<E> _effects = StreamController<E>.broadcast();

  /// Reactive immutable state stream exposed to widgets / Riverpod providers.
  ValueListenable<S> get stateListenable => _state;

  /// Current immutable state snapshot.
  S get state => _state.value;

  /// One-shot side-effect stream (snackbar, navigation, share).
  Stream<E> get effects => _effects.stream;

  /// Processes a user [intent].
  void dispatch(I intent);

  /// Produces the next immutable state snapshot.
  @protected
  void reduce(S Function(S current) transform) {
    _state.value = transform(_state.value);
  }

  /// Emits a one-shot [effect] to listeners.
  @protected
  void emitEffect(E effect) {
    if (!_effects.isClosed) {
      _effects.add(effect);
    }
  }

  /// Releases state and effect stream resources.
  @mustCallSuper
  void dispose() {
    _state.dispose();
    unawaited(_effects.close());
  }
}
