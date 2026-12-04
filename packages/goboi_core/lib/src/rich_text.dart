/// Efektli soru metni: parçaların listesi. Firestore'da JSON olarak saklanır.
///
/// Örnek: `[{"text":"...hangisi "}, {"text":"olmamalıdır","bold":true,
/// "color":"#E53935","effects":[{"type":"shake","speed":"fast"}]}, {"text":"?"}]`
library;

/// Sürekli dönen metin efektleri (proje dokümanı, "Efekt kataloğu").
enum TextEffectType { shake, fade, pulse, bounce, wave, glow, rainbow, typewriter }

/// Görsel efektleri.
enum ImageEffectType {
  // girişte bir kez
  fadeIn, slideIn, spinIn, zoomIn,
  // sürekli
  kenBurns, shake, pulse, frameGlow,
}

enum EffectSpeed { slow, medium, fast }

class Effect<T extends Enum> {
  const Effect(this.type, {this.speed = EffectSpeed.medium});

  final T type;
  final EffectSpeed speed;

  Map<String, Object?> toJson() => {'type': type.name, 'speed': speed.name};

  static Effect<T> fromJson<T extends Enum>(Map<String, Object?> json, List<T> values) =>
      Effect(
        values.byName(json['type']! as String),
        speed: EffectSpeed.values.byName((json['speed'] as String?) ?? 'medium'),
      );

  @override
  bool operator ==(Object other) =>
      other is Effect && other.type == type && other.speed == speed;

  @override
  int get hashCode => Object.hash(type, speed);
}

class RichSegment {
  const RichSegment(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.large = false,
    this.color,
    this.highlight,
    this.effects = const [],
  });

  final String text;
  final bool bold;
  final bool italic;
  final bool underline;
  final bool large;

  /// `#RRGGBB` biçiminde.
  final String? color;
  final String? highlight;
  final List<Effect<TextEffectType>> effects;

  bool get isPlain =>
      !bold && !italic && !underline && !large && color == null && highlight == null && effects.isEmpty;

  Map<String, Object?> toJson() => {
        'text': text,
        if (bold) 'bold': true,
        if (italic) 'italic': true,
        if (underline) 'underline': true,
        if (large) 'large': true,
        if (color != null) 'color': color,
        if (highlight != null) 'highlight': highlight,
        if (effects.isNotEmpty) 'effects': [for (final e in effects) e.toJson()],
      };

  factory RichSegment.fromJson(Map<String, Object?> json) => RichSegment(
        json['text']! as String,
        bold: json['bold'] == true,
        italic: json['italic'] == true,
        underline: json['underline'] == true,
        large: json['large'] == true,
        color: json['color'] as String?,
        highlight: json['highlight'] as String?,
        effects: [
          for (final e in (json['effects'] as List?) ?? const [])
            Effect.fromJson((e as Map).cast<String, Object?>(), TextEffectType.values),
        ],
      );
}

/// Bir soru metninin tamamı.
class EffectText {
  const EffectText(this.segments);

  final List<RichSegment> segments;

  String get plain => segments.map((s) => s.text).join();

  List<Map<String, Object?>> toJson() => [for (final s in segments) s.toJson()];

  factory EffectText.fromJson(List<Object?> json) =>
      EffectText([for (final s in json) RichSegment.fromJson((s! as Map).cast<String, Object?>())]);
}
