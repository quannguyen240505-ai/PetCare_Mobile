import 'package:flutter/foundation.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/features/pets/models/pet_models.dart';
import 'package:petcare_mobile/features/pets/services/pet_actions.dart';

class PetListViewModel extends ChangeNotifier {
  PetListViewModel(this._actions);
  final PetActions _actions;
  List<Pet>? pets;
  AppFailure? failure;
  bool busy = false;
  bool _disposed = false;

  Future<void> load() async {
    if (busy || _disposed) return;
    busy = true;
    failure = null;
    notifyListeners();
    try {
      final result = await _actions.list();
      if (!_disposed) {
        pets = result.data;
        failure = result.failure;
      }
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
