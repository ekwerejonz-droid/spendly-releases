import 'package:flutter/material.dart';

/// Maps an announcement `type` string to a Material [IconData] and color.
///
/// Supported types: 'feature', 'bugfix', 'announcement'.
/// Unknown types fall back to [Icons.notifications_rounded] with neutral color.
(IconData, Color) announcementIconData(String type) {
  switch (type) {
    case 'feature':
      return (Icons.auto_awesome_rounded, Colors.purple);
    case 'bugfix':
      return (Icons.build_rounded, Colors.amber);
    case 'announcement':
      return (Icons.campaign_rounded, Colors.teal);
    default:
      return (Icons.notifications_rounded, Colors.grey);
  }
}

/// Returns the [IconData] for an announcement [type].
///
/// Unknown values fall back to [Icons.notifications_rounded] so a bad value
/// in the DB never causes a visible error.
IconData announcementIcon(String type) {
  return announcementIconData(type).$1;
}

/// Returns the accent color for an announcement [type].
///
/// - feature: purple
/// - bugfix: amber
/// - announcement: teal
///
/// Unknown values fall back to [Colors.grey].
Color announcementIconColor(String type) {
  return announcementIconData(type).$2;
}
