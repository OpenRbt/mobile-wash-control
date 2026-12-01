part of 'entity.dart';

class Program {
  static final int relayCount = 17;
  static final int maxPercent = 100;
  static final int maxMotor = 100;

  final int? id;

  String name = "";
  int price = 10;
  bool preflightEnabled = false;
  bool isFinishingProgram = false;
  // мотор не задан - 0 (выключен): 100 по ошибке опасно для оборудования
  int motorSpeedPercent = 0;
  int preflightMotorSpeedPercent = 0;

  String script = "";
  bool scriptEnabled = false;

  /// Языки названий программы на экране поста.
  static const List<String> uiLanguages = ["ru", "kk", "en", "uz", "ky"];

  /// Названия программы на экране поста по языкам: {"ru": "ВОДА", "kk": "СУ", ...}.
  Map<String, String> uiNames = {};

  /// Английское имя программы (water, warm_water...) - имя иконок и картинок в скине.
  String uiCode = "";

  List<RelayConfig> relays = List.generate(relayCount, (index) => RelayConfig(id: index + 1));
  List<RelayConfig> relaysPreflight = List.generate(relayCount, (index) => RelayConfig(id: index + 1));

  Program(this.id);

  /// Новая программа из программы скина (programs.json): код, названия и настройки из скина.
  factory Program.fromSkinProgram(SkinProgram entry) {
    final relays = List.generate(relayCount, (index) => RelayConfig(id: index + 1));
    entry.relays.forEach((r) {
      if (r.id >= 1 && r.id <= relayCount) {
        relays[r.id - 1] = r;
      }
    });
    final program = Program(null)
      ..name = entry.names['ru'] ?? entry.names['en'] ?? entry.code
      ..uiCode = entry.code
      ..uiNames = Map.of(entry.names)
      ..preflightEnabled = entry.preflightEnabled
      ..isFinishingProgram = entry.isFinishingProgram
      ..relays = relays;
    // мотор не задан в скине - остаётся 0 (выключен)
    if (entry.motorSpeedPercent != null) {
      program.motorSpeedPercent = entry.motorSpeedPercent!;
    }
    return program;
  }

  Program copyWith({
    int? id,
    String? name,
    int? price,
    bool? preflightEnabled,
    bool? isFinishingProgram,
    int? motorSpeedPercent,
    int? preflightMotorSpeedPercent,
    String? script,
    bool? scriptEnabled,
    Map<String, String>? uiNames,
    String? uiCode,
    List<RelayConfig>? relays,
    List<RelayConfig>? relaysPreflight,
  }) {
    return Program(id ?? this.id)
      ..name = name ?? this.name
      ..price = price ?? this.price
      ..preflightEnabled = preflightEnabled ?? this.preflightEnabled
      ..isFinishingProgram = isFinishingProgram ?? this.isFinishingProgram
      ..motorSpeedPercent = motorSpeedPercent ?? this.motorSpeedPercent
      ..preflightMotorSpeedPercent = preflightMotorSpeedPercent ?? this.preflightMotorSpeedPercent
      ..script = script ?? this.script
      ..scriptEnabled = scriptEnabled ?? this.scriptEnabled
      ..uiNames = Map.of(uiNames ?? this.uiNames)
      ..uiCode = uiCode ?? this.uiCode
      ..relays = relays ?? this.relays
      ..relaysPreflight = relaysPreflight ?? this.relaysPreflight;
  }
}
