class Event {
  const Event({
    required this.id,
    required this.name,
    required this.category,
    this.organizerName = 'Penyelenggara',
    this.description = '',
    this.rules = '',
    this.preparationNotes = '',
    required this.date,
    required this.time,
    required this.endTime,
    required this.location,
    required this.registrationFee,
    required this.maxAttendees,
    required this.attendeeCount,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String name;
  final String category;
  final String organizerName;
  final String description;
  final String rules;
  final String preparationNotes;
  final DateTime date;
  final String time;
  final String? endTime;
  final String location;
  final double registrationFee;
  final int? maxAttendees;
  final int attendeeCount;
  final double? latitude;
  final double? longitude;

  bool get hasCoordinates => latitude != null && longitude != null;

  factory Event.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final rawDate = json['date'];
    final parsedDate = rawDate is String ? DateTime.tryParse(rawDate) : null;
    final latitude = _optionalDouble(json['latitude'], 'latitude');
    final longitude = _optionalDouble(json['longitude'], 'longitude');

    if (id is! String || id.isEmpty || parsedDate == null) {
      throw const FormatException('Event is missing a valid id or date.');
    }
    if ((latitude == null) != (longitude == null) ||
        (latitude != null &&
            (latitude < -90 ||
                latitude > 90 ||
                longitude! < -180 ||
                longitude > 180))) {
      throw const FormatException('Event has invalid coordinates.');
    }

    return Event(
      id: id,
      name: _requiredString(json['name'], 'name'),
      category: _requiredString(json['category'], 'category'),
      organizerName: _optionalString(json['organizer_name']) ?? 'Penyelenggara',
      description: _optionalString(json['description']) ?? '',
      rules: _optionalString(json['rules']) ?? '',
      preparationNotes: _optionalString(json['preparation_notes']) ?? '',
      date: parsedDate,
      time: _requiredString(json['time'], 'time'),
      endTime: _optionalString(json['end_time']),
      location: _requiredString(json['location'], 'location'),
      registrationFee: _requiredDouble(
        json['registration_fee'],
        'registration_fee',
      ),
      maxAttendees: _optionalInt(json['max_attendees'], 'max_attendees'),
      attendeeCount: _requiredInt(json['attendee_count'], 'attendee_count'),
      latitude: latitude,
      longitude: longitude,
    );
  }
}

String _requiredString(Object? value, String field) {
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Event is missing a valid $field.');
  }
  return value.trim();
}

String? _optionalString(Object? value) {
  if (value == null) return null;
  if (value is! String) throw const FormatException('Invalid event time.');
  return value;
}

double _requiredDouble(Object? value, String field) {
  final parsed = _optionalDouble(value, field);
  if (parsed == null) throw FormatException('Event is missing $field.');
  return parsed;
}

double? _optionalDouble(Object? value, String field) {
  if (value == null) return null;
  final parsed = value is num ? value.toDouble() : double.tryParse('$value');
  if (parsed == null || !parsed.isFinite) {
    throw FormatException('Event has an invalid $field.');
  }
  return parsed;
}

int _requiredInt(Object? value, String field) {
  final parsed = _optionalInt(value, field);
  if (parsed == null) throw FormatException('Event is missing $field.');
  return parsed;
}

int? _optionalInt(Object? value, String field) {
  if (value == null) return null;
  final parsed = value is int ? value : int.tryParse('$value');
  if (parsed == null) throw FormatException('Event has an invalid $field.');
  return parsed;
}
