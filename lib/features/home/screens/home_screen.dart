import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app_theme.dart';
import '../../../core/app_state.dart';
import '../../../core/models/delivery_model.dart';
import '../../../widgets/mailbox_status_card.dart';
import '../cubit/delivery_cubit.dart';
import '../cubit/delivery_state.dart';
import '../cubit/sensor_cubit.dart';
import '../cubit/sensor_state.dart';
import '../widgets/add_delivery_dialog.dart';
import '../widgets/cell_card.dart';
import '../widgets/home_header.dart';
import '../widgets/offline_banner.dart';
import '../widgets/temperature_card.dart';

const _totalCells = 5;

Future<bool> _confirm(BuildContext ctx, String title, String body, String action) async =>
    await showDialog<bool>(
      context: ctx,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(action, style: const TextStyle(color: Colors.red))),
        ],
      ),
    ) ??
    false;

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => DeliveryCubit()..load()),
        BlocProvider(create: (_) => SensorCubit()..connect()),
      ],
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  String _initials(String name) {
    if (name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts[0][0].toUpperCase();
  }

  Future<void> _addDelivery(BuildContext ctx, List<int> emptyCells) async {
    if (emptyCells.isEmpty) {
      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('All postbox cells are occupied.')));
      return;
    }
    final delivery = await showDialog<DeliveryModel>(context: ctx, builder: (_) => AddDeliveryDialog(emptyCells: emptyCells));
    if (delivery == null || !ctx.mounted) return;
    await ctx.read<DeliveryCubit>().addDelivery(delivery);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<DeliveryCubit, DeliveryState>(
          listenWhen: (p, c) => c is DeliveryLoggedOut || c is DeliveryActionError || (p is! DeliveryReady && c is DeliveryReady),
          listener: (ctx, state) {
            if (state is DeliveryLoggedOut) { Navigator.pushReplacementNamed(ctx, '/login'); return; }
            if (state is DeliveryActionError) {
              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(state.message), backgroundColor: Colors.red));
              return;
            }
            final w = AppState.pendingWarning;
            if (w != null) {
              AppState.pendingWarning = null;
              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(w), backgroundColor: Colors.orange.shade700, duration: const Duration(seconds: 6)));
            }
          },
        ),
        BlocListener<DeliveryCubit, DeliveryState>(
          listenWhen: (p, c) => p is DeliveryReady && c is DeliveryReady && p.isOnline != c.isOnline,
          listener: (ctx, state) {
            if (state is! DeliveryReady) return;
            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
              content: Text(state.isOnline ? 'Internet connection restored.' : 'Internet connection lost.'),
              backgroundColor: state.isOnline ? Colors.green : Colors.red,
              duration: const Duration(seconds: 3),
            ));
          },
        ),
      ],
      child: BlocBuilder<DeliveryCubit, DeliveryState>(
        builder: (ctx, state) {
          if (state is! DeliveryReady) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          final cells = {for (final d in state.deliveries) d.cell: d};
          final emptyCells = [for (var i = 1; i <= _totalCells; i++) if (!cells.containsKey(i)) i];
          return Scaffold(
            backgroundColor: AppTheme.surface,
            floatingActionButton: FloatingActionButton(
              onPressed: state.isOnline ? () => _addDelivery(ctx, emptyCells) : null,
              backgroundColor: state.isOnline ? AppTheme.accent : Colors.grey.shade400,
              tooltip: state.isOnline ? 'Add delivery' : 'Go online to add deliveries',
              child: const Icon(Icons.add, color: Colors.white),
            ),
            body: SafeArea(
              child: CustomScrollView(slivers: [
                SliverToBoxAdapter(child: HomeHeader(
                  user: state.user, initials: _initials(state.user.name),
                  onLogout: () async {
                    if (await _confirm(ctx, 'Sign out', 'Are you sure you want to sign out?', 'Sign out') && ctx.mounted) ctx.read<DeliveryCubit>().logout();
                  },
                  onProfile: () => Navigator.pushNamed(ctx, '/profile'),
                )),
                if (!state.isOnline) const SliverToBoxAdapter(child: OfflineBanner()),
                SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), child: MailboxStatusCard(hasNewMail: state.deliveries.isNotEmpty, mailCount: state.deliveries.length))),
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: BlocBuilder<SensorCubit, SensorState>(builder: (_, sensor) => TemperatureCard(
                    connected: sensor is SensorConnected,
                    latest: sensor is SensorConnected ? sensor.latest : null,
                    history: sensor is SensorConnected ? sensor.history : const [],
                  )),
                )),
                const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(16, 24, 16, 8), child: Text('Postbox Cells', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.primary)))),
                SliverList(delegate: SliverChildBuilderDelegate((ctx2, i) {
                  final n = i + 1;
                  final d = cells[n];
                  return CellCard(cell: n, delivery: d, onRemove: d != null ? () async {
                    if (await _confirm(ctx2, 'Remove delivery', 'Remove the delivery from Cell $n?', 'Remove') && ctx2.mounted) ctx2.read<DeliveryCubit>().removeDelivery(n);
                  } : null);
                }, childCount: _totalCells)),
                const SliverToBoxAdapter(child: SizedBox(height: 96)),
              ]),
            ),
          );
        },
      ),
    );
  }
}
