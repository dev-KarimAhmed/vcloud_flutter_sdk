import 'package:dio/dio.dart';

import '../models/v4_models.dart';
import 'base_resource.dart';

/// VCloud v4 resource for project branding.
class Branding extends BaseResource {
  /// Creates a branding resource.
  const Branding(super.client);

  /// Creates branding for a project.
  Future<BrandingResponse> create(BrandingParams params) => client.postForm(
        'branding',
        _formData(params),
        decoder: (data) =>
            BrandingResponse.fromJson(data as Map<String, dynamic>),
      );

  /// Updates branding for a project.
  Future<BrandingResponse> update(BrandingParams params) => client.patchForm(
        'branding',
        _formData(params),
        decoder: (data) =>
            BrandingResponse.fromJson(data as Map<String, dynamic>),
      );

  FormData _formData(BrandingParams params) => FormData.fromMap({
        'project_id': params.projectId,
        if (params.favIcon != null) 'fav_icon': params.favIcon,
        if (params.logo != null) 'logo': params.logo,
        if (params.darkLogo != null) 'dark_logo': params.darkLogo,
        if (params.mobileLogo != null) 'mobile_logo': params.mobileLogo,
        if (params.mobileDarkLogo != null)
          'mobile_dark_logo': params.mobileDarkLogo,
      });
}
