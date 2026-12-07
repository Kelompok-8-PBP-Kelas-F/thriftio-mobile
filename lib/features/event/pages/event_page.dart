import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/event/widgets/event_map.dart';
import 'package:thriftio_mobile/shared/widgets/thriftio_app_bar.dart';

class EventPage extends StatelessWidget {
  const EventPage({super.key, this.isActive = true});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Scaffold(
      appBar: const ThriftioAppBar(title: 'Event Terdekat'),
      body: ColoredBox(
        color: c.canvas,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [EventMap(isActive: isActive)],
        ),
      ),
    );
  }
}
