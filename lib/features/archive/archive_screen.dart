import 'package:material_ui/material_ui.dart';
import '../../models/lore_entry.dart';
import '../../widgets/codex_components.dart';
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

  PageRoute<void> _buildArchiveRoute(Widget page) => buildCodexSlideRoute(page);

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
