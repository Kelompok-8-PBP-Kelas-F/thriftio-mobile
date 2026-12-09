import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:thriftio_mobile/app/routes.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/auth/services/auth_controller.dart';
import 'package:thriftio_mobile/features/event/models/event.dart';
import 'package:thriftio_mobile/features/event/services/event_service.dart';
import 'package:thriftio_mobile/shared/widgets/neo_widgets.dart';

class EventDetailPage extends StatefulWidget {
  const EventDetailPage({
    super.key,
    required this.event,
    required this.service,
    this.onRegistrationChanged,
    this.userLocation,
  });

  final Event event;
  final EventService service;
  final ValueChanged<EventRegistrationResult>? onRegistrationChanged;
  final LatLng? userLocation;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  late bool _isAttending;
  late int _attendeeCount;
  bool _isSubmitting = false;

  Event get event => widget.event;

  @override
  void initState() {
    super.initState();
    _isAttending = event.isAttending;
    _attendeeCount = event.attendeeCount;
  }

  static const _weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String get _dateLabel =>
      '${_weekdays[event.date.weekday - 1]}, ${event.date.day} '
      '${_months[event.date.month - 1]} ${event.date.year}';

  String get _timeLabel {
    String format(String value) =>
        value.length >= 5 ? value.substring(0, 5) : value;
    final end = event.endTime;
    final hours = end == null
        ? format(event.time)
        : '${format(event.time)} – ${format(end)}';
    return '$hours WIB';
  }

  String get _distanceLabel {
    if (!event.hasCoordinates || widget.userLocation == null) {
      return 'Jarak tidak tersedia';
    }
    final distance = const Distance().as(
      LengthUnit.Kilometer,
      widget.userLocation!,
      LatLng(event.latitude!, event.longitude!),
    );
    return '${distance.toStringAsFixed(1)} km darimu';
  }

  String get _feeLabel => event.registrationFee == 0
      ? 'Gratis'
      : 'Rp ${event.registrationFee.toStringAsFixed(0)}';

  Future<void> _share(BuildContext context) async {
    final text = '${event.name}\n$_dateLabel · $_timeLabel\n${event.location}';
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Detail event disalin.')));
  }

  bool get _isFull =>
      event.maxAttendees != null &&
      _attendeeCount >= event.maxAttendees! &&
      !_isAttending;

  Future<void> _handleRegistration() async {
    final auth = AuthScope.maybeOf(context);
    if (auth?.isAuthenticated != true) {
      Navigator.of(context).pushNamed(AppRoutes.login);
      return;
    }
    if (_isFull || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      final result = await widget.service.registerForEvent(
        event.id,
        join: !_isAttending,
      );
      if (!mounted) return;
      setState(() {
        _isAttending = result.isAttending;
        _attendeeCount = result.attendeeCount;
        _isSubmitting = false;
      });
      widget.onRegistrationChanged?.call(result);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.message)));
    } on EventApiException catch (error) {
      if (!mounted) return;
      setState(() {
        if (error.attendeeCount != null) {
          _attendeeCount = error.attendeeCount!;
        }
        if (error.isAttending != null) {
          _isAttending = error.isAttending!;
        }
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final auth = AuthScope.maybeOf(context);
    final maxAttendees = event.maxAttendees;
    final attendeeProgress = maxAttendees == null || maxAttendees == 0
        ? null
        : (_attendeeCount / maxAttendees).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _EventHero(
              category: event.category,
              distance: _distanceLabel,
              onBack: () => Navigator.of(context).maybePop(),
              onShare: () => _share(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.name,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Diselenggarakan oleh ${event.organizerName}',
                      style: TextStyle(color: c.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    NeoCard(
                      padding: const EdgeInsets.all(14),
                      backgroundColor: c.surface,
                      borderRadius: 13,
                      shadowOffset: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DetailInfoRow(
                            icon: Icons.access_time_rounded,
                            text: '$_dateLabel · $_timeLabel',
                          ),
                          const SizedBox(height: 9),
                          _DetailInfoRow(
                            icon: Icons.location_on_outlined,
                            text: event.location,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  maxAttendees == null
                                      ? 'Peserta: $_attendeeCount terdaftar'
                                      : 'Kuota Peserta: $_attendeeCount / '
                                            '$maxAttendees terdaftar',
                                  style: TextStyle(
                                    color: c.textPrimary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              NeoPill(
                                label: _feeLabel,
                                backgroundColor: c.category,
                              ),
                            ],
                          ),
                          if (attendeeProgress != null) ...[
                            const SizedBox(height: 10),
                            _AttendeeProgress(value: attendeeProgress),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    NeoCard(
                      padding: const EdgeInsets.all(14),
                      backgroundColor: c.surface,
                      borderRadius: 13,
                      shadowOffset: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Deskripsi & Aturan Acara',
                            style: TextStyle(
                              color: c.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            event.description.isEmpty
                                ? 'Informasi deskripsi belum tersedia.'
                                : event.description,
                            style: TextStyle(
                              color: c.textSecondary,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                          for (final item in _ruleItems) ...[
                            const SizedBox(height: 6),
                            Text(
                              '• $item',
                              style: TextStyle(
                                color: c.textSecondary,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              decoration: BoxDecoration(
                color: c.canvas,
                border: Border(top: BorderSide(color: c.border, width: 1.5)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: NeoButton(
                  label: _isSubmitting
                      ? 'Memproses...'
                      : _isAttending
                      ? 'Batalkan pendaftaran'
                      : _isFull
                      ? 'Kuota sudah penuh'
                      : auth?.isAuthenticated == true
                      ? 'Daftar Event Sekarang'
                      : 'Masuk untuk mendaftar',
                  variant: _isAttending
                      ? NeoButtonVariant.outline
                      : NeoButtonVariant.primary,
                  onPressed: _isSubmitting || _isFull
                      ? null
                      : _handleRegistration,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> get _ruleItems => [
    ..._splitItems(event.rules),
    ..._splitItems(event.preparationNotes),
  ];

  List<String> _splitItems(String value) => value
      .split(RegExp(r'[\r\n]+'))
      .map((item) => item.trim().replaceFirst(RegExp(r'^[-•]\s*'), ''))
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}

class _EventHero extends StatelessWidget {
  const _EventHero({
    required this.category,
    required this.distance,
    required this.onBack,
    required this.onShare,
  });

  final String category;
  final String distance;
  final VoidCallback onBack;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Container(
      height: 180,
      color: c.category,
      child: Stack(
        children: [
          Positioned(
            top: 12,
            left: 16,
            child: _HeroActionButton(
              tooltip: 'Kembali',
              icon: Icons.chevron_left_rounded,
              onPressed: onBack,
            ),
          ),
          Positioned(
            top: 12,
            right: 16,
            child: _HeroActionButton(
              tooltip: 'Salin detail event',
              icon: Icons.share_outlined,
              onPressed: onShare,
            ),
          ),
          Center(
            child: Icon(Icons.calendar_month_outlined, size: 56, color: c.hero),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: NeoPill(label: category)),
                const SizedBox(width: 8),
                Flexible(
                  child: NeoPill(
                    label: distance,
                    backgroundColor: c.surface,
                    foregroundColor: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroActionButton extends StatelessWidget {
  const _HeroActionButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: c.surface,
        shape: CircleBorder(side: BorderSide(color: c.border, width: 1.4)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 21, color: c.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: c.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: c.textPrimary, fontSize: 12, height: 1.4),
          ),
        ),
      ],
    );
  }
}

class _AttendeeProgress extends StatelessWidget {
  const _AttendeeProgress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: 8,
        child: LinearProgressIndicator(
          value: value,
          backgroundColor: c.surfaceAlt,
          color: c.mustard,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}
