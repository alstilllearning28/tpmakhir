import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/event_model.dart';
import '../services/notification_service.dart';
import '../controllers/currency_controller.dart';
import 'package:intl/intl.dart';

class EventController extends ChangeNotifier {
  List<EventModel> _events = [];
  Set<String> _remindedEventIds = {};
  String _selectedCategory = 'all';

  List<EventModel> get events => _events;
  String get selectedCategory => _selectedCategory;
  Set<String> get remindedEventIds => _remindedEventIds;

  EventController() {
    _loadEvents();
    _loadReminders();
  }

  void _loadEvents() {
    // Curated list of realistic upcoming Pokémon TCG events
    final now = DateTime.now().toUtc();
    _events = [
      EventModel(
        id: 'evt_001',
        title: 'Pokémon TCG World Championships 2026',
        description: 'Kompetisi tahunan terbesar untuk pemain Pokémon TCG dari seluruh dunia. Para juara regional akan bertarung untuk gelar World Champion.',
        location: 'London, UK',
        dateTimeUtc: DateTime.utc(now.year, 8, 15, 9, 0), // Aug 15 09:00 UTC
        category: 'tournament',
        organizer: 'The Pokémon Company',
        url: 'https://worlds.pokemon.com',
      ),
      EventModel(
        id: 'evt_002',
        title: 'Pokémon TCG Regional Championship Jakarta',
        description: 'Turnamen regional resmi Pokémon TCG di Jakarta. Pemenang mendapat undangan ke World Championships.',
        location: 'Jakarta Convention Center, Indonesia',
        dateTimeUtc: DateTime.utc(now.year, 7, 20, 3, 0), // Jul 20 03:00 UTC (10:00 WIB)
        category: 'tournament',
        organizer: 'Pokémon Organized Play SEA',
      ),
      EventModel(
        id: 'evt_003',
        title: 'Scarlet & Violet — Twilight Masquerade Release',
        description: 'Set terbaru Scarlet & Violet resmi dirilis. Kartu-kartu baru termasuk Ogerpon ex dan Bloodmoon Ursaluna ex.',
        location: 'Global Release',
        dateTimeUtc: DateTime.utc(now.year, 7, 12, 0, 0),
        category: 'official',
        organizer: 'The Pokémon Company',
      ),
      EventModel(
        id: 'evt_004',
        title: 'Pokémon TCG League Challenge Surabaya',
        description: 'League Challenge lokal di Surabaya. Cocok untuk pemain baru maupun berpengalaman. Hadiah promo card eksklusif!',
        location: 'Card Galaxy Store, Surabaya',
        dateTimeUtc: DateTime.utc(now.year, now.month, now.day + 7, 5, 0), // Next week 12:00 WIB
        category: 'community',
        organizer: 'Card Galaxy Surabaya',
      ),
      EventModel(
        id: 'evt_005',
        title: 'Pokémon TCG Cup London 2026',
        description: 'Turnamen spesial di London dengan format Standard. Open registration untuk semua pemain. Hadiah utama: Travel award ke Worlds.',
        location: 'ExCeL London, UK',
        dateTimeUtc: DateTime.utc(now.year, 9, 5, 10, 0), // Sep 5 10:00 UTC (London time)
        category: 'tournament',
        organizer: 'Pokémon UK',
        url: 'https://pokemon.co.uk/events',
      ),
      EventModel(
        id: 'evt_006',
        title: 'Pokémon Day Celebration Event',
        description: 'Perayaan Pokémon Day dengan berbagai aktivitas: turnamen fun, trading session, dan workshop deck building.',
        location: 'Pokémon Center Online',
        dateTimeUtc: DateTime.utc(now.year + 1, 2, 27, 0, 0),
        category: 'official',
        organizer: 'The Pokémon Company',
      ),
      EventModel(
        id: 'evt_007',
        title: 'TCG Community Meetup Bandung',
        description: 'Meetup komunitas TCG Bandung. Bawa deck kamu dan bermain dengan sesama kolektor! Free entry.',
        location: 'Braga City Walk, Bandung',
        dateTimeUtc: DateTime.utc(now.year, now.month, now.day + 14, 6, 0), // 2 weeks from now 13:00 WIB
        category: 'community',
        organizer: 'Pokémon TCG Bandung Community',
      ),
      EventModel(
        id: 'evt_008',
        title: 'Pokémon TCG Special League Cup Bali',
        description: 'Turnamen League Cup spesial di Bali. Format: Standard. Pemenang mendapatkan Championship Points.',
        location: 'Card Haven Bali, Denpasar',
        dateTimeUtc: DateTime.utc(now.year, now.month, now.day + 21, 4, 0), // 3 weeks 11:00 WIB
        category: 'tournament',
        organizer: 'Card Haven Bali',
      ),
    ];

    // Sort by date
    _events.sort((a, b) => a.dateTimeUtc.compareTo(b.dateTimeUtc));
    notifyListeners();
  }

  Future<void> _loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final reminderList = prefs.getStringList('event_reminders') ?? [];
    _remindedEventIds = reminderList.toSet();
    notifyListeners();
  }

  Future<void> _saveReminders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('event_reminders', _remindedEventIds.toList());
  }

  /// Get upcoming events only
  List<EventModel> getUpcomingEvents() {
    return _events.where((e) => e.isUpcoming).toList();
  }

  /// Get filtered events by category
  List<EventModel> getFilteredEvents() {
    final upcoming = getUpcomingEvents();
    if (_selectedCategory == 'all') return upcoming;
    return upcoming.where((e) => e.category == _selectedCategory).toList();
  }

  /// Set category filter
  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  /// Convert event time to a specific timezone
  static String formatEventTimeForZone(DateTime utcTime, String zone) {
    final offset = CurrencyController.timezoneOffsets[zone] ?? 0;
    final localTime = utcTime.add(Duration(hours: offset));
    return DateFormat('dd MMM yyyy, HH:mm').format(localTime);
  }

  /// Get event time in user's local timezone
  static String formatEventTimeLocal(DateTime utcTime) {
    final localTime = utcTime.toLocal();
    return DateFormat('dd MMM yyyy, HH:mm').format(localTime);
  }

  /// Get time remaining as readable string
  static String getTimeRemaining(Duration duration) {
    if (duration.isNegative) return 'Sudah berlalu';
    if (duration.inDays > 30) {
      final months = (duration.inDays / 30).floor();
      return '$months bulan lagi';
    }
    if (duration.inDays > 0) return '${duration.inDays} hari lagi';
    if (duration.inHours > 0) return '${duration.inHours} jam lagi';
    if (duration.inMinutes > 0) return '${duration.inMinutes} menit lagi';
    return 'Segera!';
  }

  /// Check if event has reminder set
  bool hasReminder(String eventId) => _remindedEventIds.contains(eventId);

  /// Toggle reminder for an event
  Future<void> toggleReminder(EventModel event) async {
    if (_remindedEventIds.contains(event.id)) {
      // Remove reminder
      _remindedEventIds.remove(event.id);
      await NotificationService.cancelNotification(event.id.hashCode);
    } else {
      // Set reminder — 1 hour before event
      final reminderTime = event.dateTimeUtc.toLocal().subtract(const Duration(hours: 1));
      _remindedEventIds.add(event.id);

      final localTimeStr = formatEventTimeLocal(event.dateTimeUtc);
      await NotificationService.scheduleNotification(
        id: event.id.hashCode,
        title: '🏆 ${event.title}',
        body: 'Event dimulai dalam 1 jam! ($localTimeStr)',
        scheduledTime: reminderTime,
      );
    }

    await _saveReminders();
    notifyListeners();
  }
}
