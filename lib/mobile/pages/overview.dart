import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_wash_control/entity/entity.dart';
import 'package:mobile_wash_control/entity/vo/page_args_codes.dart';
import 'package:mobile_wash_control/mobile/widgets/common/content_container.dart';
import 'package:mobile_wash_control/mobile/widgets/common/washNavigationDrawer.dart';
import 'package:mobile_wash_control/mobile/widgets/overview/station_grid.dart';
import 'package:mobile_wash_control/repository/lea_central_wash_repo/repository.dart';
import 'package:mobile_wash_control/utils/utils.dart';

class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

enum PostsViewMode { hashes, active }

class _OverviewPageState extends State<OverviewPage> {
  PostsViewMode _mode = PostsViewMode.hashes;
  Future<void>? _initialStatus;

  @override
  Widget build(BuildContext context) {
    final initialArgs = ModalRoute.of(context)?.settings.arguments;
    if (!isArgsValid(initialArgs, context)) {
      return const SizedBox.shrink();
    }

    final args = initialArgs as Map<PageArgCode, dynamic>;
    final repository = args[PageArgCode.repository] as LeaCentralRepository;
    final compact = MediaQuery.sizeOf(context).width <= 600;

    Widget serviceAction(
      ValueNotifier<ServiceStatus?> status,
      IconData icon,
      String label,
      String route,
    ) {
      return ValueListenableBuilder(
        valueListenable: status,
        builder: (context, service, _) {
          if (service?.isConnected != true) return const SizedBox.shrink();
          return IconButton(
            tooltip: label,
            mouseCursor: SystemMouseCursors.click,
            icon: Badge(
              isLabelVisible: service?.available != true,
              child: Icon(icon),
            ),
            onPressed: () => Navigator.pushNamed(
              context,
              route,
              arguments: <PageArgCode, dynamic>{
                PageArgCode.repository: repository,
              },
            ),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF302B27),
        foregroundColor: Colors.white,
        toolbarHeight: compact ? 54 : 60,
        leadingWidth: compact ? 48 : 72,
        titleSpacing: 0,
        excludeHeaderSemantics: true,
        shape: const Border(
          bottom: BorderSide(color: Color(0xFFFF6000), width: 2),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                'assets/openrbt.svg',
                semanticsLabel: 'OPENRBT',
                width: compact ? 118 : 145,
              ),
              Container(
                height: 24,
                width: 1,
                color: Colors.white24,
                margin: EdgeInsets.only(left: compact ? 10 : 14),
              ),
              PopupMenuButton<PostsViewMode>(
                tooltip: context.tr('filters'),
                initialValue: _mode,
                position: PopupMenuPosition.under,
                onSelected: (mode) => setState(() => _mode = mode),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    mouseCursor: SystemMouseCursors.click,
                    value: PostsViewMode.hashes,
                    child: Text(context.tr('all')),
                  ),
                  PopupMenuItem(
                    mouseCursor: SystemMouseCursors.click,
                    value: PostsViewMode.active,
                    child: Text(context.tr('active')),
                  ),
                ],
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 10 : 14,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _mode == PostsViewMode.hashes
                            ? context.tr('overview')
                            : context.tr('active'),
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: compact ? 15 : 17,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.expand_more, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          serviceAction(
            repository.getBonusStatusNotifier(),
            Icons.monetization_on,
            context.tr('bonus_program'),
            '/mobile/home/bonus-status',
          ),
          serviceAction(
            repository.getSbpStatusNotifier(),
            Icons.qr_code_2,
            context.tr('SBP'),
            '/mobile/home/sbp-status',
          ),
        ],
      ),
      drawer: WashNavigationDrawer(
        selected: SelectedPage.Main,
        repository: repository,
      ),
      body: FutureBuilder(
        future: _initialStatus ??= repository.updateStatus(context: context),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return ContentContainer(
            maxWidth: 2160,
            padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 20),
            child: ValueListenableBuilder(
              valueListenable: repository.getStationsNotifier(),
              builder: (context, stations, _) {
                if (stations == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                final filtered = stations
                    .where(
                      (station) => switch (_mode) {
                        PostsViewMode.active => station.status == 'online',
                        PostsViewMode.hashes =>
                          station.hash?.isNotEmpty ?? false,
                      },
                    )
                    .toList();

                return StationGrid(
                  stations: filtered,
                  onSelected: (station) => Navigator.pushNamed(
                    context,
                    '/mobile/home/managePost',
                    arguments: <PageArgCode, dynamic>{
                      PageArgCode.repository: repository,
                      PageArgCode.stationID: station.id,
                      PageArgCode.stationHash: station.hash,
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
