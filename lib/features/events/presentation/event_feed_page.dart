import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event_filter.dart';
import 'package:eventpass/features/events/presentation/event_controllers.dart';
import 'package:eventpass/features/events/presentation/widgets/event_card.dart';
import 'package:eventpass/shared/storage/prefs_service.dart';

/// Discover tab displaying searchable, filterable upcoming campus events.
class EventFeedPage extends ConsumerStatefulWidget {
  const EventFeedPage({super.key});

  @override
  ConsumerState<EventFeedPage> createState() => _EventFeedPageState();
}

class _EventFeedPageState extends ConsumerState<EventFeedPage> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () {
      if (mounted) {
        ref.read(eventFilterProvider.notifier).setQuery(value);
      }
    });
  }

  void _clearFilters() {
    _debounce?.cancel();
    _searchController.clear();
    ref.read(eventFilterProvider.notifier).clearAll();
  }

  String _datePresetLabel(AppLocalizations l10n, EventDatePreset preset) {
    return switch (preset) {
      EventDatePreset.all => l10n.filterAllDates,
      EventDatePreset.today => l10n.filterToday,
      EventDatePreset.thisWeek => l10n.filterThisWeek,
      EventDatePreset.thisMonth => l10n.filterThisMonth,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final filter = ref.watch(eventFilterProvider);
    final feedAsync = ref.watch(eventFeedProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.discover),
        actions: [
          if (filter.hasActiveFilters)
            TextButton(
              onPressed: _clearFilters,
              child: Text(l10n.clearFilters),
            ),
          IconButton(
            tooltip: l10n.toggleTheme,
            onPressed: () {
              ref
                  .read(themeModeProvider.notifier)
                  .toggleLightDark(currentBrightness: theme.brightness);
            },
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.searchEventsHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: filter.query.isNotEmpty
                    ? IconButton(
                        tooltip: l10n.clearSearch,
                        onPressed: () {
                          _debounce?.cancel();
                          _searchController.clear();
                          ref.read(eventFilterProvider.notifier).setQuery('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: FilterChip(
                    label: Text(l10n.allCategories),
                    selected: filter.category == null,
                    onSelected: (_) {
                      ref
                          .read(eventFilterProvider.notifier)
                          .selectCategory(null);
                    },
                  ),
                ),
                for (final category in EventCategory.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FilterChip(
                      avatar: Icon(category.icon, size: 16),
                      label: Text(localizedCategoryLabel(l10n, category)),
                      selected: filter.category == category,
                      onSelected: (_) {
                        ref
                            .read(eventFilterProvider.notifier)
                            .selectCategory(category);
                      },
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final preset in EventDatePreset.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(_datePresetLabel(l10n, preset)),
                      selected: filter.datePreset == preset,
                      onSelected: (_) {
                        ref
                            .read(eventFilterProvider.notifier)
                            .setDatePreset(preset);
                      },
                    ),
                  ),
                FilterChip(
                  avatar: const Icon(Icons.event_seat_outlined, size: 16),
                  label: Text(l10n.availableOnly),
                  selected: filter.availableOnly,
                  onSelected: (_) {
                    ref
                        .read(eventFilterProvider.notifier)
                        .toggleAvailableOnly();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(eventFeedProvider.notifier).refresh(),
              child: feedAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 48,
                      color: colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      error.toString(),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: FilledButton.icon(
                        onPressed: () =>
                            ref.read(eventFeedProvider.notifier).refresh(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(l10n.retry),
                      ),
                    ),
                  ],
                ),
                data: (events) {
                  if (events.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(32),
                      children: [
                        const SizedBox(height: 48),
                        Icon(
                          Icons.event_busy_rounded,
                          size: 56,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.noEventsFound,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.noEventsHint,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (filter.hasActiveFilters) ...[
                          const SizedBox(height: 16),
                          Center(
                            child: OutlinedButton(
                              onPressed: _clearFilters,
                              child: Text(l10n.clearFilters),
                            ),
                          ),
                        ],
                      ],
                    );
                  }

                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: events.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final event = events[index];
                      return EventCard(
                        key: ValueKey(event.id),
                        event: event,
                        onTap: () => context.push('/events/${event.id}'),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
