abstract final class AppInfo {
  /// Keep in step with `version:` in pubspec.yaml.
  static const version = '1.0.0';

  static const storeUrl =
      'https://play.google.com/store/apps/details?id=com.bugbd.amarislam.amarislam';

  /// Where "report a content issue" mail goes. Empty until the owner names an
  /// address; the draft then opens with no recipient.
  static const contentReportEmail = '';

  /// Placeholder until the owner publishes a real policy.
  static const privacyPolicyUrl = 'https://yourwebsite.com/privacy-policy';
}
