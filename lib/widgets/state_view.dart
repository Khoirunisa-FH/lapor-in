import 'package:flutter/material.dart';
import '../models/ui_state.dart';

class StateView<T> extends StatelessWidget {
  final UiState<T> state;
  final Widget Function(T data) onData;
  final VoidCallback? onRetry;

  const StateView({
    super.key,
    required this.state,
    required this.onData,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case UiStatus.loading:
        return const Center(child: CircularProgressIndicator());

      case UiStatus.data:
        return onData(state.data as T);

      case UiStatus.empty:
        return const Center(child: Text('Belum ada data tersedia'));

      case UiStatus.error:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.message ?? 'Terjadi kesalahan',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              if (onRetry != null)
                ElevatedButton(
                  onPressed: onRetry,
                  child: const Text('Coba Lagi'),
                ),
            ],
          ),
        );
    }
  }
}
