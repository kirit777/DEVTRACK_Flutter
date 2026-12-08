import 'package:dev_track/features/tasks/domain/entities/task_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

abstract class TaskRepository {
  Stream<List<TaskEntity>> watchProjectTasks(String projectId);
  Future<String> createTask(TaskInput input);
  Future<void> updateTask(String taskId, TaskInput input);
  Future<void> updateTaskStatus(String taskId, TaskStatus status);
  Future<void> deleteTask(String taskId);
}
