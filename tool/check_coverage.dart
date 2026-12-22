// Fails if line coverage is below a threshold or a source file has no tests.
//
// Usage: dart run tool/check_coverage.dart [minimum percent]
import 'dart:io';

/// Only wires the app together; the integration test covers the same path.
const _exempt = {'lib/main.dart'};

/// Declarations only, with no lines that can run.
final _hasCode = RegExp(r'=>|\{\s*(return|final|if|for)|\bnew\(|\bconst new');

void main(List<String> args) {
  final minimum = double.parse(args.firstOrNull ?? '90');
  final report = File('coverage/lcov.info');
  if (!report.existsSync()) {
    stderr.writeln('No coverage report. Run: flutter test --coverage');
    exit(1);
  }

  final covered = <String>{};
  var found = 0;
  var hit = 0;
  for (final line in report.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      covered.add(line.substring(3).replaceAll(r'\', '/'));
    } else if (line.startsWith('LF:')) {
      found += int.parse(line.substring(3));
    } else if (line.startsWith('LH:')) {
      hit += int.parse(line.substring(3));
    }
  }

  // lcov leaves out files that no test loads, which would hide them.
  final untested = [
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File && file.path.endsWith('.dart'))
        if (file.path.replaceAll(r'\', '/') case final path
            when !covered.contains(path) &&
                !_exempt.contains(path) &&
                _hasCode.hasMatch(file.readAsStringSync()))
          path,
  ];

  final percent = found == 0 ? 0 : hit * 100 / found;
  stdout.writeln(
    'Coverage: ${percent.toStringAsFixed(1)}% ($hit of $found lines, '
    'minimum $minimum%)',
  );
  if (untested.isNotEmpty) {
    stderr.writeln('Files no test loads:\n  ${untested.join('\n  ')}');
  }
  if (percent < minimum || untested.isNotEmpty) exit(1);
}
