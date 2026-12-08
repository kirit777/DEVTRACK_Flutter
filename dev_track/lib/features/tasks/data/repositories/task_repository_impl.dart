import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/tasks/data/datasources/task_local_datasource.dart';
import 'package:dev_track/features/tasks/domain/entities/task_entity.dart';
import 'package:dev_track/features/tasks/domain/repositories/task_repository.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl({
    required TaskLocalDataSource localDataSource,
    required RemoteSyncDataSource remoteDataSource,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final TaskLocalDataSource _localDataSource;
  final RemoteSyncDataSource _remoteDataSource;

  @override
  Stream<List<TaskEntity>> watchProjectTasks(String projectId) {
    return _localDataSource.watchProjectTasks(projectId);
  }

  @override
  Future<String> createTask(TaskInput input) async {
    final id = await _localDataSource.createTask(input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
    return id;
  }

  @override
  Future<void> updateTask(String taskId, TaskInput input) async {
    await _localDataSource.updateTask(taskId, input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> updateTaskStatus(String taskId, TaskStatus status) async {
    await _localDataSource.updateTaskStatus(taskId, status);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> deleteTask(String taskId) async {
    await _localDataSource.deleteTask(taskId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }
}
