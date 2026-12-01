import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_wash_control/entity/entity.dart' as entity;
import 'package:mobile_wash_control/entity/vo/page_args_codes.dart';
import 'package:mobile_wash_control/mobile/widgets/common/ProgressButton.dart';
import 'package:mobile_wash_control/mobile/widgets/programms/relayListTile.dart';
import 'package:mobile_wash_control/repository/repository.dart';
import 'package:mobile_wash_control/utils/utils.dart';

import '../../widgets/common/snackBars.dart';

class EditProgramPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _EditProgramPageState();
}

class _EditProgramPageState extends State<EditProgramPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = new GlobalKey<ScaffoldState>();

  ValueNotifier<entity.Program> _program = ValueNotifier(entity.Program(null));

  Map<String, TextEditingController> _controllers = Map();
  Map<String, List<TextEditingController>> _relaysControllers = Map();

  void initInputs() {
    _controllers["name"] = TextEditingController();
    _controllers["price"] = TextEditingController();
    _controllers["motor"] = TextEditingController();
    _controllers["motorPreflight"] = TextEditingController();
    _controllers["script"] = TextEditingController();
    _controllers["uiCode"] = TextEditingController();
    entity.Program.uiLanguages.forEach((lang) {
      _controllers["uiName_$lang"] = TextEditingController();
    });
    _relaysControllers["relays"] = List.generate(entity.Program.relayCount, (index) {
      var controller = TextEditingController();
      controller.addListener(() {
        var program = _program.value;
        int value = int.tryParse(
              controller.text,
            ) ??
            0;
        program.relays[index].SetPercent(value);
        _program.value = program;
      });

      return controller;
    });
    _relaysControllers["relaysPreflight"] = List.generate(entity.Program.relayCount, (index) {
      var controller = TextEditingController();
      controller.addListener(() {
        var program = _program.value;
        int value = int.tryParse(
              controller.text,
            ) ??
            0;
        program.relaysPreflight[index].SetPercent(value);
        _program.value = program;
      });

      return controller;
    });
  }

  void disposeInputs() {
    _controllers.values.forEach((element) {
      element.dispose();
    });
    _relaysControllers.values.forEach((element) {
      element.forEach((element) {
        element.dispose();
      });
    });
  }

  void initState() {
    initInputs();
    super.initState();
  }

  /// Загрузка программы - один раз; иначе каждая перерисовка страницы перечитывала бы программу
  /// и сбрасывала несохранённые правки.
  Future<void>? _loading;

  @override
  void dispose() {
    disposeInputs();
    _program.dispose();
    super.dispose();
  }

  Future<void> getProgram(int? id, Repository repository, BuildContext context) async {
    if (id == null) {
      _program.value = entity.Program(null);
      updateUIState();
      return;
    }

    var prog = await repository.getProgram(id, context: context);
    _program.value = prog!;
    updateUIState();
  }

  void updateUIState() async {
    final program = _program.value;

    _controllers["name"]!.text = program.name;
    _controllers["price"]!.text = program.price.toString();
    _controllers["motor"]!.text = program.motorSpeedPercent.toString();
    _controllers["motorPreflight"]!.text = program.preflightMotorSpeedPercent.toString();
    _controllers["script"]!.text = program.script;
    _controllers["uiCode"]!.text = program.uiCode;
    entity.Program.uiLanguages.forEach((lang) {
      _controllers["uiName_$lang"]!.text = program.uiNames[lang] ?? "";
    });

    var relays = _relaysControllers["relays"];
    program.relays.forEach((element) {
      relays![element.id - 1].text = element.percent().toString();
    });

    var relaysPreflight = _relaysControllers["relaysPreflight"];
    program.relaysPreflight.forEach((element) {
      relaysPreflight![element.id - 1].text = element.percent().toString();
    });
  }

  Future<void> saveProgram(BuildContext context, int? id, Repository repository) async {
    await repository.saveProgram(_program.value, context: context);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final initialArgs = ModalRoute.of(context)?.settings.arguments;

    if (!isArgsValid(initialArgs, context)) {
      return const SizedBox.shrink();
    }

    final args = initialArgs as Map<PageArgCode, dynamic>;
    final int? id = args[PageArgCode.programID];
    final Repository repository = args[PageArgCode.repository];

    _loading ??= getProgram(id, repository, context);

    final theme = Theme.of(context);

    return Scaffold(
        appBar: AppBar(
          title: ValueListenableBuilder(
            valueListenable: _program,
            builder: (BuildContext context, entity.Program? value, Widget? child) {
              return Text(value != null ? "${context.tr('program')} ${value.name}" : '${context.tr('new_program')}');
            },
          ),
        ),
        key: _scaffoldKey,
        body: FutureBuilder(
          future: _loading,
          builder: (BuildContext context, AsyncSnapshot<dynamic> snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Center(
                child: CircularProgressIndicator(),
              );
            }
            return StatefulBuilder(builder: (context, setState) {
              return ValueListenableBuilder(
                valueListenable: _program,
                builder: (BuildContext context, entity.Program program, Widget? child) {
                  return ListView(
                    padding: EdgeInsets.all(8.0),
                    children: [
                      Card(
                        child: ExpansionTile(
                          title: Text(
                            context.tr('program_settings'),
                            style: theme.textTheme.titleLarge,
                          ),
                          childrenPadding: EdgeInsets.all(8),
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  flex: 1,
                                  fit: FlexFit.tight,
                                  child: Text(
                                    "${context.tr('name')}",
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                                Flexible(
                                  flex: 2,
                                  fit: FlexFit.tight,
                                  child: TextField(
                                    controller: _controllers["name"],
                                    keyboardType: TextInputType.text,
                                    onChanged: (value) {
                                      _program.value = program.copyWith(name: value);
                                    },
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Flexible(
                                  flex: 1,
                                  fit: FlexFit.tight,
                                  child: Text(
                                    context.tr('price'),
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                                Flexible(
                                  flex: 2,
                                  fit: FlexFit.tight,
                                  child: TextField(
                                    controller: _controllers["price"],
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    keyboardType: TextInputType.number,
                                    onChanged: (value) {
                                      int price = int.tryParse(value) ?? 0;
                                      _program.value = program.copyWith(price: price);
                                    },
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Flexible(
                                  flex: 1,
                                  fit: FlexFit.tight,
                                  child: Text(
                                    "${context.tr('finishing')} ${context.tr('program')}",
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                                Flexible(
                                  flex: 2,
                                  fit: FlexFit.tight,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        context.tr('no'),
                                        style: theme.textTheme.labelSmall,
                                      ),
                                      Switch(
                                        value: program.isFinishingProgram,
                                        onChanged: (val) {
                                          _program.value = _program.value.copyWith(isFinishingProgram: val);
                                        },
                                      ),
                                      Text(
                                        context.tr('yes'),
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Card(
                        child: ExpansionTile(
                          title: Text(
                            context.tr('execution_parameters'),
                            style: theme.textTheme.titleLarge,
                          ),
                          childrenPadding: EdgeInsets.all(8),
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  flex: 1,
                                  fit: FlexFit.tight,
                                  child: Text(
                                    context.tr('motor_percentage'),
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                                Flexible(
                                  flex: 2,
                                  fit: FlexFit.tight,
                                  child: TextField(
                                    controller: _controllers["motor"],
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    keyboardType: TextInputType.number,
                                    onChanged: (value) {
                                      if (value.isEmpty) {
                                        //_controllers["motor"]!.text = "0";
                                      } else {
                                        if (int.parse(value) > 100) {
                                          _controllers["motor"]!.text = "100";
                                        }
                                      }

                                      int percent = int.tryParse(value) ?? 0;

                                      _program.value = program.copyWith(motorSpeedPercent: percent);
                                    },
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Flexible(
                                  flex: 1,
                                  fit: FlexFit.tight,
                                  child: Text(
                                    context.tr('preflight'),
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                                Flexible(
                                  flex: 2,
                                  fit: FlexFit.tight,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        context.tr('no'),
                                        style: theme.textTheme.labelSmall,
                                      ),
                                      Switch(
                                        value: program.preflightEnabled,
                                        onChanged: (val) {
                                          _program.value = _program.value.copyWith(preflightEnabled: val);
                                        },
                                      ),
                                      Text(
                                        context.tr('yes'),
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Flexible(
                                  flex: 1,
                                  fit: FlexFit.tight,
                                  child: Text(
                                    context.tr('preflight_motor_percentage'),
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                                Flexible(
                                  flex: 2,
                                  fit: FlexFit.tight,
                                  child: TextField(
                                    controller: _controllers["motorPreflight"],
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    keyboardType: TextInputType.number,
                                    onChanged: (value) {
                                      if (value.isEmpty) {
                                        //_controllers["motorPreflight"]!.text = "0";
                                      } else {
                                        if (int.parse(value) > 100) {
                                          _controllers["motorPreflight"]!.text = "100";
                                        }
                                      }

                                      int percent = int.tryParse(value) ?? 0;

                                      _program.value = program.copyWith(preflightMotorSpeedPercent: percent);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Card(
                        child: ExpansionTile(
                          title: Text(
                            context.tr('program_ui'),
                            style: theme.textTheme.titleLarge,
                          ),
                          childrenPadding: EdgeInsets.all(8),
                          children: [
                            TextField(
                              controller: _controllers["uiCode"],
                              readOnly: true,
                              decoration: InputDecoration(
                                labelText: context.tr('program_ui_code'),
                                helperText: context.tr('program_ui_code_hint'),
                              ),
                            ),
                            ...entity.Program.uiLanguages.map(
                              (lang) => TextField(
                                controller: _controllers["uiName_$lang"],
                                decoration: InputDecoration(labelText: "${context.tr('program_ui_name')} (${lang.toUpperCase()})"),
                                onChanged: (value) {
                                  final names = Map<String, String>.of(_program.value.uiNames);
                                  names[lang] = value;
                                  _program.value = _program.value.copyWith(uiNames: names);
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                context.tr('program_ui_hint'),
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Card(
                        child: ExpansionTile(
                          title: Text(
                            context.tr('script'),
                            style: theme.textTheme.titleLarge,
                          ),
                          childrenPadding: EdgeInsets.all(8),
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  flex: 1,
                                  fit: FlexFit.tight,
                                  child: Text(
                                    "${context.tr('script_enabled')}",
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                                Flexible(
                                  flex: 2,
                                  fit: FlexFit.tight,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        context.tr('no'),
                                        style: theme.textTheme.labelSmall,
                                      ),
                                      Switch(
                                        value: program.scriptEnabled,
                                        onChanged: (val) {
                                          _program.value = _program.value.copyWith(scriptEnabled: val);
                                        },
                                      ),
                                      Text(
                                        context.tr('yes'),
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            TextField(
                              controller: _controllers["script"],
                              keyboardType: TextInputType.multiline,
                              maxLines: null,
                              minLines: 1,
                              onChanged: (value) {
                                _program.value = program.copyWith(script: value);
                              },
                            ),
                          ],
                        ),
                      ),
                      Card(
                        child: ExpansionTile(
                          title: Text(
                            context.tr('relay_settings'),
                            style: theme.textTheme.titleLarge,
                          ),
                          childrenPadding: EdgeInsets.all(8),
                          children: List.generate(
                              program.relays.length,
                              (index) => RelayListTile(
                                    id: index + 1,
                                    relay: _relaysControllers["relays"]![index],
                                    relayPreflight: _relaysControllers["relaysPreflight"]![index],
                                    relayConfig: _program.value.relays[index],
                                  )),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ProgressButton(
                              onPressed: () async {
                                if(_controllers["name"]!.text.isEmpty){
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBars.getErrorSnackBar(
                                      message: context.tr('field_must_not_be_empty'),
                                    ),
                                  );
                                }
                                else{
                                  await saveProgram(context, id, repository);
                                }
                              },
                              child: Text("${context.tr('save')}"),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                getProgram(id, repository, context);
                              },
                              child: Text(context.tr('cancel')),
                            ),
                            if (id != null)
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(foregroundColor: theme.colorScheme.error),
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text(ctx.tr('delete_program_title')),
                                      content: Text(ctx.tr('delete_program_text', namedArgs: {'name': program.name})),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('no'))),
                                        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('yes'))),
                                      ],
                                    ),
                                  );
                                  if (confirm != true || !context.mounted) return;
                                  if (await repository.deleteProgram(id, context: context) && context.mounted) {
                                    Navigator.pop(context);
                                  }
                                },
                                child: Text(context.tr('delete')),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            });
          },
        ));
  }
}
