import 'package:flutter/material.dart';
import 'package:task_flow/config/router/app_router.dart';

class AppRouteParser extends RouteInformationParser<AppLink> {
  @override
  Future<AppLink> parseRouteInformation(RouteInformation routeInformation) async =>
      AppLink.fromLocation(routeInformation.uri.toString());

  @override
  RouteInformation? restoreRouteInformation(AppLink configuration) =>
      RouteInformation(uri: Uri.parse(configuration.toLocation()));
}
