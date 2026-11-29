import 'package:material_ui/material_ui.dart';
import '../../models/lore_entry.dart';
import 'archive_hub_page.dart';
import 'artifacts_archive_page.dart';
import 'lore_division_page.dart';

class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({
    super.key,
    this.onShowLanding,
    this.initialDivision,
  });

  final VoidCallback? onShowLanding;
  final ArchiveDivision? initialDivision;

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  void _openDivision(ArchiveDivision division) {
    _navigatorKey.currentState?.push(_buildArchiveRoute(_pageFor(division)));
  }

  Widget _pageFor(ArchiveDivision division) => switch (division) {
    ArchiveDivision.artifacts => const ArtifactsArchivePage(),
    ArchiveDivision.realms ||
    ArchiveDivision.groupsOfInterest ||
    ArchiveDivision.entities => LoreDivisionPage(division: division),
  };

  PageRoute<void> _buildArchiveRoute(Widget page) {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 180),
      reverseTransitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        final incoming = CurvedAnimation(
          parent: animation,
          curve: const Interval(0.30, 1.0, curve: Curves.easeOutCubic),
        );
        final outgoing = Tween<double>(begin: 1.0, end: 0.0).animate(
          CurvedAnimation(
            parent: secondaryAnimation,
            curve: const Interval(0.0, 0.35, curve: Curves.easeIn),
          ),
        );
        return FadeTransition(
          opacity: incoming,
          child: FadeTransition(opacity: outgoing, child: child),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: _navigatorKey,
      onGenerateInitialRoutes: (_, _) => [
        _buildArchiveRoute(
          ArchiveHubPage(
            onShowLanding: widget.onShowLanding,
            onOpenDivision: _openDivision,
          ),
        ),
        if (widget.initialDivision != null)
          _buildArchiveRoute(_pageFor(widget.initialDivision!)),
      ],
    );
  }
}
