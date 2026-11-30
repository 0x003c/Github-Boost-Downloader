/// 内置浏览器做 DNS 优选时需要预先解析/探测的 GitHub 相关域名。
class GithubHosts {
  GithubHosts._();

  static const List<String> all = <String>[
    'github.com',
    'api.github.com',
    'codeload.github.com',
    'raw.githubusercontent.com',
    'objects.githubusercontent.com',
    'release-assets.githubusercontent.com',
    'gist.githubusercontent.com',
    'github.githubassets.com',
    'avatars.githubusercontent.com',
    'user-images.githubusercontent.com',
    'private-user-images.githubusercontent.com',
  ];
}
