import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/projects/data/datasources/project_local_datasource.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/features/projects/domain/repositories/project_repository.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

class ProjectRepositoryImpl implements ProjectRepository {
  ProjectRepositoryImpl({
    required ProjectLocalDataSource localDataSource,
    required RemoteSyncDataSource remoteDataSource,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final ProjectLocalDataSource _localDataSource;
  final RemoteSyncDataSource _remoteDataSource;

  @override
  Stream<List<ProjectWithStats>> watchAllProjects({bool includeArchived = true}) {
    return _localDataSource.watchAllProjects(includeArchived: includeArchived);
  }

  @override
  Stream<ProjectWithStats?> watchProjectById(String projectId) {
    return _localDataSource.watchProjectById(projectId);
  }

  @override
  Future<ProjectEntity?> getProjectById(String projectId) {
    return _localDataSource.getProjectById(projectId);
  }

  @override
  Future<List<ProjectCategoryEntity>> getCategories() {
    return _localDataSource.getCategories();
  }

  @override
  Stream<List<ActivityItemEntity>> watchProjectActivity(
    String projectId, {
    int limit = 50,
  }) {
    return _localDataSource.watchProjectActivity(projectId, limit: limit);
  }

  @override
  Future<String> createProject(ProjectInput input) async {
    final id = await _localDataSource.createProject(input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
    return id;
  }

  @override
  Future<void> updateProject(String projectId, ProjectInput input) async {
    await _localDataSource.updateProject(projectId, input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> archiveProject(String projectId) async {
    await _localDataSource.archiveProject(projectId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> unarchiveProject(String projectId) async {
    await _localDataSource.unarchiveProject(projectId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> deleteProject(String projectId) async {
    await _localDataSource.deleteProject(projectId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }
}
