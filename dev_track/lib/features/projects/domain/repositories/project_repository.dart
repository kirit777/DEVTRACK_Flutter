import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

abstract class ProjectRepository {
  Stream<List<ProjectWithStats>> watchAllProjects({bool includeArchived = true});
  Stream<ProjectWithStats?> watchProjectById(String projectId);
  Future<ProjectEntity?> getProjectById(String projectId);
  Future<List<ProjectCategoryEntity>> getCategories();
  Stream<List<ActivityItemEntity>> watchProjectActivity(
    String projectId, {
    int limit = 50,
  });

  Future<String> createProject(ProjectInput input);
  Future<void> updateProject(String projectId, ProjectInput input);
  Future<void> archiveProject(String projectId);
  Future<void> unarchiveProject(String projectId);
  Future<void> deleteProject(String projectId);
}
