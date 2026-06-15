import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/controllers/event_controller.dart';
import 'package:pokedexapp/controllers/currency_controller.dart';
import 'package:pokedexapp/models/event_model.dart';

class EventPage extends StatefulWidget {
  const EventPage({super.key});

  @override
  State<EventPage> createState() => _EventPageState();
}

class _EventPageState extends State<EventPage> {
  late Timer _timer;
  String _selectedTimezone = 'WIB';

  @override
  void initState() {
    super.initState();
    // Refresh every minute to update countdown
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Events & Turnamen',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF131313),
              Color(0xFF1A1528),
              Color(0xFF13131B),
            ],
          ),
        ),
        child: SafeArea(
          child: Consumer<EventController>(
            builder: (context, eventCtrl, _) {
              final filteredEvents = eventCtrl.getFilteredEvents();

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    _buildHeader(),
                    const SizedBox(height: 20),

                    // Timezone selector
                    _buildTimezoneSelector(),
                    const SizedBox(height: 20),

                    // Category filters
                    _buildCategoryFilters(eventCtrl),
                    const SizedBox(height: 16),

                    // Event list
                    if (filteredEvents.isEmpty)
                      _buildEmptyState()
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredEvents.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          return _buildEventCard(eventCtrl, filteredEvents[index]);
                        },
                      ),
                    const SizedBox(height: 32),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return GlassCard(
      borderColor: AppTheme.primary.withValues(alpha: 0.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.emoji_events, color: AppTheme.primary, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pokémon TCG Events',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Turnamen, rilis set, dan event komunitas',
                      style: TextStyle(
                        color: AppTheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Current local time
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.access_time, size: 16, color: AppTheme.tertiary),
                const SizedBox(width: 8),
                Text(
                  'Waktu Lokal: ${DateFormat('HH:mm · EEEE, d MMMM yyyy').format(DateTime.now())}',
                  style: const TextStyle(fontSize: 12, color: AppTheme.tertiary),
                ),
                const SizedBox(width: 4),
                Text(
                  '(${DateTime.now().timeZoneName})',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimezoneSelector() {
    final timezones = ['WIB', 'WITA', 'WIT', 'London (GMT)'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'TAMPILKAN WAKTU DALAM',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: timezones.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final tz = timezones[index];
              final isSelected = tz == _selectedTimezone;
              return GestureDetector(
                onTap: () => setState(() => _selectedTimezone = tz),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppTheme.primary.withValues(alpha: 0.2) : AppTheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? AppTheme.primary : AppTheme.outlineVariant.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    tz,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? AppTheme.primary : AppTheme.onSurfaceVariant,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryFilters(EventController eventCtrl) {
    final categories = [
      {'key': 'all', 'label': 'Semua', 'icon': Icons.apps},
      {'key': 'tournament', 'label': 'Turnamen', 'icon': Icons.emoji_events},
      {'key': 'official', 'label': 'Official', 'icon': Icons.star},
      {'key': 'community', 'label': 'Komunitas', 'icon': Icons.people},
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = eventCtrl.selectedCategory == cat['key'];
          return GestureDetector(
            onTap: () => eventCtrl.setCategory(cat['key'] as String),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.tertiary.withValues(alpha: 0.2) : AppTheme.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppTheme.tertiary : AppTheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    cat['icon'] as IconData,
                    size: 14,
                    color: isSelected ? AppTheme.tertiary : AppTheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    cat['label'] as String,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? AppTheme.tertiary : AppTheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEventCard(EventController eventCtrl, EventModel event) {
    final offset = CurrencyController.timezoneOffsets[_selectedTimezone] ?? 7;
    final eventTimeInZone = event.getTimeInOffset(offset);
    final formattedTime = DateFormat('dd MMM yyyy, HH:mm').format(eventTimeInZone);
    final timeRemaining = EventController.getTimeRemaining(event.timeUntil);
    final hasReminder = eventCtrl.hasReminder(event.id);

    // Category color
    Color categoryColor;
    switch (event.category) {
      case 'tournament':
        categoryColor = Colors.orangeAccent;
        break;
      case 'official':
        categoryColor = AppTheme.primary;
        break;
      default:
        categoryColor = AppTheme.tertiary;
    }

    return GlassCard(
      borderColor: categoryColor.withValues(alpha: 0.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: category badge + reminder button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: categoryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: categoryColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(event.categoryIcon, style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    Text(
                      event.categoryLabel,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: categoryColor,
                      ),
                    ),
                  ],
                ),
              ),
              // Time remaining badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  timeRemaining,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: event.timeUntil.inDays <= 7 ? Colors.orangeAccent : AppTheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Title
          Text(
            event.title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),

          // Description
          Text(
            event.description,
            style: TextStyle(
              color: AppTheme.onSurfaceVariant,
              fontSize: 13,
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),

          // Location
          Row(
            children: [
              const Icon(Icons.location_on, size: 14, color: AppTheme.primary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  event.location,
                  style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // Organizer
          if (event.organizer != null)
            Row(
              children: [
                const Icon(Icons.business, size: 14, color: AppTheme.primary),
                const SizedBox(width: 4),
                Text(
                  event.organizer!,
                  style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                ),
              ],
            ),
          const SizedBox(height: 12),

          // Time display with timezone
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 16, color: AppTheme.tertiary),
                    const SizedBox(width: 6),
                    Text(
                      'Waktu $_selectedTimezone',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.tertiary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  formattedTime,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                // Show in other timezones
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: CurrencyController.timezoneOffsets.entries
                      .where((e) => e.key != _selectedTimezone)
                      .map((e) {
                    final time = event.getTimeInOffset(e.value);
                    final timeStr = DateFormat('HH:mm').format(time);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${e.key}: $timeStr',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => eventCtrl.toggleReminder(event),
                  icon: Icon(
                    hasReminder ? Icons.notifications_active : Icons.notification_add,
                    size: 18,
                  ),
                  label: Text(hasReminder ? 'Hapus Pengingat' : 'Set Pengingat'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: hasReminder ? AppTheme.tertiaryContainer : AppTheme.primary,
                    foregroundColor: hasReminder ? AppTheme.onTertiaryContainer : AppTheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Icon(Icons.event_busy, size: 64, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(
              'Tidak ada event untuk kategori ini',
              style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5)),
            ),
          ],
        ),
      ),
    );
  }
}
