import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:mobile_wash_control/entity/entity.dart';

class StationGrid extends StatelessWidget {
  const StationGrid({
    super.key,
    required this.stations,
    required this.onSelected,
  });

  final List<Station> stations;
  final ValueChanged<Station> onSelected;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 600;
    final gap = compact ? 10.0 : 14.0;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;

    return LayoutBuilder(
      builder: (context, constraints) {
        const targetWidth = 326.0;
        final columns = ((constraints.maxWidth + gap) / targetWidth)
            .round()
            .clamp(2, 7);
        final width = (constraints.maxWidth + gap) / columns - gap;
        final height = (width * .775).clamp(168.0, 300.0);
        return GridView.builder(
          padding: EdgeInsets.symmetric(vertical: compact ? 10 : 20),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: gap,
            mainAxisSpacing: gap,
            mainAxisExtent: height * scale.clamp(1.0, 3.0),
          ),
          itemCount: stations.length,
          itemBuilder: (context, index) {
            final station = stations[index];
            return StationCard(
              data: station,
              onPressed: () => onSelected(station),
            );
          },
        );
      },
    );
  }
}

enum _StationState {
  running(
    'station_running',
    Icons.play_arrow_outlined,
    Color(0xFF087CD8),
    Color(0xFF0063AF),
  ),
  paused('station_paused', Icons.pause, Color(0xFF087CD8), Color(0xFF0063AF)),
  available(
    'station_available',
    Icons.check,
    Color(0xFFFFB900),
    Color(0xFF795600),
  ),
  offline('station_offline', Icons.close, Color(0xFFD80027), Color(0xFFC10025));

  const _StationState(this.label, this.icon, this.accent, this.foreground);

  final String label;
  final IconData icon;
  final Color accent;
  final Color foreground;

  static _StationState fromStation(Station station) {
    if (station.status != 'online') return offline;
    return switch (station.currentProgramName?.trim().toLowerCase()) {
      null || '' => available,
      'пауза' || 'pause' || 'paused' => paused,
      _ => running,
    };
  }
}

class StationCard extends StatelessWidget {
  const StationCard({super.key, required this.data, required this.onPressed});

  final Station data;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final state = _StationState.fromStation(data);
    final post = context.tr('post');
    final name = data.name?.trim() ?? '';
    final title = name.toLowerCase().startsWith(post.toLowerCase())
        ? name
        : '$post ${name.isEmpty ? data.id : name}';
    final balance = data.currentBalance ?? 0;
    final amount = state == _StationState.offline
        ? '—'
        : NumberFormat.decimalPattern(
            context.locale.toString(),
          ).format(balance < 0 ? 0 : balance);
    final program = switch (state) {
      _StationState.offline => context.tr('no_data'),
      _StationState.available => context.tr('waiting_for_the_customer'),
      _StationState.paused => context.tr('station_paused'),
      _StationState.running => data.currentProgramName!.trim(),
    };

    return Card(
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        side: BorderSide(color: Color(0xFFE2DFDA)),
      ),
      child: Tooltip(
        waitDuration: const Duration(milliseconds: 800),
        message:
            '$title\n${context.tr('program')}: $program\n'
            "IP: ${data.ip ?? '-'}\n${context.tr('hash')}: ${data.hash ?? '-'}",
        excludeFromSemantics: true,
        child: InkWell(
          onTap: onPressed,
          mouseCursor: SystemMouseCursors.click,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final inset = (width * .06).clamp(10.0, 22.0);
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              final stacked = width < 260 * scale;
              final programSize = (width * .055).clamp(14.0, 20.0);
              final reserveTwoLines = width < 168 * scale;
              final heading = Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: (width * .07).clamp(17, 26),
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5,
                ),
              );
              final status = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    state.icon,
                    color: state.foreground,
                    size: stacked ? 16 : 21,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      context.tr(state.label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: stacked ? 13 : 15,
                        fontWeight: FontWeight.w700,
                        color: state.foreground,
                      ),
                    ),
                  ),
                ],
              );

              return DefaultTextStyle(
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  color: Color(0xFF282421),
                  height: 1.2,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: state.accent, width: 4),
                    ),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    inset,
                    inset * .8,
                    inset,
                    inset * .85,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (stacked) ...[
                        heading,
                        const SizedBox(height: 4),
                        status,
                      ] else
                        Row(
                          children: [
                            Expanded(child: heading),
                            const SizedBox(width: 8),
                            status,
                          ],
                        ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              amount,
                              semanticsLabel:
                                  "${context.tr('balance')}: $amount",
                              style: TextStyle(
                                fontSize: (width * .175).clamp(36, 64),
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                                letterSpacing: -.5,
                                color:
                                    state == _StationState.offline ||
                                        balance <= 0
                                    ? const Color(0xFF8C837D)
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: inset * .4),
                      const Divider(height: 1, color: Color(0xFFE8E6E3)),
                      SizedBox(height: inset * .65),
                      SizedBox(
                        height: reserveTwoLines
                            ? MediaQuery.textScalerOf(
                                    context,
                                  ).scale(programSize) *
                                  2.4
                            : null,
                        child: Text(
                          program,
                          semanticsLabel: "${context.tr('program')}: $program",
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: programSize,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
