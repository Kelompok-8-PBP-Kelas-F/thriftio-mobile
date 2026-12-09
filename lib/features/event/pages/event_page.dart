import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/event/models/event.dart';
import 'package:thriftio_mobile/features/event/pages/event_detail_page.dart';
import 'package:thriftio_mobile/features/event/pages/event_form_page.dart';
import 'package:thriftio_mobile/features/event/services/event_service.dart';
import 'package:thriftio_mobile/features/event/widgets/event_map.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';
import 'package:thriftio_mobile/shared/widgets/thriftio_app_bar.dart';

class EventPage extends StatefulWidget {
  const EventPage({super.key, this.isActive = true, this.service});

  final bool isActive;
  final EventService? service;

  @override
  State<EventPage> createState() => _EventPageState();
}

class _EventPageState extends State<EventPage> {
  late final EventService _service;
  late final bool _ownsService;
  List<Event> _events = const [];
  LatLng? _userLocation;
  String? _errorMessage;
  bool _isLoading = false;
  bool _hasLoaded = false;

  @override
  void initState() {
    super.initState();
    _service =
        widget.service ??
        EventService(
          authTokenProvider: () => mounted
              ? context
                    .getInheritedWidgetOfExactType<AuthScope>()
                    ?.notifier
                    ?.token
              : null,
        );
    _ownsService = widget.service == null;
    if (widget.isActive) _loadEvents();
  }

  @override
  void didUpdateWidget(EventPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive && !_hasLoaded) {
      _loadEvents();
    }
  }

  @override
  void dispose() {
    if (_ownsService) _service.dispose();
    super.dispose();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final events = await _service.fetchEvents();
      if (!mounted) return;
      setState(() {
        _events = events;
        _isLoading = false;
        _hasLoaded = true;
      });
    } on EventApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
        _hasLoaded = true;
      });
    }
  }

  void _openEventDetails(Event event) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EventDetailPage(
          event: event,
          service: _service,
          onRegistrationChanged: (result) {
            if (!mounted) return;
            setState(() {
              _events = [
                for (final item in _events)
                  if (item.id == event.id)
                    item.copyWith(
                      attendeeCount: result.attendeeCount,
                      isAttending: result.isAttending,
                    )
                  else
                    item,
              ];
            });
          },
          userLocation: _userLocation,
        ),
      ),
    );
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context).push<Event>(
      MaterialPageRoute(
        builder: (_) => EventFormPage(service: _service),
      ),
    );
    if (created == null || !mounted) return;
    setState(() {
      _events = [..._events, created]
        ..sort((first, second) {
          final byDate = first.date.compareTo(second.date);
          return byDate != 0 ? byDate : first.time.compareTo(second.time);
        });
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Event berhasil dibuat.')));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final auth = AuthScope.maybeOf(context);
    final eventCards = <Widget>[];
    var mapNumber = 0;
    for (final event in _events) {
      final eventMapNumber = event.hasCoordinates ? ++mapNumber : null;
      eventCards.add(
        _EventCard(
          event: event,
          mapNumber: eventMapNumber,
          onTap: () => _openEventDetails(event),
        ),
      );
    }

    return Scaffold(
      appBar: const ThriftioAppBar(title: 'Event Terdekat'),
      body: Stack(
        children: [
          ColoredBox(
            color: c.canvas,
            child: RefreshIndicator(
              color: c.accent,
              onRefresh: _loadEvents,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                children: [
                  EventMap(
                    events: _events,
                    isActive: widget.isActive,
                    onEventSelected: _openEventDetails,
                    onUserLocationChanged: (location) {
                      if (mounted) setState(() => _userLocation = location);
                    },
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Daftar event',
                        style: TextStyle(
                          color: c.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (!_isLoading && _errorMessage == null)
                        Text(
                          '${_events.length} event',
                          style: TextStyle(
                            color: c.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_isLoading && _events.isEmpty)
                    const _EventLoadingState()
                  else if (_errorMessage != null && _events.isEmpty)
                    _EventErrorState(
                      message: _errorMessage!,
                      onRetry: _loadEvents,
                    )
                  else if (_events.isEmpty)
                    const _EventEmptyState()
                  else
                    ...eventCards,
                ],
              ),
            ),
          ),
          if (auth?.isAuthenticated ?? false)
            Positioned(
              right: 16,
              bottom: 16,
              child: NeoButton(
                label: 'Tambah Event',
                icon: Icons.add_rounded,
                variant: NeoButtonVariant.primary,
                compact: true,
                onPressed: _openCreateForm,
              ),
            ),
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.mapNumber,
    required this.onTap,
  });

  final Event event;
  final int? mapNumber;
  final VoidCallback onTap;

  static const _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MEI',
    'JUN',
    'JUL',
    'AGU',
    'SEP',
    'OKT',
    'NOV',
    'DES',
  ];

  String get _feeLabel => event.registrationFee == 0
      ? 'Gratis'
      : 'Rp ${event.registrationFee.toStringAsFixed(0)}';

  String get _timeLabel {
    String format(String value) => value.length >= 5
        ? value.substring(0, 5).replaceFirst(':', '.')
        : value;
    final start = format(event.time);
    final end = event.endTime;
    return end == null ? start : '$start–${format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeoCard(
        onTap: onTap,
        padding: const EdgeInsets.all(10),
        backgroundColor: c.surface,
        borderRadius: 14,
        shadowOffset: 3,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Tooltip(
              message: mapNumber == null
                  ? 'Event tidak memiliki pin pada peta'
                  : 'Nomor event $mapNumber pada peta',
              child: Container(
                width: 52,
                height: 66,
                decoration: BoxDecoration(
                  color: c.accent,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: c.border, width: 1.4),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      mapNumber == null ? '—' : '$mapNumber',
                      style: TextStyle(
                        color: c.textOnAccent,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${event.date.day.toString().padLeft(2, '0')} ${_months[event.date.month - 1]}',
                      style: TextStyle(
                        color: c.textOnAccent,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 13,
                        color: c.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '${event.location} · $_timeLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: c.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      NeoPill(
                        label: event.category,
                        backgroundColor: c.mustard,
                      ),
                      NeoPill(
                        label: _feeLabel,
                        backgroundColor: event.registrationFee == 0
                            ? c.category
                            : c.surfaceAlt,
                      ),
                      Text(
                        event.maxAttendees == null
                            ? '${event.attendeeCount} peserta'
                            : '${event.attendeeCount}/${event.maxAttendees}',
                        style: TextStyle(
                          color: c.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventLoadingState extends StatelessWidget {
  const _EventLoadingState();

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(child: CircularProgressIndicator(color: c.accent)),
    );
  }
}

class _EventErrorState extends StatelessWidget {
  const _EventErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: TextStyle(color: c.textPrimary)),
          const SizedBox(height: 10),
          NeoButton(
            label: 'Coba lagi',
            icon: Icons.refresh_rounded,
            compact: true,
            variant: NeoButtonVariant.mustard,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

class _EventEmptyState extends StatelessWidget {
  const _EventEmptyState();

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return NeoCard(
      padding: const EdgeInsets.all(18),
      child: Text(
        'Belum ada event yang tersedia.',
        style: TextStyle(color: c.textSecondary),
      ),
    );
  }
}
