import 'package:flutter_test/flutter_test.dart';
import 'package:github_boost_downloader/core/utils/url_utils.dart';

void main() {
  group('GithubUrlParser.parse', () {
    test('release asset', () {
      final GithubLinkInfo? info = GithubUrlParser.parse(
        'https://github.com/octocat/repo/releases/download/v1.2.3/app.apk',
      );
      expect(info, isNotNull);
      expect(info!.kind, GithubLinkKind.releaseAsset);
      expect(info.owner, 'octocat');
      expect(info.repo, 'repo');
      expect(info.tag, 'v1.2.3');
      expect(info.fileName, 'app.apk');
      expect(info.isDownloadable, isTrue);
    });

    test('raw githubusercontent', () {
      final GithubLinkInfo? info = GithubUrlParser.parse(
        'https://raw.githubusercontent.com/a/b/main/path/file.txt',
      );
      expect(info!.kind, GithubLinkKind.raw);
      expect(info.branch, 'main');
      expect(info.filePath, 'path/file.txt');
      expect(info.isDownloadable, isTrue);
    });

    test('archive tag', () {
      final GithubLinkInfo? info = GithubUrlParser.parse(
        'https://github.com/a/b/archive/refs/tags/v2.0.0.zip',
      );
      expect(info!.kind, GithubLinkKind.archive);
      expect(info.tag, 'v2.0.0');
      expect(info.fileName, 'b-v2.0.0.zip');
    });

    test('blob converts to raw url', () {
      final GithubLinkInfo? info = GithubUrlParser.parse(
        'https://github.com/a/b/blob/main/README.md',
      );
      expect(info!.kind, GithubLinkKind.blob);
      expect(
        GithubUrlParser.toRawDownloadUrl(info),
        'https://raw.githubusercontent.com/a/b/main/README.md',
      );
    });

    test('repository page is not downloadable', () {
      final GithubLinkInfo? info = GithubUrlParser.parse(
        'https://github.com/flutter/flutter',
      );
      expect(info!.kind, GithubLinkKind.repository);
      expect(info.isDownloadable, isFalse);
    });

    test('invalid link returns null', () {
      expect(GithubUrlParser.parse('not a url'), isNull);
      expect(GithubUrlParser.parse('https://example.com/a/b'), isNull);
    });

    test('mirror prefix is applied once', () {
      const String url = 'https://github.com/a/b/releases/download/v1/x.zip';
      final String mirrored = GithubUrlParser.applyMirror(url, 'https://ghfast.top');
      expect(mirrored, 'https://ghfast.top/$url');
      expect(
        GithubUrlParser.applyMirror(mirrored, 'https://ghfast.top/'),
        mirrored,
      );
    });

    test('looksLikeGithub', () {
      expect(GithubUrlParser.looksLikeGithub('https://github.com/a/b'), isTrue);
      expect(
        GithubUrlParser.looksLikeGithub('raw.githubusercontent.com/a/b/c/d'),
        isTrue,
      );
      expect(GithubUrlParser.looksLikeGithub('https://gitlab.com/a/b'), isFalse);
    });
  });
}
