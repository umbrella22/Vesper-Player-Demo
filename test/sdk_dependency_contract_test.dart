import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test('Vesper resolves from pub.dev or one immutable upstream preview', () {
    const repo = 'https://github.com/umbrella22/Vesper.git';
    final manifest =
        loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
    final lock = loadYaml(File('pubspec.lock').readAsStringSync()) as YamlMap;
    final packages = lock['packages'] as YamlMap;
    final vesper = packages.keys
        .whereType<String>()
        .where((p) => p == 'vesper_player' || p.startsWith('vesper_player_'))
        .toSet();
    expect(
      vesper,
      containsAll([
        'vesper_player_macos',
        'vesper_player_desktop',
        'vesper_player_platform_interface',
      ]),
    );
    final overrides = manifest['dependency_overrides'] as YamlMap?;
    if (overrides != null) {
      // Never allow a candidate to silently mix in a hosted adapter, unrelated
      // overrides or a sibling checkout. All Dart APIs and native bridges match.
      expect(overrides.keys.toSet(), vesper);
    }
    final gitRefs = <String>{};
    for (final name in vesper) {
      final locked = packages[name] as YamlMap;
      final metadata = locked['description'] as YamlMap;
      if (overrides == null && locked['source'] == 'hosted') {
        expect(metadata['url'], 'https://pub.dev');
        continue;
      }
      if (overrides == null) expect(name, 'vesper_player_desktop');
      final descriptor =
          (overrides ?? manifest['dependencies'] as YamlMap)[name] as YamlMap;
      final git = descriptor['git'] as YamlMap;
      final revision = git['ref'] as String;
      expect(locked['source'], 'git', reason: name);
      expect(git, {'url': repo, 'ref': revision, 'path': 'lib/flutter/$name'});
      expect(revision, matches(RegExp(r'^[a-f0-9]{40}$')));
      expect(metadata['url'], repo);
      expect(metadata['path'], git['path']);
      expect(metadata['ref'], revision);
      expect(metadata['resolved-ref'], revision);
      gitRefs.add(revision);
    }
    expect(gitRefs.length, lessThanOrEqualTo(1));
  });
}
