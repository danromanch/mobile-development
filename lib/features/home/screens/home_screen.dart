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

const _totalCells = 5;

String _formatDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);
  if (target == today) return 'Today';
  if (target == today.subtract(const Duration(days: 1))) return 'Yesterday';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}';
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  UserModel? _user;
  List<DeliveryModel> _deliveries = [];
  AbstractDeliveryRepository? _deliveryRepo;

  // MQTT state
  bool _mqttConnected = false;
  String? _latestTemperature;
  final List<_TempReading> _tempHistory = [];

  // Connectivity state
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
        _tempHistory.insert(
          0,
          _TempReading(value: payload, time: DateTime.now()),
        );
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
            isOnline
                ? 'Internet connection restored.'
                : 'Internet connection lost.',
          ),
          backgroundColor: isOnline ? Colors.green : Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );

      // Reconnect MQTT when internet comes back.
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
            child: const Text(
              'Sign out',
              style: TextStyle(color: Colors.red),
            ),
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
      builder: (ctx) => _AddDeliveryDialog(emptyCells: emptyCells),
    );

    if (delivery == null || !mounted) return;

    await _deliveryRepo!.addDelivery(delivery);
    setState(() {
      _deliveries.add(delivery);
      _deliveries.sort((a, b) => a.cell.compareTo(b.cell));
    });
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

    await _deliveryRepo!.removeDelivery(cell);
    setState(() => _deliveries.removeWhere((d) => d.cell == cell));
  }

  String get _initials {
    final name = _user?.name ?? '';
    if (name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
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
        onPressed: _showAddDelivery,
        backgroundColor: AppTheme.accent,
        tooltip: 'Add delivery',
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _HomeHeader(
                user: _user,
                initials: _initials,
                onLogout: _logout,
                onProfile: () => Navigator.pushNamed(context, '/profile'),
              ),
            ),
            if (!_isOnline)
              const SliverToBoxAdapter(child: _OfflineBanner()),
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
                child: _TemperatureCard(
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
                  return _CellCard(
                    cell: cellNumber,
                    delivery: delivery,
                    onRemove: delivery != null
                        ? () => _removeDelivery(cellNumber)
                        : null,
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

// ---------------------------------------------------------------------------
// Temperature card widget
// ---------------------------------------------------------------------------

class _TempReading {
  _TempReading({required this.value, required this.time});
  final String value;
  final DateTime time;
}

class _TemperatureCard extends StatelessWidget {
  const _TemperatureCard({
    required this.connected,
    required this.latest,
    required this.history,
  });

  final bool connected;
  final String? latest;
  final List<_TempReading> history;

  String _timeLabel(DateTime t) {
    final now = DateTime.now();
    final diff = now.difference(t);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                const Icon(
                  Icons.thermostat_outlined,
                  size: 20,
                  color: AppTheme.accent,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Temperature Monitor',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: connected
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: connected ? Colors.green : Colors.red,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        connected
                            ? Icons.circle
                            : Icons.circle_outlined,
                        size: 8,
                        color: connected ? Colors.green : Colors.red,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        connected ? 'Connected' : 'Disconnected',
                        style: TextStyle(
                          fontSize: 11,
                          color: connected ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: latest != null
                ? Row(
                    children: [
                      Text(
                        latest!,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          '°C',
                          style: TextStyle(
                            fontSize: 18,
                            color: AppTheme.subtle,
                          ),
                        ),
                      ),
                    ],
                  )
                : Text(
                    connected
                        ? 'Waiting for data…'
                        : 'MQTT not connected',
                    style: const TextStyle(
                      color: AppTheme.subtle,
                      fontSize: 14,
                    ),
                  ),
          ),
          if (history.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppTheme.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Text(
                'Recent readings',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            ...history.take(5).map(
                  (r) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${r.value} °C',
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppTheme.primary,
                          ),
                        ),
                        Text(
                          _timeLabel(r.time),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.subtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Offline banner
// ---------------------------------------------------------------------------

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.orange.shade700,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: const Row(
        children: [
          Icon(Icons.wifi_off, color: Colors.white, size: 16),
          SizedBox(width: 8),
          Text(
            'No internet connection',
            style: TextStyle(color: Colors.white, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.user,
    required this.initials,
    required this.onLogout,
    required this.onProfile,
  });

  final UserModel? user;
  final String initials;
  final VoidCallback onLogout;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 8, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              Text(
                user?.name ?? '…',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.logout, color: AppTheme.subtle),
                tooltip: 'Sign out',
                onPressed: onLogout,
              ),
              GestureDetector(
                onTap: onProfile,
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cell card
// ---------------------------------------------------------------------------

class _CellCard extends StatelessWidget {
  const _CellCard({required this.cell, this.delivery, this.onRemove});

  final int cell;
  final DeliveryModel? delivery;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final isEmpty = delivery == null;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isEmpty ? AppTheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isEmpty ? AppTheme.border : AppTheme.accent,
          width: isEmpty ? 1 : 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isEmpty
                  ? AppTheme.border
                  : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isEmpty
                  ? Icons.inbox_outlined
                  : Icons.mark_email_unread_outlined,
              size: 20,
              color: isEmpty ? AppTheme.subtle : AppTheme.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: isEmpty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cell $cell',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.subtle,
                        ),
                      ),
                      const Text(
                        'Empty',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.subtle,
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cell $cell  ·  ${delivery!.senderName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              delivery!.itemDescription,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.subtle,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            _formatDate(delivery!.addedAt),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.subtle,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          if (!isEmpty)
            IconButton(
              icon: const Icon(
                Icons.delete_outline,
                size: 20,
                color: Colors.red,
              ),
              onPressed: onRemove,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add delivery dialog
// ---------------------------------------------------------------------------

class _AddDeliveryDialog extends StatefulWidget {
  const _AddDeliveryDialog({required this.emptyCells});

  final List<int> emptyCells;

  @override
  State<_AddDeliveryDialog> createState() => _AddDeliveryDialogState();
}

class _AddDeliveryDialogState extends State<_AddDeliveryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _senderController = TextEditingController();
  final _itemController = TextEditingController();
  late int _selectedCell;

  @override
  void initState() {
    super.initState();
    _selectedCell = widget.emptyCells.first;
  }

  @override
  void dispose() {
    _senderController.dispose();
    _itemController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      DeliveryModel(
        cell: _selectedCell,
        senderName: _senderController.text.trim(),
        itemDescription: _itemController.text.trim(),
        addedAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add delivery'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _selectedCell,
              decoration: const InputDecoration(labelText: 'Cell'),
              items: widget.emptyCells
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text('Cell $c'),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedCell = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _senderController,
              decoration: const InputDecoration(labelText: 'Sender name'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _itemController,
              decoration: const InputDecoration(labelText: 'Item description'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}
