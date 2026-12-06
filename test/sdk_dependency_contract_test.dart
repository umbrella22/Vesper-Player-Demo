import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test('All Vesper packages resolve to one hosted pub.dev release', () {
    final manifest =
        loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
    final deps = manifest['dependencies'] as YamlMap;
    final lock = loadYaml(File('pubspec.lock').readAsStringSync()) as YamlMap;
    final packages = lock['packages'] as YamlMap;
    final version = deps['vesper_player'] as String;
    final vesper = packages.keys.whereType<String>().where(
      (p) => p == 'vesper_player' || p.startsWith('vesper_player_'),
    );
    const direct = {
      'vesper_player',
      'vesper_player_desktop',
      'vesper_player_ui',
      'vesper_player_macos',
      'vesper_player_external_playback',
      'vesper_player_remux_ffmpeg',
      'vesper_player_source_normalizer_ffmpeg',
    };
    expect(vesper.toSet(), {
      ...direct,
      'vesper_player_android',
      'vesper_player_ios',
      'vesper_player_platform_interface',
    });
    final overrides = manifest['dependency_overrides'] as YamlMap?;
    for (final name in vesper) {
      expect(overrides?.containsKey(name) ?? false, isFalse, reason: name);
      final locked = packages[name] as YamlMap;
      if (direct.contains(name) || deps.containsKey(name)) {
        expect(deps[name], version, reason: name);
      }
      expect(locked['version'], version, reason: name);
      expect(locked['source'], 'hosted', reason: name);
      final source = locked['description'] as YamlMap;
      expect(source['url'], 'https://pub.dev', reason: name);
      expect(source['name'], name);
      expect(
        source['sha256'],
        matches(RegExp(r'^[a-f0-9]{64}$')),
        reason: name,
      );
    }
  });
}
