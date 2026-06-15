class EventModel {
  final String id;
  final String title;
  final String description;
  final String location;
  final DateTime dateTimeUtc;
  final String category; // 'tournament', 'official', 'community'
  final String? imageIcon;
  final String? url;
  final String? organizer;

  EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.dateTimeUtc,
    required this.category,
    this.imageIcon,
    this.url,
    this.organizer,
  });

  /// Check if event is upcoming
  bool get isUpcoming => dateTimeUtc.isAfter(DateTime.now().toUtc());

  /// Get event time in a specific timezone offset (hours from UTC)
  DateTime getTimeInOffset(int offsetHours) {
    return dateTimeUtc.add(Duration(hours: offsetHours));
  }

  /// Get time remaining until event
  Duration get timeUntil => dateTimeUtc.difference(DateTime.now().toUtc());

  /// Get category icon
  String get categoryIcon {
    switch (category) {
      case 'tournament':
        return '🏆';
      case 'official':
        return '⭐';
      case 'community':
        return '👥';
      default:
        return '📅';
    }
  }

  /// Get category label
  String get categoryLabel {
    switch (category) {
      case 'tournament':
        return 'TOURNAMENT';
      case 'official':
        return 'OFFICIAL';
      case 'community':
        return 'COMMUNITY';
      default:
        return 'EVENT';
    }
  }
}
