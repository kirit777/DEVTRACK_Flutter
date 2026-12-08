enum ProjectPlatform {
  ios('ios', 'iOS'),
  android('android', 'Android'),
  flutter('flutter', 'Flutter'),
  web('web', 'Web'),
  backend('backend', 'Backend'),
  desktop('desktop', 'Desktop'),
  gameDevelopment('game_development', 'Game Development'),
  other('other', 'Other');

  const ProjectPlatform(this.value, this.label);
  final String value;
  final String label;

  static ProjectPlatform fromValue(String value) {
    return ProjectPlatform.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ProjectPlatform.other,
    );
  }
}

enum ProjectStatus {
  planning('planning', 'Planning'),
  inProgress('in_progress', 'In Progress'),
  onHold('on_hold', 'On Hold'),
  completed('completed', 'Completed'),
  archived('archived', 'Archived');

  const ProjectStatus(this.value, this.label);
  final String value;
  final String label;

  static ProjectStatus fromValue(String value) {
    return ProjectStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ProjectStatus.planning,
    );
  }
}

enum ProjectPriority {
  low('low', 'Low', 1),
  normal('normal', 'Normal', 2),
  high('high', 'High', 3),
  critical('critical', 'Critical', 4);

  const ProjectPriority(this.value, this.label, this.weight);
  final String value;
  final String label;
  final int weight;

  static ProjectPriority fromValue(String value) {
    return ProjectPriority.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ProjectPriority.normal,
    );
  }
}

enum ProgressStrategy {
  weighted('weighted', 'Weighted (Milestones, Features, Tasks)'),
  milestonesOnly('milestones_only', 'Milestones Only'),
  featuresAndTasks('features_and_tasks', 'Features & Tasks'),
  manual('manual', 'Manual Override');

  const ProgressStrategy(this.value, this.label);
  final String value;
  final String label;

  static ProgressStrategy fromValue(String value) {
    return ProgressStrategy.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ProgressStrategy.weighted,
    );
  }
}
