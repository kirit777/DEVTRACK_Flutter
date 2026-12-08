import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/features/projects/domain/repositories/project_repository.dart';
import 'package:dev_track/features/reports/data/repositories/reports_repository.dart';
import 'package:dev_track/features/reports/domain/entities/reports_entities.dart';
import 'package:dev_track/services/backup_service.dart';

typedef ProjectNameLookup = Map<String, String>;
typedef CsvRow = List<String>;
typedef CsvTable = List<CsvRow>;

class ExportService {
  ExportService({
    required AppDatabase database,
    required BackupService backupService,
    required ProjectRepository projectRepository,
    required ReportsRepository reportsRepository,
  })  : _db = database,
        _backupService = backupService,
        _projectRepository = projectRepository,
        _reportsRepository = reportsRepository;

  final AppDatabase _db;
  final BackupService _backupService;
  final ProjectRepository _projectRepository;
  final ReportsRepository _reportsRepository;

  Future<File> exportWorkspaceJson({Directory? outputDirectory}) async {
    final payload = await _backupService.buildWorkspacePayload();
    final content = const JsonEncoder.withIndent('  ').convert(payload);
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return _writeTextFile(
      fileName: 'devtrack_workspace_$stamp.json',
      content: content,
      outputDirectory: outputDirectory,
    );
  }

  Future<File> exportProjectJson(
    String projectId, {
    Directory? outputDirectory,
  }) async {
    final projectRow = await (_db.select(_db.projects)
          ..where((t) => t.id.equals(projectId)))
        .getSingleOrNull();
    if (projectRow == null) {
      throw StateError('Project not found for export.');
    }

    final techs = await (_db.select(_db.projectTechnologies)
          ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false)))
        .get();
    final features = await (_db.select(_db.features)
          ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false)))
        .get();
    final bugs = await (_db.select(_db.bugs)
          ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false)))
        .get();
    final tasks = await (_db.select(_db.tasks)
          ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false)))
        .get();
    final notes = await (_db.select(_db.notes)
          ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false)))
        .get();
    final milestones = await (_db.select(_db.milestones)
          ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false)))
        .get();
    final logs = await (_db.select(_db.developerLogs)
          ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false)))
        .get();
    final releases = await (_db.select(_db.releases)
          ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false)))
        .get();
    final activities = await (_db.select(_db.activityHistory)
          ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false)))
        .get();

    final payload = <String, dynamic>{
      'appName': AppConstants.appName,
      'exportType': 'single_project',
      'exportedAt': DateTime.now().toIso8601String(),
      'project': projectRow.toJson(),
      'technologies': techs.map((e) => e.toJson()).toList(),
      'features': features.map((e) => e.toJson()).toList(),
      'bugs': bugs.map((e) => e.toJson()).toList(),
      'tasks': tasks.map((e) => e.toJson()).toList(),
      'notes': notes.map((e) => e.toJson()).toList(),
      'milestones': milestones.map((e) => e.toJson()).toList(),
      'developerLogs': logs.map((e) => e.toJson()).toList(),
      'releases': releases.map((e) => e.toJson()).toList(),
      'activityHistory': activities.map((e) => e.toJson()).toList(),
    };

    final slug = _slugify(projectRow.name);
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return _writeTextFile(
      fileName: 'devtrack_project_${slug}_$stamp.json',
      content: const JsonEncoder.withIndent('  ').convert(payload),
      outputDirectory: outputDirectory,
    );
  }

  Future<File> exportProjectsCsv({Directory? outputDirectory}) async {
    final projects =
        await _projectRepository.watchAllProjects(includeArchived: true).first;

    final CsvTable rows = [
      [
        'ID',
        'Name',
        'Platform',
        'Category',
        'Status',
        'Priority',
        'Progress %',
        'Completed Milestones',
        'Completed Features',
        'Remaining Tasks',
        'Open Bugs',
        'Languages',
        'Technologies',
        'GitHub URL',
        'Live URL',
        'Client',
        'Created At',
        'Updated At',
      ],
      ...projects.map((item) {
        final p = item.project;
        final m = item.metrics;
        return [
          p.id,
          p.name,
          p.platform.label,
          p.categoryName ?? '',
          p.status.label,
          p.priority.label,
          m.percentage.toStringAsFixed(1),
          '${m.completedMilestones}/${m.totalMilestones}',
          '${m.completedFeatures}/${m.totalFeatures}',
          '${m.remainingTasks}',
          '${m.openBugs}',
          p.languages.join('; '),
          p.technologies.map((t) => t.displayLabel).join('; '),
          p.githubUrl ?? '',
          p.liveUrl ?? '',
          p.clientName ?? '',
          p.createdAt.toIso8601String(),
          p.updatedAt.toIso8601String(),
        ];
      }),
    ];

    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return _writeTextFile(
      fileName: 'devtrack_projects_$stamp.csv',
      content: _encodeCsv(rows),
      outputDirectory: outputDirectory,
    );
  }

  Future<File> exportBugsCsv({
    String? projectId,
    Directory? outputDirectory,
  }) async {
    final projectNames = await _getProjectNames();
    final bugs = await (_db.select(_db.bugs)
          ..where((t) {
            final base = t.isDeleted.equals(false);
            return projectId == null ? base : base & t.projectId.equals(projectId);
          })
          ..orderBy([(t) => OrderingTerm.desc(t.reportedAt)]))
        .get();

    final CsvTable rows = [
      [
        'ID',
        'Project',
        'Title',
        'Severity',
        'Priority',
        'Status',
        'Affected Version',
        'Reopened Count',
        'Reported At',
        'Fixed At',
        'Verified At',
        'Resolution Notes',
      ],
      ...bugs.map(
        (b) => [
          b.id,
          projectNames[b.projectId] ?? 'Project',
          b.title,
          b.severity,
          b.priority,
          b.status,
          b.affectedVersion ?? '',
          '${b.reopenedCount}',
          b.reportedAt.toIso8601String(),
          b.fixedAt?.toIso8601String() ?? '',
          b.verifiedAt?.toIso8601String() ?? '',
          b.resolutionNotes ?? '',
        ],
      ),
    ];

    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return _writeTextFile(
      fileName: 'devtrack_bugs_$stamp.csv',
      content: _encodeCsv(rows),
      outputDirectory: outputDirectory,
    );
  }

  Future<File> exportTasksCsv({
    String? projectId,
    Directory? outputDirectory,
  }) async {
    final projectNames = await _getProjectNames();
    final tasks = await (_db.select(_db.tasks)
          ..where((t) {
            final base = t.isDeleted.equals(false);
            return projectId == null ? base : base & t.projectId.equals(projectId);
          })
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();

    final CsvTable rows = [
      [
        'ID',
        'Project',
        'Title',
        'Status',
        'Priority',
        'Due Date',
        'Completed At',
        'Estimated Minutes',
        'Actual Minutes',
        'Created At',
      ],
      ...tasks.map(
        (t) => [
          t.id,
          projectNames[t.projectId] ?? 'Project',
          t.title,
          t.status,
          t.priority,
          t.dueDate?.toIso8601String() ?? '',
          t.completedAt?.toIso8601String() ?? '',
          '${t.estimatedMinutes ?? ''}',
          '${t.actualMinutes ?? ''}',
          t.createdAt.toIso8601String(),
        ],
      ),
    ];

    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return _writeTextFile(
      fileName: 'devtrack_tasks_$stamp.csv',
      content: _encodeCsv(rows),
      outputDirectory: outputDirectory,
    );
  }

  Future<File> exportDeveloperLogsCsv({
    String? projectId,
    Directory? outputDirectory,
  }) async {
    final projectNames = await _getProjectNames();
    final logs = await (_db.select(_db.developerLogs)
          ..where((t) {
            final base = t.isDeleted.equals(false);
            return projectId == null ? base : base & t.projectId.equals(projectId);
          })
          ..orderBy([(t) => OrderingTerm.desc(t.logDate)]))
        .get();

    final CsvTable rows = [
      [
        'ID',
        'Project',
        'Log Date',
        'Work Summary',
        'Completed Work',
        'Problems Encountered',
        'Pending Work',
        'Time Spent (Minutes)',
        'Additional Notes',
      ],
      ...logs.map(
        (l) => [
          l.id,
          projectNames[l.projectId] ?? 'Project',
          l.logDate.toIso8601String(),
          l.workSummary,
          l.completedWork,
          l.problemsEncountered,
          l.pendingWork,
          '${l.timeSpentMinutes}',
          l.additionalNotes ?? '',
        ],
      ),
    ];

    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return _writeTextFile(
      fileName: 'devtrack_developer_logs_$stamp.csv',
      content: _encodeCsv(rows),
      outputDirectory: outputDirectory,
    );
  }

  Future<Uint8List> generateWorkspaceReportPdf({String? projectId}) async {
    final report = await _reportsRepository.generateReport(
      projectId: projectId,
      dateRange: ReportDateRange.allTime,
    );
    final allProjects =
        await _projectRepository.watchAllProjects(includeArchived: true).first;
    final scopedProjects = projectId == null
        ? allProjects
        : allProjects.where((p) => p.project.id == projectId).toList();

    final pdf = pw.Document(
      title: 'DevTrack Workspace Report',
      author: AppConstants.appName,
    );

    final generatedStr =
        DateFormat('MMMM d, yyyy | HH:mm').format(DateTime.now());

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.8),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'DevTrack Engineering Report',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey800,
                ),
              ),
              pw.Text(
                generatedStr,
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 12),
          pw.Text(
            scopedProjects.length == 1
                ? 'Project Dossier: ${scopedProjects.first.project.name}'
                : 'Workspace Executive Summary',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blueGrey900,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Generated offline from local SQLite workspace records.',
            style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 18),

          _buildSectionTitle('1. Workspace Key Metrics'),
          pw.SizedBox(height: 8),
          _buildPdfTable(
            headers: const ['Category', 'Metric', 'Value'],
            rows: [
              [
                'Projects',
                'Total / Active / Completed',
                '${report.projectAnalytics.totalProjects} / ${report.projectAnalytics.activeProjects} / ${report.projectAnalytics.completedProjects}',
              ],
              [
                'Projects',
                'Average Completion Progress',
                AppFormatUtils.formatPercentage(
                  report.projectAnalytics.averageProgressPercentage,
                ),
              ],
              [
                'Features',
                'Completed / Total',
                '${report.featureAnalytics.completedFeatures} / ${report.featureAnalytics.totalFeatures}',
              ],
              [
                'Bugs',
                'Open / Fixed / Reopened',
                '${report.bugAnalytics.openBugs} / ${report.bugAnalytics.fixedBugs} / ${report.bugAnalytics.reopenedBugs}',
              ],
              [
                'Bugs',
                'Average Resolution Time',
                report.bugAnalytics.formattedAverageResolutionTime,
              ],
              [
                'Time Logged',
                'Total Recorded Development Effort',
                AppFormatUtils.formatDurationMinutes(
                  report.developmentAnalytics.totalLoggedMinutes,
                ),
              ],
            ],
          ),
          pw.SizedBox(height: 20),

          _buildSectionTitle('2. Project Portfolio Breakdown'),
          pw.SizedBox(height: 8),
          if (scopedProjects.isEmpty)
            pw.Text(
              'No projects available in selected scope.',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
            )
          else
            _buildPdfTable(
              headers: const [
                'Project',
                'Platform',
                'Status',
                'Progress',
                'Features',
                'Open Bugs',
                'Tasks Left',
              ],
              rows: scopedProjects
                  .map(
                    (item) => [
                      item.project.name,
                      item.project.platform.label,
                      item.project.status.label,
                      AppFormatUtils.formatPercentage(item.metrics.percentage),
                      '${item.metrics.completedFeatures}/${item.metrics.totalFeatures}',
                      '${item.metrics.openBugs}',
                      '${item.metrics.remainingTasks}',
                    ],
                  )
                  .toList(),
            ),

          if (scopedProjects.length == 1) ...[
            pw.SizedBox(height: 20),
            _buildSectionTitle('3. Technical Stack & Description'),
            pw.SizedBox(height: 6),
            pw.Text(
              scopedProjects.first.project.description.isNotEmpty
                  ? scopedProjects.first.project.description
                  : 'No description recorded.',
              style: const pw.TextStyle(fontSize: 11),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              'Stack: ${scopedProjects.first.project.combinedStackLabels.isEmpty ? 'Not specified' : scopedProjects.first.project.combinedStackLabels.join(', ')}',
              style: pw.TextStyle(
                fontSize: 10.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blueGrey800,
              ),
            ),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildSectionTitle(String title) {
    return pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 14,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.blue800,
      ),
    );
  }

  pw.Widget _buildPdfTable({
    required CsvRow headers,
    required CsvTable rows,
  }) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.7),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.blueGrey50),
          children: headers
              .map(
                (h) => pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    h,
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blueGrey900,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        for (final row in rows)
          pw.TableRow(
            children: row
                .map(
                  (cell) => pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text(
                      cell,
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }

  String _encodeCsv(CsvTable rows) {
    return rows.map((row) => row.map(_escapeCsvField).join(',')).join('\n');
  }

  String _escapeCsvField(String raw) {
    final needsQuotes = raw.contains(',') ||
        raw.contains('"') ||
        raw.contains('\n') ||
        raw.contains('\r');
    if (!needsQuotes) return raw;
    final escaped = raw.replaceAll('"', '""');
    return '"$escaped"';
  }

  Future<ProjectNameLookup> _getProjectNames() async {
    final rows = await _db.select(_db.projects).get();
    return {for (final p in rows) p.id: p.name};
  }

  Future<File> _writeTextFile({
    required String fileName,
    required String content,
    Directory? outputDirectory,
  }) async {
    final dir = outputDirectory ?? await _resolveExportsDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(content, flush: true);
    return file;
  }

  Future<Directory> _resolveExportsDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'devtrack_exports'));
  }

  String _slugify(String input) {
    final clean = input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return clean.isEmpty ? 'project' : clean;
  }
}
