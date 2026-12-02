import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ui_state.dart';
import '../providers/ui_state_provider.dart';
import 'app_components.dart';

class StateView<T> extends StatelessWidget {
  final Widget Function(T data) onData;
  final VoidCallback? onRetry;
  final Widget? loadingWidget;
  final String emptyTitle;
  final String emptySubtitle;

  const StateView({
    super.key,
    required this.onData,
    this.onRetry,
    this.loadingWidget,
    this.emptyTitle = 'Belum ada data',
    this.emptySubtitle = 'Data akan tampil di sini setelah tersedia.',
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<UiStateProvider<T>>(
      builder: (context, provider, child) {
        final state = provider.state;

        switch (state.status) {
          case UiStatus.loading:
            return loadingWidget ?? const ComplaintListSkeleton();

          case UiStatus.data:
            return onData(state.data as T);

          case UiStatus.empty:
            return EmptyStateBox(
              icon: Icons.inbox_outlined,
              title: emptyTitle,
              subtitle: emptySubtitle,
            );

          case UiStatus.error:
            return ErrorStateBox(
              message: state.message ?? 'Terjadi kesalahan',
              onRetry: onRetry,
            );
        }
      },
    );
  }
}
