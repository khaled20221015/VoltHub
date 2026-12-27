import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/charger.dart';
import '../../theme/app_colors.dart';
import '../auth/widgets/status_banner.dart';
import 'widgets/request_row.dart';
import 'widgets/request_sheet.dart';

// The administrator's queue: every station a Station Owner submitted that is
// still waiting on a yes or a no. Oldest first — whoever waited longest is at
// the top.
class StationRequestsPage extends StatefulWidget {
  const StationRequestsPage({super.key});

  @override
  State<StationRequestsPage> createState() => _StationRequestsPageState();
}

class _StationRequestsPageState extends State<StationRequestsPage> {
  final _api = ApiClient.instance;

  List<Charger> _requests = const [];
  bool _loading = true;
  String? _error;
  String? _done;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final requests = await _api.pendingChargers();

      if (!mounted) return;

      setState(() {
        _requests = requests;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _open(Charger request) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => RequestSheet(
        request: request,
        onDecide: (approve) => _decide(request, approve),
      ),
    );
  }

  /// A yes or a no, never a reason. Turning one down asks once more first,
  /// because a decision cannot be changed afterwards.
  Future<void> _decide(Charger request, bool approve) async {
    Navigator.of(context).pop();

    if (!approve) {
      final sure = await _confirmTurnDown(request);

      // They backed out: nothing was decided.
      if (!sure || !mounted) return;
    }

    setState(() {
      _error = null;
      _done = null;
    });

    final failed = await _api.reviewCharger(
      id: request.id,
      approve: approve,
    );

    if (!mounted) return;

    if (failed != null) {
      setState(() => _error = failed);
      return;
    }

    setState(() {
      _done = approve
          ? '${request.name} is now on the map.'
          : '${request.name} was turned down.';
    });

    _load();
  }

  /// True only when the admin pressed "Turn it down".
  Future<bool> _confirmTurnDown(Charger request) async {
    final c = context.colors;

    final sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        title: const Text('Turn it down?'),
        content: Text('${request.name} will not go on the map, and this cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: c.danger),
            child: const Text('Turn it down'),
          ),
        ],
      ),
    );

    return sure ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: const Text('Station requests'),
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: c.outline)),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: c.primary,
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final c = context.colors;

    if (_loading) {
      return Center(child: CircularProgressIndicator(color: c.primary));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        if (_error != null) ...[
          StatusBanner(
            message: _error!,
            onDismiss: () => setState(() => _error = null),
          ),
          const SizedBox(height: 14),
        ],

        if (_done != null) ...[
          StatusBanner(
            message: _done!,
            tone: StatusTone.success,
            onDismiss: () => setState(() => _done = null),
          ),
          const SizedBox(height: 14),
        ],

        if (_requests.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 80),
            child: Column(
              children: [
                Icon(Icons.inbox_outlined, size: 38, color: c.muted),
                const SizedBox(height: 12),
                Text(
                  'Nothing waiting',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Every station that has been submitted is decided.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.45, color: c.muted),
                ),
              ],
            ),
          )
        else
          for (final request in _requests) ...[
            RequestRow(request: request, onTap: () => _open(request)),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
