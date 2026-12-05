import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test('Vesper uses pub.dev except for the tagged Linux/Windows plugin', () {
    final manifest =
        loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
    final deps = manifest['dependencies'] as YamlMap;
    final lock = loadYaml(File('pubspec.lock').readAsStringSync()) as YamlMap;
    final packages = lock['packages'] as YamlMap;
    final version = deps['vesper_player'] as String;
    final vesper = packages.keys.whereType<String>().where(
      (p) => p == 'vesper_player' || p.startsWith('vesper_player_'),
    );
    const desktop = 'vesper_player_desktop';
    const hosted = {
      'vesper_player',
      'vesper_player_android',
      'vesper_player_ios',
      'vesper_player_platform_interface',
      'vesper_player_ui',
      'vesper_player_macos',
      'vesper_player_external_playback',
      'vesper_player_remux_ffmpeg',
      'vesper_player_source_normalizer_ffmpeg',
    };
    expect(vesper.toSet(), {...hosted, desktop});
    final overrides = manifest['dependency_overrides'] as YamlMap?;
    for (final name in vesper) {
      expect(overrides?.containsKey(name) ?? false, isFalse, reason: name);
      final locked = packages[name] as YamlMap;
      final source = locked['description'] as YamlMap;
      expect(locked['version'], version, reason: name);
      if (name == desktop) {
        final spec = deps[name] as YamlMap;
        final git = spec['git'] as YamlMap;
        expect(git, {
          'url': 'https://github.com/umbrella22/Vesper.git',
          'ref': 'v$version',
          'path': 'lib/flutter/$desktop',
        });
        expect(locked['source'], 'git');
        expect(source, {
          ...git,
          'resolved-ref': matches(RegExp(r'^[a-f0-9]{40}$')),
        });
      } else {
        if (deps.containsKey(name)) expect(deps[name], version, reason: name);
        expect(locked['source'], 'hosted', reason: name);
        expect(source['url'], 'https://pub.dev', reason: name);
        expect(source['name'], name);
        expect(
          source['sha256'],
          matches(RegExp(r'^[a-f0-9]{64}$')),
          reason: name,
        );
      }
    }
  });
}
