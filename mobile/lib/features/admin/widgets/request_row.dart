import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../core/charger.dart';

// One station waiting in the queue: its name, who submitted it, when, and how
// many bays it has. Tapping it opens the whole submission in a sheet.
//
// Used by: StationRequestsPage.
class RequestRow extends StatelessWidget {
  const RequestRow({super.key, required this.request, required this.onTap});

  final Charger request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.outline),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: c.primary.withValues(alpha: 0.12),
                ),
                child: Icon(
                  request.isHome ? Icons.home_rounded : Icons.ev_station_rounded,
                  size: 22,
                  color: c.primary,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      request.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${request.isHome ? "Home" : "Station"} · '
                      '${request.ownerName.isEmpty ? "Unknown owner" : request.ownerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: c.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: c.primary.withValues(alpha: 0.13),
                ),
                child: Text(
                  'Pending',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: c.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
