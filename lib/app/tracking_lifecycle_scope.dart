import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/tracking/presentation/cubit/tracking_cubit.dart';

class TrackingLifecycleScope extends StatefulWidget {
  const TrackingLifecycleScope({required this.child, super.key});

  final Widget child;

  @override
  State<TrackingLifecycleScope> createState() => _TrackingLifecycleScopeState();
}

class _TrackingLifecycleScopeState extends State<TrackingLifecycleScope>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    context.read<TrackingCubit>().onAppLifecycleChanged(state);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
