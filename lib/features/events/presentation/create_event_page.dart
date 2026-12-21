import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/events/application/event_repository.dart';
import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/domain/event_exception.dart';
import 'package:eventpass/features/events/presentation/event_controllers.dart';
import 'package:eventpass/features/events/presentation/widgets/event_card.dart';
import 'package:eventpass/shared/hardware/media_upload_service.dart';
import 'package:eventpass/shared/ui/premium_widgets.dart';
import 'package:eventpass/shared/ui/primary_button.dart';

/// Organizer form for creating a new event or editing an existing one.
class CreateEventPage extends ConsumerStatefulWidget {
  const CreateEventPage({
    super.key,
    this.eventId,
  });

  final String? eventId;

  bool get isEditing => eventId != null;

  @override
  ConsumerState<CreateEventPage> createState() => _CreateEventPageState();
}

class _CreateEventPageState extends ConsumerState<CreateEventPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _venueController = TextEditingController();
  final _capacityController = TextEditingController(text: '50');
  final _bannerUrlController = TextEditingController();

  EventCategory _category = EventCategory.tech;
  DateTime _startTime = DateTime.now()
      .add(const Duration(days: 1))
      .copyWith(minute: 0, second: 0, millisecond: 0, microsecond: 0);
  DateTime? _endTime;
  bool _hydrated = false;
  bool _uploadingBanner = false;
  int _minCapacity = 1;
  Event? _loadedEvent;

  Future<void> _pickAndUploadBanner(ImageSource source) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _uploadingBanner = true);
    try {
      final url = await ref
          .read(mediaUploadServiceProvider)
          .pickAndUpload(source);
      if (!mounted) return;
      if (url != null) {
        setState(() => _bannerUrlController.text = url);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.photoUploadedNotice)),
        );
      }
    } on MediaUploadException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err.message),
          action: err.permanentlyDenied
              ? SnackBarAction(
                  label: l10n.openSettings,
                  onPressed: openAppSettings,
                )
              : null,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _uploadingBanner = false);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _venueController.dispose();
    _capacityController.dispose();
    _bannerUrlController.dispose();
    super.dispose();
  }

  void _hydrateFromEvent(Event event) {
    if (_hydrated) return;
    _hydrated = true;
    _loadedEvent = event;
    _titleController.text = event.title;
    _descriptionController.text = event.description;
    _venueController.text = event.venue;
    _capacityController.text = event.capacity.toString();
    _bannerUrlController.text = event.bannerUrl ?? '';
    _category = event.category;
    _startTime = event.startTime.toLocal();
    _endTime = event.endTime?.toLocal();
    _minCapacity = event.bookedCount > 1 ? event.bookedCount : 1;
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = isStart
        ? _startTime
        : (_endTime ?? _startTime.add(const Duration(hours: 2)));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;

    final combined = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    setState(() {
      if (isStart) {
        _startTime = combined;
        if (_endTime != null && !_endTime!.isAfter(_startTime)) {
          _endTime = null;
        }
      } else {
        _endTime = combined;
      }
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_endTime != null && !_endTime!.isAfter(_startTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.endTimeAfterStartError)),
      );
      return;
    }

    final capacity = int.parse(_capacityController.text.trim());
    final notifier = ref.read(eventMutationControllerProvider.notifier);

    if (widget.isEditing) {
      final bannerText = _bannerUrlController.text.trim();
      final updated = await notifier.updateEvent(
        UpdateEventParams(
          eventId: widget.eventId!,
          title: _titleController.text,
          description: _descriptionController.text,
          category: _category,
          venue: _venueController.text,
          startTime: _startTime,
          endTime: _endTime,
          clearEndTime: _endTime == null,
          capacity: capacity,
          bannerUrl: bannerText.isEmpty ? null : bannerText,
          clearBannerUrl: bannerText.isEmpty,
        ),
      );
      if (!mounted) return;
      if (updated != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.eventUpdatedNotice)),
        );
        context.pop();
      } else {
        _showMutationError(l10n);
      }
    } else {
      final created = await notifier.createEvent(
        CreateEventParams(
          title: _titleController.text,
          description: _descriptionController.text,
          category: _category,
          venue: _venueController.text,
          startTime: _startTime,
          endTime: _endTime,
          capacity: capacity,
          bannerUrl: _bannerUrlController.text,
        ),
      );
      if (!mounted) return;
      if (created != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.eventCreatedNotice)),
        );
        context.pop();
      } else {
        _showMutationError(l10n);
      }
    }
  }

  Future<void> _confirmCancelEvent() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cancelEvent),
        content: Text(l10n.cancelEventConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await ref
        .read(eventMutationControllerProvider.notifier)
        .cancelEvent(widget.eventId!);
    if (!mounted) return;
    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.eventCancelledNotice)),
      );
      context.pop();
    } else {
      _showMutationError(l10n);
    }
  }

  Future<void> _confirmDeleteEvent() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteEvent),
        content: Text(l10n.deleteEventConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final deleted = await ref
        .read(eventMutationControllerProvider.notifier)
        .deleteEvent(widget.eventId!);
    if (!mounted) return;
    if (deleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.eventDeletedNotice)),
      );
      context.go('/organizer');
    } else {
      _showMutationError(l10n);
    }
  }

  void _showMutationError(AppLocalizations l10n) {
    final err = ref.read(eventMutationControllerProvider).error;
    final msg = err is EventException ? err.message : l10n.actionFailed;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isSubmitting = ref.watch(eventMutationControllerProvider).isLoading;

    if (widget.isEditing) {
      final eventAsync = ref.watch(eventDetailsProvider(widget.eventId!));
      return eventAsync.when(
        loading: () => AmbientGlowBackdrop(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(title: Text(l10n.editEvent)),
            body: const EventPassLoadingState(),
          ),
        ),
        error: (err, _) => AmbientGlowBackdrop(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(title: Text(l10n.editEvent)),
            body: Center(child: Text(err.toString())),
          ),
        ),
        data: (event) {
          _hydrateFromEvent(event);
          return _buildForm(context, l10n, isSubmitting: isSubmitting);
        },
      );
    }

    return _buildForm(context, l10n, isSubmitting: isSubmitting);
  }

  Widget _buildForm(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isSubmitting,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AmbientGlowBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(widget.isEditing ? l10n.editEvent : l10n.createEvent),
        ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.eventTitle,
                  prefixIcon: const Icon(Icons.title_rounded),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) return l10n.fieldRequired;
                  if (trimmed.length < 3) return l10n.titleTooShort;
                  return null;
                },
              ),
              const SizedBox(height: 14),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: l10n.category,
                  contentPadding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final cat in EventCategory.values) ...[
                      Builder(
                        builder: (context) {
                          final accent = cat.accentColor(colorScheme);
                          final isSelected = _category == cat;
                          return ChoiceChip(
                            showCheckmark: false,
                            avatar: Icon(
                              cat.icon,
                              size: 16,
                              color: isSelected
                                  ? accent
                                  : colorScheme.onSurfaceVariant,
                            ),
                            label: Text(localizedCategoryLabel(l10n, cat)),
                            selected: isSelected,
                            selectedColor: accent.withValues(alpha: 0.16),
                            side: BorderSide(
                              color: isSelected
                                  ? accent
                                  : colorScheme.outlineVariant,
                            ),
                            labelStyle: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? accent
                                  : colorScheme.onSurface,
                            ),
                            onSelected: (_) => setState(() => _category = cat),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _venueController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.venue,
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) return l10n.fieldRequired;
                  if (trimmed.length < 2) return l10n.fieldTooShort;
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDateTime(isStart: true),
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text(
                        formatEventDateTime(context, _startTime),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDateTime(isStart: false),
                      icon: const Icon(Icons.timelapse_rounded),
                      label: Text(
                        _endTime != null
                            ? formatEventDateTime(context, _endTime!)
                            : l10n.endTimeOptional,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (_endTime != null) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: l10n.clear,
                      onPressed: () => setState(() => _endTime = null),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _capacityController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.capacity,
                  prefixIcon: const Icon(Icons.groups_outlined),
                ),
                validator: (value) {
                  final parsed = int.tryParse(value?.trim() ?? '');
                  if (parsed == null || parsed < 1) {
                    return l10n.capacityInvalid;
                  }
                  if (parsed < _minCapacity) {
                    return l10n.capacityBelowBooked(_minCapacity);
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.eventBanner,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_bannerUrlController.text.trim().isNotEmpty) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            height: 120,
                            width: double.infinity,
                            child: Image.network(
                              _bannerUrlController.text.trim(),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: colorScheme.surfaceContainerHighest,
                                child: const Center(
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _uploadingBanner
                                  ? null
                                  : () => _pickAndUploadBanner(
                                        ImageSource.camera,
                                      ),
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: Text(
                                l10n.camera,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _uploadingBanner
                                  ? null
                                  : () => _pickAndUploadBanner(
                                        ImageSource.gallery,
                                      ),
                              icon: const Icon(Icons.photo_library_outlined),
                              label: Text(
                                l10n.gallery,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_uploadingBanner) ...[
                        const SizedBox(height: 10),
                        const EventPassShimmerLoader(width: double.infinity),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _bannerUrlController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.bannerUrlOptional,
                  prefixIcon: const Icon(Icons.image_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                minLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.description,
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) return l10n.fieldRequired;
                  if (trimmed.length < 10) return l10n.descriptionTooShort;
                  return null;
                },
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: widget.isEditing ? l10n.saveChanges : l10n.publishEvent,
                icon: widget.isEditing
                    ? Icons.save_outlined
                    : Icons.publish_rounded,
                isLoading: isSubmitting,
                onPressed: _submit,
              ),
              if (widget.isEditing) ...[
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  l10n.dangerZone,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                if (_loadedEvent != null && !_loadedEvent!.isCancelled) ...[
                  OutlinedButton.icon(
                    onPressed: isSubmitting ? null : _confirmCancelEvent,
                    icon: const Icon(Icons.cancel_outlined),
                    label: Text(l10n.cancelEvent),
                  ),
                  const SizedBox(height: 10),
                ],
                OutlinedButton.icon(
                  onPressed: isSubmitting ? null : _confirmDeleteEvent,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(l10n.deleteEvent),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    );
  }
}
