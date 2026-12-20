import 'package:flutter/widgets.dart';
import 'app_loading.dart';
import 'app_empty_state.dart';

/// Declarative async state rendering with caller-owned error and empty designs.
class AppStateView<T> extends StatelessWidget {
  const AppStateView(
      {super.key,
      required this.loading,
      required this.data,
      this.error,
      this.empty,
      this.isEmpty = false});
  final bool loading;
  final Widget data;
  final Widget? error;
  final Widget? empty;
  final bool isEmpty;
  @override
  Widget build(BuildContext context) {
    if (loading) return const AppLoading();
    if (error != null) return error!;
    if (isEmpty && empty != null) return empty!;
    return data;
  }
}
