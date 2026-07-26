import '../models/v4_models.dart';
import 'base_resource.dart';

/// VCloud v4 resource for project provisioning and configuration.
class Projects extends BaseResource {
  /// Creates a projects resource.
  const Projects(super.client);

  /// Creates a project.
  Future<Map<String, dynamic>> create(CreateProjectParams params) =>
      client.post(
        'projects/create_project',
        params.toJson(),
        decoder: _map,
      );

  /// Gets a project by ID.
  Future<Map<String, dynamic>> get(String projectId) => client.get(
        'projects/get_project',
        params: {'project_id': projectId},
        decoder: _map,
      );

  /// Gets all projects visible to the authenticated organization.
  ///
  /// [organizationId] optionally filters the results to one organization.
  Future<Map<String, dynamic>> getAll({String? organizationId}) => client.get(
        'projects/get_projects',
        params: {'organization_id': organizationId},
        decoder: _map,
      );

  /// Updates a project using the documented project configuration payload.
  Future<Map<String, dynamic>> update(
    String projectId,
    Map<String, dynamic> params,
  ) =>
      client.put('projects/update_project/$projectId', params, decoder: _map);

  /// Updates a project's active status.
  Future<Map<String, dynamic>> updateStatus(
    String projectId,
    ProjectStatus status,
  ) =>
      client.put(
        'projects/update_project_status',
        {'status': status.name},
        params: {'project_id': projectId},
        decoder: _map,
      );

  static Map<String, dynamic> _map(Object? data) =>
      Map<String, dynamic>.from(data as Map);
}
