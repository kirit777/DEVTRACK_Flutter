enum FeatureStatus {
  upcoming('upcoming', 'Upcoming'),
  inProgress('in_progress', 'In Progress'),
  completed('completed', 'Completed'),
  cancelled('cancelled', 'Cancelled');

  const FeatureStatus(this.value, this.label);
  final String value;
  final String label;

  static FeatureStatus fromValue(String value) {
    return FeatureStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => FeatureStatus.upcoming,
    );
  }
}

enum BugStatus {
  open('open', 'Open'),
  inProgress('in_progress', 'In Progress'),
  fixed('fixed', 'Fixed'),
  verified('verified', 'Verified'),
  reopened('reopened', 'Reopened'),
  archived('archived', 'Archived');

  const BugStatus(this.value, this.label);
  final String value;
  final String label;

  bool get isResolved => this == BugStatus.fixed || this == BugStatus.verified;

  static BugStatus fromValue(String value) {
    return BugStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => BugStatus.open,
    );
  }
}

enum BugSeverity {
  critical('critical', 'Critical', 4),
  high('high', 'High', 3),
  medium('medium', 'Medium', 2),
  low('low', 'Low', 1);

  const BugSeverity(this.value, this.label, this.rank);
  final String value;
  final String label;
  final int rank;

  static BugSeverity fromValue(String value) {
    return BugSeverity.values.firstWhere(
      (e) => e.value == value,
      orElse: () => BugSeverity.medium,
    );
  }
}

enum BugPriority {
  urgent('urgent', 'Urgent', 4),
  high('high', 'High', 3),
  normal('normal', 'Normal', 2),
  low('low', 'Low', 1);

  const BugPriority(this.value, this.label, this.rank);
  final String value;
  final String label;
  final int rank;

  static BugPriority fromValue(String value) {
    return BugPriority.values.firstWhere(
      (e) => e.value == value,
      orElse: () => BugPriority.normal,
    );
  }
}

enum TaskStatus {
  todo('todo', 'To Do'),
  inProgress('in_progress', 'In Progress'),
  completed('completed', 'Completed'),
  cancelled('cancelled', 'Cancelled');

  const TaskStatus(this.value, this.label);
  final String value;
  final String label;

  static TaskStatus fromValue(String value) {
    return TaskStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TaskStatus.todo,
    );
  }
}

enum MilestoneStatus {
  planned('planned', 'Planned'),
  inProgress('in_progress', 'In Progress'),
  completed('completed', 'Completed'),
  delayed('delayed', 'Delayed');

  const MilestoneStatus(this.value, this.label);
  final String value;
  final String label;

  static MilestoneStatus fromValue(String value) {
    return MilestoneStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => MilestoneStatus.planned,
    );
  }
}

enum ReleaseStatus {
  draft('draft', 'Draft'),
  beta('beta', 'Beta'),
  released('released', 'Released'),
  deprecated('deprecated', 'Deprecated');

  const ReleaseStatus(this.value, this.label);
  final String value;
  final String label;

  static ReleaseStatus fromValue(String value) {
    return ReleaseStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ReleaseStatus.draft,
    );
  }
}

enum NoteCategory {
  general('general', 'General Notes'),
  technical('technical', 'Technical Notes'),
  apiDocs('api_docs', 'API Documentation'),
  codeSnippets('code_snippets', 'Code Snippets'),
  decisions('decisions', 'Important Decisions'),
  meeting('meeting', 'Meeting Notes'),
  ideas('ideas', 'Ideas'),
  troubleshooting('troubleshooting', 'Troubleshooting');

  const NoteCategory(this.value, this.label);
  final String value;
  final String label;

  static NoteCategory fromValue(String value) {
    return NoteCategory.values.firstWhere(
      (e) => e.value == value,
      orElse: () => NoteCategory.general,
    );
  }
}

enum ActivityType {
  projectCreated('project_created', 'Project Created'),
  projectUpdated('project_updated', 'Project Updated'),
  featureAdded('feature_added', 'Feature Added'),
  featureCompleted('feature_completed', 'Feature Completed'),
  bugReported('bug_reported', 'Bug Reported'),
  bugFixed('bug_fixed', 'Bug Fixed'),
  bugReopened('bug_reopened', 'Bug Reopened'),
  taskCompleted('task_completed', 'Task Completed'),
  noteAdded('note_added', 'Note Added'),
  milestoneCompleted('milestone_completed', 'Milestone Completed'),
  releaseCreated('release_created', 'Release Created'),
  logAdded('log_added', 'Developer Log Added');

  const ActivityType(this.value, this.label);
  final String value;
  final String label;

  static ActivityType fromValue(String value) {
    return ActivityType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ActivityType.projectUpdated,
    );
  }
}
