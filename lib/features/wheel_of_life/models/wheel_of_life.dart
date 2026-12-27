import 'package:flutter/material.dart';

enum WheelPillar {
  relationship('Relationship', Color(0xFFF472B6)),
  health('Health', Color(0xFF4ADE80)),
  work('Work', Color(0xFF7C8CFF));

  final String label;
  final Color color;
  const WheelPillar(this.label, this.color);
}

enum WheelArea {
  friends('friends', 'Friends', WheelPillar.relationship, Color(0xFFF472B6)),
  family('family', 'Family', WheelPillar.relationship, Color(0xFFFB923C)),
  romantic('romantic', 'Romantic', WheelPillar.relationship, Color(0xFFFBBF24)),
  heart('heart', 'Heart', WheelPillar.health, Color(0xFF34D399)),
  mind('mind', 'Mind', WheelPillar.health, Color(0xFF2DD4BF)),
  body('body', 'Body', WheelPillar.health, Color(0xFF4ADE80)),
  growth('growth', 'Growth', WheelPillar.work, Color(0xFFA78BFA)),
  money('money', 'Money', WheelPillar.work, Color(0xFF60A5FA)),
  mission('mission', 'Mission', WheelPillar.work, Color(0xFF7C8CFF));

  final String key;
  final String label;
  final WheelPillar pillar;
  final Color color;
  const WheelArea(this.key, this.label, this.pillar, this.color);
}

class WheelSnapshot {
  final String id;
  final String dateStr; // YYYY-MM-DD
  final Map<WheelArea, int> scores; // 0..10
  final String note;
  final DateTime createdAt;

  const WheelSnapshot({
    required this.id,
    required this.dateStr,
    required this.scores,
    this.note = '',
    required this.createdAt,
  });

  factory WheelSnapshot.initial({required String dateStr}) {
    return WheelSnapshot(
      id: '',
      dateStr: dateStr,
      scores: {for (final a in WheelArea.values) a: 5},
      note: '',
      createdAt: DateTime.now(),
    );
  }

  int scoreFor(WheelArea area) => (scores[area] ?? 5).clamp(0, 10);

  double get averageScore {
    if (scores.isEmpty) return 0;
    final sum = WheelArea.values.fold<int>(0, (s, a) => s + scoreFor(a));
    return sum / WheelArea.values.length;
  }

  double averageForPillar(WheelPillar pillar) {
    final areas = WheelArea.values.where((a) => a.pillar == pillar).toList();
    final sum = areas.fold<int>(0, (s, a) => s + scoreFor(a));
    return sum / areas.length;
  }

  WheelArea get lowestArea {
    var lowest = WheelArea.values.first;
    for (final a in WheelArea.values) {
      if (scoreFor(a) < scoreFor(lowest)) lowest = a;
    }
    return lowest;
  }

  WheelSnapshot copyWith({
    String? id,
    String? dateStr,
    Map<WheelArea, int>? scores,
    String? note,
    DateTime? createdAt,
  }) {
    return WheelSnapshot(
      id: id ?? this.id,
      dateStr: dateStr ?? this.dateStr,
      scores: scores ?? Map<WheelArea, int>.from(this.scores),
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date_str': dateStr,
      for (final a in WheelArea.values) a.key: scoreFor(a),
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory WheelSnapshot.fromMap(Map<String, dynamic> map) {
    return WheelSnapshot(
      id: map['id'] as String,
      dateStr: map['date_str'] as String,
      scores: {
        for (final a in WheelArea.values) a: ((map[a.key] as int?) ?? 5).clamp(0, 10),
      },
      note: (map['note'] as String?) ?? '',
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
