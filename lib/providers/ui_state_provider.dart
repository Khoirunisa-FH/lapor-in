import 'package:flutter/foundation.dart';
import '../models/ui_state.dart';

class UiStateProvider<T> extends ChangeNotifier {
  UiState<T> _state = UiState<T>.loading();

  UiState<T> get state => _state;

  void setLoading() {
    _state = UiState<T>.loading();
    notifyListeners();
  }

  void setData(T data) {
    _state = UiState<T>.data(data);
    notifyListeners();
  }

  void setEmpty() {
    _state = UiState<T>.empty();
    notifyListeners();
  }

  void setError(String message) {
    _state = UiState<T>.error(message);
    notifyListeners();
  }
}
