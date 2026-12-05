import 'package:flutter/material.dart';

import '../../shared/widgets/placeholder_screen.dart';

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
    title: 'Projects',
    subtitle: 'Kanban boards, tasks and members',
    icon: Icons.view_kanban_outlined,
    phase: 'Phase 2',
    highlights: [
      'Plan work on a Kanban board with tasks and members',
      'Attach files and links through Google Drive',
      'Raise component requests straight from a project',
    ],
  );
}
