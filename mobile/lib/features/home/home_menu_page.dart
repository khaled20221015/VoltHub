import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../theme/app_colors.dart';
import '../../widgets/volt_mark.dart';
import '../auth/widgets/auth_sheet.dart';
import '../auth/widgets/field_lines_painter.dart';

class HomeMenuItem {
  const HomeMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class HomeMenuPage extends StatelessWidget {
  const HomeMenuPage({
    super.key,
    required this.items,
    this.sectionLabel = 'Manage',
  });

  final List<HomeMenuItem> items;
  final String sectionLabel;

  Future<void> _signOut(BuildContext context) async {
    await ApiClient.instance.logout();
    if (!context.mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final user = ApiClient.instance.session?.user;

    final name = user?.fullName.isNotEmpty == true
        ? user!.fullName
        : (user?.userName.isNotEmpty == true ? user!.userName : 'there');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(

        backgroundColor: c.brandTop,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final headerHeight =
                (constraints.maxHeight * 0.26).clamp(170.0, 220.0);

            return SingleChildScrollView(
              child: Column(
                children: [
                  _Header(
                    height: headerHeight,
                    name: name,
                    onSignOut: () => _signOut(context),
                  ),
                  AuthSheet(
                    minHeight: constraints.maxHeight - headerHeight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SectionLabel(sectionLabel),
                        const SizedBox(height: 14),
                        for (var i = 0; i < items.length; i++) ...[
                          _Row(item: items[i]),
                          if (i < items.length - 1) const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Header
// -----------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({
    required this.height,
    required this.name,
    required this.onSignOut,
  });

  final double height;
  final String name;
  final VoidCallback onSignOut;

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.brandTop, c.brandBottom],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: CustomPaint(
                painter: FieldLinesPainter(
                  color: c.primary.withValues(alpha: 1),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 8, 34),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        VoltMark(size: 26, color: c.primary),
                        const SizedBox(width: 9),
                        Text(
                          'VoltHub',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: onSignOut,
                          icon: const Icon(Icons.logout_rounded, size: 20),
                          color: Colors.white.withValues(alpha: 0.75),
                          tooltip: 'Sign out',
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      '$_greeting,',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 26,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Rows
// -----------------------------------------------------------------------------

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.3,
        color: c.muted,
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.item});

  final HomeMenuItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(15),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: item.onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: c.outline),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      c.primary.withValues(alpha: 0.20),
                      c.primary.withValues(alpha: 0.09),
                    ],
                  ),
                ),
                child: Icon(item.icon, size: 28, color: c.primary),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.15,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: c.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, size: 22, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }
}
