import 'package:dev_track/features/dashboard/domain/entities/dashboard_entities.dart';

abstract class DashboardRepository {
  Stream<DashboardData> watchDashboardData();
}
