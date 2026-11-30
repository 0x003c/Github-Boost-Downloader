/// 清洗用户输入的文件名：去掉路径穿越与非法字符，限制长度。
String sanitizeFileName(String name) {
  final String cleaned = name
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') {
    return 'download-${DateTime.now().millisecondsSinceEpoch}.bin';
  }
  if (cleaned.length > 180) {
    return cleaned.substring(cleaned.length - 180);
  }
  return cleaned;
}

/// 是否为 Android 安装包（仅这些文件才展示「安装」入口）。
bool isApkFileName(String fileName) {
  final int dot = fileName.lastIndexOf('.');
  if (dot < 0) return false;
  return fileName.substring(dot + 1).toLowerCase() == 'apk';
}

/// 按扩展名推断 MIME 类型，供 SAF / MediaStore 与系统「打开方式」使用。
String mimeTypeForFileName(String fileName) {
  final int dot = fileName.lastIndexOf('.');
  final String ext = dot >= 0 ? fileName.substring(dot + 1).toLowerCase() : '';
  switch (ext) {
    case 'apk':
      return 'application/vnd.android.package-archive';
    case 'zip':
      return 'application/zip';
    case 'gz':
    case 'tgz':
      return 'application/gzip';
    case 'tar':
      return 'application/x-tar';
    case '7z':
      return 'application/x-7z-compressed';
    case 'txt':
    case 'md':
    case 'log':
      return 'text/plain';
    case 'json':
      return 'application/json';
    case 'xml':
      return 'application/xml';
    case 'html':
      return 'text/html';
    case 'png':
      return 'image/png';
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'webp':
      return 'image/webp';
    case 'gif':
      return 'image/gif';
    case 'svg':
      return 'image/svg+xml';
    case 'pdf':
      return 'application/pdf';
    case 'mp4':
      return 'video/mp4';
    case 'mp3':
      return 'audio/mpeg';
    case 'exe':
      return 'application/vnd.microsoft.portable-executable';
    case 'msi':
      return 'application/x-msi';
    case 'dmg':
      return 'application/x-apple-diskimage';
    case 'deb':
      return 'application/vnd.debian.binary-package';
    default:
      return 'application/octet-stream';
  }
}
