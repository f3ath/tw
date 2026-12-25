import 'package:app/ui/list_actions.dart';
import 'package:app/ui/list_state_view.dart';
import 'package:app/ui/list_view_model.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps the original fetch and delete callbacks for the lifetime of the list.
/// Use a new key when switching to a different vehicle or service.
class const ListScreen<T>({
  super.key,
  required final PreferredSizeWidget appBar,
  required final Future<List<T>> Function() fetch,
  required final Future<void> Function(String id) delete,
  required final Widget Function(T item, ListActions actions) itemBuilder,
  required final String addLabel,
  required final Widget Function() addScreen,
  required final String errorMessage,
  required final String emptyMessage,
  required final Key loadingIndicatorKey,
  required final Key errorTextKey,
  required final Key retryButtonKey,
  required final Key emptyTextKey,
  required final Key deleteErrorSnackBarKey,
  required final Key addButtonKey,
  final EdgeInsetsGeometry? padding,
  final MainAxisSize errorMainAxisSize = MainAxisSize.min,
  final Future<void> Function(BuildContext)? onInitiallyEmpty,
}) extends StatefulWidget {
  @override
  State<ListScreen<T>> createState() => _ListScreenState<T>();
}

class _ListScreenState<T> extends State<ListScreen<T>> {
  late final ListViewModel<T> _model;
  late final ListActions _actions;

  @override
  void initState() {
    super.initState();
    _model = ListViewModel<T>(fetch: widget.fetch);
    _actions = ListActions(
      context: context,
      delete: widget.delete,
      reload: _model.load,
      errorSnackBarKey: widget.deleteErrorSnackBarKey,
    );
    if (widget.onInitiallyEmpty != null) _model.addListener(_onFirstLoad);
    _model.load();
  }

  Future<void> _onFirstLoad() async {
    if (_model.isLoading || _model.hasError) return;
    _model.removeListener(_onFirstLoad);
    final onEmpty = widget.onInitiallyEmpty;
    if (onEmpty == null || _model.items.isNotEmpty) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    await onEmpty(context);
    if (mounted) await _model.load();
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.appBar,
    body: ListStateView<T>(
      model: _model,
      loadingIndicatorKey: widget.loadingIndicatorKey,
      errorTextKey: widget.errorTextKey,
      retryButtonKey: widget.retryButtonKey,
      emptyTextKey: widget.emptyTextKey,
      errorMessage: widget.errorMessage,
      emptyMessage: widget.emptyMessage,
      errorMainAxisSize: widget.errorMainAxisSize,
      padding: widget.padding,
      itemBuilder: (item) => widget.itemBuilder(item, _actions),
    ),
    floatingActionButton: FloatingActionButton.extended(
      key: widget.addButtonKey,
      icon: const Icon(Icons.add),
      label: Text(widget.addLabel),
      onPressed: () => _actions.open(widget.addScreen()),
    ),
  );
}
