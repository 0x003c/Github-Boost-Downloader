/// GitHub 加速镜像。
class Mirror {
  const Mirror({
    required this.id,
    required this.name,
    required this.prefix,
    this.builtIn = false,
    this.enabled = true,
    this.order = 0,
    this.latencyMs,
    this.available,
    this.supportsRange,
    this.lastProbeAt,
  });

  final String id;
  final String name;

  /// 例如 `https://ghfast.top/`，使用时与原始链接拼接。
  final String prefix;
  final bool builtIn;
  final bool enabled;
  final int order;
  final int? latencyMs;
  final bool? available;

  /// 探测到的 Range 分段能力，决定该镜像能否参与多线程下载。
  final bool? supportsRange;
  final DateTime? lastProbeAt;

  bool get isUsable => enabled && (available ?? true);

  Mirror copyWith({
    String? name,
    String? prefix,
    bool? enabled,
    int? order,
    int? latencyMs,
    bool? available,
    bool? supportsRange,
    DateTime? lastProbeAt,
    bool clearProbe = false,
  }) {
    return Mirror(
      id: id,
      name: name ?? this.name,
      prefix: prefix ?? this.prefix,
      builtIn: builtIn,
      enabled: enabled ?? this.enabled,
      order: order ?? this.order,
      latencyMs: clearProbe ? null : (latencyMs ?? this.latencyMs),
      available: clearProbe ? null : (available ?? this.available),
      supportsRange: clearProbe
          ? null
          : (supportsRange ?? this.supportsRange),
      lastProbeAt: clearProbe ? null : (lastProbeAt ?? this.lastProbeAt),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'prefix': prefix,
      'builtIn': builtIn,
      'enabled': enabled,
      'order': order,
      'latencyMs': latencyMs,
      'available': available,
      'supportsRange': supportsRange,
      'lastProbeAt': lastProbeAt?.toIso8601String(),
    };
  }

  factory Mirror.fromJson(Map<String, dynamic> json) {
    return Mirror(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      prefix: (json['prefix'] as String?) ?? '',
      builtIn: (json['builtIn'] as bool?) ?? false,
      enabled: (json['enabled'] as bool?) ?? true,
      order: (json['order'] as num?)?.toInt() ?? 0,
      latencyMs: (json['latencyMs'] as num?)?.toInt(),
      available: json['available'] as bool?,
      supportsRange: json['supportsRange'] as bool?,
      lastProbeAt: json['lastProbeAt'] is String
          ? DateTime.tryParse(json['lastProbeAt'] as String)
          : null,
    );
  }

  @override
  String toString() => 'Mirror($name, $prefix)';
}
