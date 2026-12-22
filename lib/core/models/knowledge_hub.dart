import 'package:flutter/material.dart';

enum HubMediaType {
  project('project', 'Project', Icons.rocket_launch_rounded, Color(0xFF6366F1)),
  book('book', 'Book', Icons.menu_book_rounded, Color(0xFFF59E0B)),
  video('video', 'Video', Icons.play_circle_fill_rounded, Color(0xFFEF4444)),
  reel('reel', 'Reel', Icons.movie_filter_rounded, Color(0xFFEC4899)),
  article('article', 'Article', Icons.article_rounded, Color(0xFF0EA5E9)),
  tool('tool', 'Tool', Icons.build_circle_rounded, Color(0xFF10B981)),
  bucket('bucket', 'Bucket List', Icons.explore_outlined, Color(0xFFF59E0B)),
  watchlist('watchlist', 'Watchlist', Icons.movie_outlined, Color(0xFF8B5CF6));

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const HubMediaType(this.value, this.label, this.icon, this.color);

  static HubMediaType fromString(String? raw) {
    return HubMediaType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => HubMediaType.article,
    );
  }
}

enum HubZone {
  inbox('inbox', '00 Inbox'),
  active('active', '01 Active'),
  waitingRoom('waiting_room', '02 Waiting'),
  vault('vault', '03 Vault'),
  archive('archive', '04 Archive');

  final String value;
  final String label;

  const HubZone(this.value, this.label);

  static HubZone fromString(String? raw) {
    return HubZone.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => HubZone.inbox,
    );
  }
}

enum HubEnergyMode {
  deepFocus('deep_focus', 'Deep Focus'),
  lightRecharge('light_recharge', 'Light / Recharge');

  final String value;
  final String label;

  const HubEnergyMode(this.value, this.label);

  static HubEnergyMode? fromString(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final mode in HubEnergyMode.values) {
      if (mode.value == raw) return mode;
    }
    return null;
  }
}

class HubSeason {
  final String id;
  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final String mainFocus;
  final String sideActivity;
  final String status; // 'active' | 'archived'
  final DateTime createdAt;

  HubSeason({
    required this.id,
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.mainFocus,
    required this.sideActivity,
    this.status = 'active',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isActive => status == 'active';

  int get totalDays => endDate.difference(startDate).inDays.clamp(1, 365);

  int get daysRemaining {
    final diff = endDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  HubSeason copyWith({
    String? id,
    String? title,
    DateTime? startDate,
    DateTime? endDate,
    String? mainFocus,
    String? sideActivity,
    String? status,
    DateTime? createdAt,
  }) {
    return HubSeason(
      id: id ?? this.id,
      title: title ?? this.title,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      mainFocus: mainFocus ?? this.mainFocus,
      sideActivity: sideActivity ?? this.sideActivity,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'main_focus': mainFocus,
      'side_activity': sideActivity,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory HubSeason.fromMap(Map<String, dynamic> map) {
    return HubSeason(
      id: map['id'] as String,
      title: map['title'] as String,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: DateTime.parse(map['end_date'] as String),
      mainFocus: (map['main_focus'] as String?) ?? '',
      sideActivity: (map['side_activity'] as String?) ?? '',
      status: (map['status'] as String?) ?? 'active',
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class HubTopicCategory {
  final String id;
  final String name;
  final int color;
  final int position;
  final DateTime createdAt;

  HubTopicCategory({
    required this.id,
    required this.name,
    this.color = 0xFF6366F1,
    this.position = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'position': position,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory HubTopicCategory.fromMap(Map<String, dynamic> map) {
    return HubTopicCategory(
      id: map['id'] as String,
      name: map['name'] as String,
      color: (map['color'] as int?) ?? 0xFF6366F1,
      position: (map['position'] as int?) ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class HubItem {
  final String id;
  final String title;
  final String? url;
  final String? imageUrl;
  final String? iconName;
  final HubMediaType mediaType;
  final HubZone zone;
  final HubEnergyMode? energyMode;
  final String? topicCategory;
  final List<String> tags;
  final String takeawayNote;
  final String progress;
  final int priorityOrder;
  final String? seasonId;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const Map<String, IconData> customIcons = {
    'book': Icons.menu_book_rounded,
    'video': Icons.play_circle_filled_rounded,
    'code': Icons.code_rounded,
    'science': Icons.science_rounded,
    'idea': Icons.lightbulb_rounded,
    'design': Icons.palette_rounded,
    'music': Icons.headphones_rounded,
    'link': Icons.public_rounded,
  };

  IconData get resolvedIcon =>
      (iconName != null ? customIcons[iconName!] : null) ?? mediaType.icon;

  static String? extractYoutubeId(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.first;
    }
    if (host.contains('youtube.com')) {
      if (uri.queryParameters['v'] != null && uri.queryParameters['v']!.isNotEmpty) {
        return uri.queryParameters['v'];
      }
      if (uri.pathSegments.length >= 2 &&
          (uri.pathSegments.first == 'shorts' || uri.pathSegments.first == 'embed')) {
        return uri.pathSegments[1];
      }
    }
    return null;
  }

  String? get youtubeThumbnailUrl {
    final id = extractYoutubeId(url);
    return id != null ? 'https://img.youtube.com/vi/$id/hqdefault.jpg' : null;
  }

  HubItem({
    required this.id,
    required this.title,
    this.url,
    this.imageUrl,
    this.iconName,
    required this.mediaType,
    this.zone = HubZone.inbox,
    this.energyMode,
    this.topicCategory,
    this.tags = const [],
    this.takeawayNote = '',
    this.progress = '',
    this.priorityOrder = 0,
    this.seasonId,
    this.isCompleted = false,
    this.completedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  HubItem copyWith({
    String? id,
    String? title,
    String? url,
    bool clearUrl = false,
    String? imageUrl,
    bool clearImageUrl = false,
    String? iconName,
    bool clearIconName = false,
    HubMediaType? mediaType,
    HubZone? zone,
    HubEnergyMode? energyMode,
    bool clearEnergyMode = false,
    String? topicCategory,
    bool clearTopicCategory = false,
    List<String>? tags,
    String? takeawayNote,
    String? progress,
    int? priorityOrder,
    String? seasonId,
    bool clearSeasonId = false,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HubItem(
      id: id ?? this.id,
      title: title ?? this.title,
      url: clearUrl ? null : (url ?? this.url),
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
      iconName: clearIconName ? null : (iconName ?? this.iconName),
      mediaType: mediaType ?? this.mediaType,
      zone: zone ?? this.zone,
      energyMode: clearEnergyMode ? null : (energyMode ?? this.energyMode),
      topicCategory: clearTopicCategory ? null : (topicCategory ?? this.topicCategory),
      tags: tags ?? this.tags,
      takeawayNote: takeawayNote ?? this.takeawayNote,
      progress: progress ?? this.progress,
      priorityOrder: priorityOrder ?? this.priorityOrder,
      seasonId: clearSeasonId ? null : (seasonId ?? this.seasonId),
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'url': url,
      'image_url': imageUrl,
      'icon_name': iconName,
      'media_type': mediaType.value,
      'zone': zone.value,
      'energy_mode': energyMode?.value,
      'topic_category': topicCategory,
      'tags': tags.isEmpty ? '[]' : tags.map((t) => '"$t"').toList().toString(),
      'takeaway_note': takeawayNote,
      'progress': progress,
      'priority_order': priorityOrder,
      'season_id': seasonId,
      'is_completed': isCompleted ? 1 : 0,
      'completed_at': completedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory HubItem.fromMap(Map<String, dynamic> map) {
    List<String> parsedTags = [];
    final rawTags = map['tags'];
    if (rawTags is String && rawTags.isNotEmpty) {
      try {
        final clean = rawTags.replaceAll('[', '').replaceAll(']', '').replaceAll('"', '').trim();
        if (clean.isNotEmpty) {
          parsedTags = clean.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        }
      } catch (_) {}
    }

    return HubItem(
      id: map['id'] as String,
      title: map['title'] as String,
      url: map['url'] as String?,
      imageUrl: map['image_url'] as String?,
      iconName: map['icon_name'] as String?,
      mediaType: HubMediaType.fromString(map['media_type'] as String?),
      zone: HubZone.fromString(map['zone'] as String?),
      energyMode: HubEnergyMode.fromString(map['energy_mode'] as String?),
      topicCategory: map['topic_category'] as String?,
      tags: parsedTags,
      takeawayNote: (map['takeaway_note'] as String?) ?? '',
      progress: (map['progress'] as String?) ?? '',
      priorityOrder: (map['priority_order'] as int?) ?? 0,
      seasonId: map['season_id'] as String?,
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      completedAt: map['completed_at'] != null ? DateTime.tryParse(map['completed_at'] as String) : null,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
