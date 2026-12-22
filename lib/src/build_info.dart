/// Facts about this build, set by CI through `--dart-define`.
class BuildInfo {
  // All required: with defaults, the linter calls the lookups in [current]
  // redundant and `dart fix` deletes them.
  const new({
    required this.channel,
    required this.version,
    required this.branch,
    required this.commit,
  });

  /// The values this app was compiled with.
  static const current = BuildInfo(
    channel: String.fromEnvironment('GRADOKU_CHANNEL'),
    version: String.fromEnvironment(
      'GRADOKU_VERSION',
      defaultValue: 'local build',
    ),
    branch: String.fromEnvironment('GIT_BRANCH'),
    commit: String.fromEnvironment('GIT_SHA'),
  );

  final String channel;
  final String version;
  final String branch;
  final String commit;

  /// Whether this is a test build from a feature branch.
  bool get isDev => channel == 'dev';
}
