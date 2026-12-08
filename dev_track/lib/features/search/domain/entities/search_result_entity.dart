import 'package:flutter/foundation.dart';

enum SearchResultCategory {
  all('All'),
  projects('Projects'),
  features('Features'),
  bugs('Bugs'),
  tasks('Tasks'),
  notes('Notes'),
  developerLogs('Dev Logs'),
  releases('Releases');

  const SearchResultCategory(this.label);
  final String label;
}

@immutable
class GlobalSearchResult {
  const GlobalSearchResult({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.projectId,
    required this.projectName,
    required this.routePath,
    required this.timestamp,
  });

  final String id;
  final SearchResultCategory category;
  final String title;
  final String subtitle;
  final String projectId;
  final String projectName;
  final String routePath;
  final DateTime timestamp;
}
