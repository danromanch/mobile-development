import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_theme.dart';
import '../../../core/app_state.dart';
import '../../../core/models/delivery_model.dart';
import '../../../core/models/user_model.dart';
import '../../../data/dependencies/app_dependencies.dart';
import '../../../data/repositories/abstract_delivery_repository.dart';
import '../../../services/connectivity_service.dart';
import '../../../services/mqtt_service.dart';
import '../../../widgets/mailbox_status_card.dart';
import '../widgets/add_delivery_dialog.dart';
import '../widgets/cell_card.dart';
import '../widgets/home_header.dart';
import '../widgets/offline_banner.dart';
import '../widgets/temperature_card.dart';

const _totalCells = 5;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  UserModel? _user;
  List<DeliveryModel> _deliveries = [];
  AbstractDeliveryRepository? _deliveryRepo;

  bool _mqttConnected = false;
  String? _latestTemperature;
  final List<TempReading> _tempHistory = [];

  bool _isOnline = true;
  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<String>? _mqttSub;

  @override
  void initState() {
    super.initState();
    _loadData();
    _connectMqtt();
    _monitorConnectivity();
    _consumePendingWarning();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _mqttSub?.cancel();
    super.dispose();
  }

  void _consumePendingWarning() {
    final warning = AppState.pendingWarning;
    if (warning == null) return;
    AppState.pendingWarning = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(warning),
          backgroundColor: Colors.orange.shade700,
          duration: const Duration(seconds: 6),
        ),
      );
    });
  }

  Future<void> _connectMqtt() async {
    final connected = await MqttService.instance.connect();
    if (!mounted) return;
    setState(() => _mqttConnected = connected);

    _mqttSub = MqttService.instance.messages.listen((payload) {
      if (!mounted) return;
      setState(() {
        _latestTemperature = payload;
        _tempHistory.insert(0, TempReading(value: payload, time: DateTime.now()));
        if (_tempHistory.length > 10) _tempHistory.removeLast();
      });
    });
  }

  void _monitorConnectivity() {
    _connectivitySub =
        ConnectivityService.instance.onStatusChanged.listen((isOnline) {
      if (!mounted) return;
      setState(() => _isOnline = isOnline);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isOnline ? 'Internet connection restored.' : 'Internet connection lost.',
          ),
          backgroundColor: isOnline ? Colors.green : Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );

      if (isOnline && !MqttService.instance.isConnected) {
        _connectMqtt();
      }
    });
  }

  Future<void> _loadData() async {
    final user = await AppDependencies.userRepository.getUser();

    if (!mounted) return;
    if (user == null) {
      await Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    final repo = AppDependencies.deliveryRepositoryFor(user.email);
    final deliveries = await repo.getDeliveries();
    deliveries.sort((a, b) => a.cell.compareTo(b.cell));

    if (!mounted) return;
    setState(() {
      _user = user;
      _deliveryRepo = repo;
      _deliveries = deliveries;
    });
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await MqttService.instance.disconnect();
    await AppDependencies.clearSession();

    if (!mounted) return;
    await Navigator.pushReplacementNamed(context, '/login');
  }

  Future<void> _showAddDelivery() async {
    final occupied = _deliveries.map((d) => d.cell).toSet();
    final emptyCells = [
      for (var i = 1; i <= _totalCells; i++)
        if (!occupied.contains(i)) i,
    ];

    if (emptyCells.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All postbox cells are occupied.')),
      );
      return;
    }

    final delivery = await showDialog<DeliveryModel>(
      context: context,
      builder: (ctx) => AddDeliveryDialog(emptyCells: emptyCells),
    );

    if (delivery == null || !mounted) return;

    try {
      await _deliveryRepo!.addDelivery(delivery);
      // Reload from cache so list has the server-assigned ID.
      final updated = await _deliveryRepo!.getDeliveries();
      if (!mounted) return;
      setState(() => _deliveries = updated..sort((a, b) => a.cell.compareTo(b.cell)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _removeDelivery(int cell) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove delivery'),
        content: Text('Remove the delivery from Cell $cell?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _deliveryRepo!.removeDelivery(cell);
      setState(() => _deliveries.removeWhere((d) => d.cell == cell));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e'), backgroundColor: Colors.red),
      );
    }
  }

  String get _initials {
    final name = _user?.name ?? '';
    if (name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts[0][0].toUpperCase();
  }

  Map<int, DeliveryModel> _buildCellMap() {
    final map = <int, DeliveryModel>{};
    for (final d in _deliveries) {
      map[d.cell] = d;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final cells = _buildCellMap();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      floatingActionButton: FloatingActionButton(
        onPressed: _isOnline ? _showAddDelivery : null,
        backgroundColor: _isOnline ? AppTheme.accent : Colors.grey.shade400,
        tooltip: _isOnline ? 'Add delivery' : 'Go online to add deliveries',
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: HomeHeader(
                user: _user,
                initials: _initials,
                onLogout: _logout,
                onProfile: () => Navigator.pushNamed(context, '/profile'),
              ),
            ),
            if (!_isOnline)
              const SliverToBoxAdapter(child: OfflineBanner()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: MailboxStatusCard(
                  hasNewMail: _deliveries.isNotEmpty,
                  mailCount: _deliveries.length,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: TemperatureCard(
                  connected: _mqttConnected,
                  latest: _latestTemperature,
                  history: _tempHistory,
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Text(
                  'Postbox Cells',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final cellNumber = index + 1;
                  final delivery = cells[cellNumber];
                  return CellCard(
                    cell: cellNumber,
                    delivery: delivery,
                    onRemove: delivery != null ? () => _removeDelivery(cellNumber) : null,
                  );
                },
                childCount: _totalCells,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }
}
