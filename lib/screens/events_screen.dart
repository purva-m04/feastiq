import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/events_provider.dart';
import '../models/event_model.dart';
import '../widgets/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'event_detail_screen.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  late AnimationController _fabAnim;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(
            () => setState(() => _query = _searchController.text));
    _fabAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _fabAnim.dispose();
    super.dispose();
  }

  void _openForm({EventModel? event}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EventFormSheet(event: event),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<EventsProvider>(
      builder: (context, provider, _) {
        final filtered = provider.search(_query);

        return Scaffold(
          backgroundColor: AppColors.background,
          body: RefreshIndicator(
            color: AppColors.accent,
            onRefresh: provider.refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // ── Header ────────────────────────────────────────────
                SliverToBoxAdapter(
                  child: _EventsHeader(
                    count: provider.events.length,
                  ),
                ),

                // ── Search ────────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: _SearchBar(controller: _searchController),
                  ),
                ),

                // ── List ──────────────────────────────────────────────
                if (filtered.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _query.isEmpty
                          ? const _EmptyEventsSlot()
                          : const _NoResultsSlot(),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (context, i) {
                        final event = filtered[i];
                        return Padding(
                          padding:
                          const EdgeInsets.fromLTRB(24, 0, 24, 14),
                          child: _EventCard(
                            event: event,
                            index: i,
                            onTap: () => Navigator.push(
                              context,
                              _pageRoute(
                                  EventDetailScreen(event: event)),
                            ),
                            onEdit: () => _openForm(event: event),
                            onDelete: () async {
                              final ok = await confirmDelete(
                                  context, event.title);
                              if (ok && context.mounted) {
                                await provider.removeEvent(event.id!);
                                if (context.mounted) {
                                  showAppSnackBar(context,
                                      '${event.title} deleted');
                                }
                              }
                            },
                          ),
                        );
                      },
                      childCount: filtered.length,
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          ),

          // ── FAB ───────────────────────────────────────────────────
          floatingActionButton: ScaleTransition(
            scale: CurvedAnimation(
                parent: _fabAnim, curve: Curves.elasticOut),
            child: FloatingActionButton.extended(
              backgroundColor: AppColors.ink,
              foregroundColor: Colors.white,
              elevation: 0,
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                'New Event',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  PageRoute _pageRoute(Widget page) => PageRouteBuilder(
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, anim, __, child) => FadeTransition(
      opacity: anim,
      child: child,
    ),
    transitionDuration: const Duration(milliseconds: 300),
  );
}

// ── Events Header ─────────────────────────────────────────────────────────

class _EventsHeader extends StatelessWidget {
  final int count;
  const _EventsHeader({required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 64, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'EVENTS',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 10,
              letterSpacing: 3.0,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                'Your',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                  letterSpacing: -1.0,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'gatherings.',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink.withOpacity(0.25),
                  letterSpacing: -1.0,
                  height: 1.0,
                ),
              ),
            ],
          ),
          if (count > 0) ...[
            const SizedBox(height: 10),
            Text(
              '$count event${count == 1 ? '' : 's'} planned',
              style: const TextStyle(
                fontFamily: 'Georgia',
                fontSize: 13,
                color: AppColors.textMuted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Search Bar ────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  const _SearchBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: const TextStyle(
        fontFamily: 'Georgia',
        fontSize: 14,
        color: AppColors.ink,
      ),
      decoration: InputDecoration(
        hintText: 'Search by title, venue, city…',
        hintStyle: const TextStyle(
          fontFamily: 'Georgia',
          color: AppColors.textMuted,
          fontSize: 14,
          fontStyle: FontStyle.italic,
        ),
        prefixIcon: const Icon(Icons.search_rounded,
            color: AppColors.textMuted, size: 20),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
          icon: const Icon(Icons.close_rounded,
              color: AppColors.textMuted, size: 18),
          onPressed: controller.clear,
        )
            : null,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
          const BorderSide(color: AppColors.border, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
          const BorderSide(color: AppColors.border, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
          const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}

// ── Event Card ────────────────────────────────────────────────────────────

class _EventCard extends StatelessWidget {
  final EventModel event;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _EventCard({
    required this.event,
    required this.index,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  // Alternating accent colors for visual rhythm
  Color _accentColor() {
    final colors = [
      AppColors.accentLight,
      AppColors.lavender,
      AppColors.mint,
      AppColors.butter,
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: Row(
            children: [
              // Left color bar
              Container(
                width: 5,
                height: 90,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    bottomLeft: Radius.circular(18),
                  ),
                ),
              ),

              // Icon block
              Container(
                width: 54,
                height: 90,
                color: _accentColor(),
                alignment: Alignment.center,
                child: Text(
                  _typeEmoji(event.type),
                  style: const TextStyle(fontSize: 22),
                ),
              ),

              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${event.type} · ${event.date}',
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Text(
                        '${event.venue}, ${event.city}',
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 12,
                          color: AppColors.textMuted,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _Pill('${event.guestCount} guests'),
                          const SizedBox(width: 6),
                          _Pill('₹${_fmt(event.budget)}'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Menu
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded,
                    color: AppColors.textMuted, size: 18),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit',
                          style: TextStyle(fontFamily: 'Georgia'))),
                  PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete',
                          style: TextStyle(
                              fontFamily: 'Georgia',
                              color: AppColors.danger))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _typeEmoji(String type) {
    switch (type.toLowerCase()) {
      case 'birthday': return '🎂';
      case 'wedding': return '💍';
      case 'college event': return '🎓';
      case 'office party': return '🏢';
      case 'family function': return '👨‍👩‍👧';
      case 'anniversary': return '🥂';
      case 'festival': return '🪔';
      default: return '🎉';
    }
  }

  String _fmt(double v) {
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}

class _Pill extends StatelessWidget {
  final String label;
  const _Pill(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceWarm,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Georgia',
          fontSize: 10,
          color: AppColors.textSecondary,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

// ── Empty States ──────────────────────────────────────────────────────────

class _EmptyEventsSlot extends StatelessWidget {
  const _EmptyEventsSlot();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border, width: 0.5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Text('🎉', style: TextStyle(fontSize: 36)),
          SizedBox(height: 16),
          Text(
            'No events yet',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Tap "New Event" to plan\nyour first gathering.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 13,
              color: AppColors.textMuted,
              fontStyle: FontStyle.italic,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoResultsSlot extends StatelessWidget {
  const _NoResultsSlot();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border, width: 0.5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off_rounded,
              color: AppColors.textMuted, size: 32),
          SizedBox(height: 12),
          Text(
            'No matching events',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Try a different search term.',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 13,
              color: AppColors.textMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Event Form Sheet ──────────────────────────────────────────────────────

class EventFormSheet extends StatefulWidget {
  final EventModel? event;
  const EventFormSheet({super.key, this.event});

  @override
  State<EventFormSheet> createState() => _EventFormSheetState();
}

class _EventFormSheetState extends State<EventFormSheet> {
  final _titleCtrl  = TextEditingController();
  final _venueCtrl  = TextEditingController();
  final _guestsCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController();
  final _cityCtrl   = TextEditingController();

  String _type = 'Birthday';
  DateTime _date = DateTime.now();
  bool _saving = false;

  String? _titleErr, _venueErr, _guestsErr, _budgetErr, _cityErr;

  final List<String> _eventTypes = [
    'Birthday', 'Wedding', 'College Event', 'Office Party',
    'Family Function', 'Anniversary', 'Festival', 'Other',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.event != null) {
      final e = widget.event!;
      _titleCtrl.text  = e.title;
      _venueCtrl.text  = e.venue;
      _guestsCtrl.text = e.guestCount.toString();
      _budgetCtrl.text = e.budget.toStringAsFixed(0);
      _cityCtrl.text   = e.city;
      _type = e.type;
      _date = DateTime.tryParse(e.date) ?? DateTime.now();
    }
  }

  @override
  void dispose() {
    for (final c in [_titleCtrl, _venueCtrl, _guestsCtrl, _budgetCtrl, _cityCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validate() {
    setState(() {
      _titleErr  = _titleCtrl.text.trim().isEmpty ? 'Required' : null;
      _venueErr  = _venueCtrl.text.trim().isEmpty ? 'Required' : null;
      _cityErr   = _cityCtrl.text.trim().isEmpty  ? 'Required' : null;
      _guestsErr = int.tryParse(_guestsCtrl.text.trim()) == null ? 'Enter a number' : null;
      _budgetErr = double.tryParse(_budgetCtrl.text.trim()) == null ? 'Enter an amount' : null;
    });
    return [_titleErr, _venueErr, _cityErr, _guestsErr, _budgetErr].every((e) => e == null);
  }

  Future<void> _save() async {
    if (!_validate()) return;
    setState(() => _saving = true);

    final event = EventModel(
      id:         widget.event?.id,
      title:      _titleCtrl.text.trim(),
      type:       _type,
      date:       _date.toIso8601String().split('T').first,
      venue:      _venueCtrl.text.trim(),
      guestCount: int.parse(_guestsCtrl.text.trim()),
      budget:     double.parse(_budgetCtrl.text.trim()),
      city:       _cityCtrl.text.trim(),
    );

    final provider = context.read<EventsProvider>();
    if (widget.event == null) {
      await provider.addEvent(event);
    } else {
      await provider.editEvent(event);
    }

    if (!mounted) return;
    Navigator.pop(context);
    showAppSnackBar(
      context,
      widget.event == null ? 'Event created!' : 'Event updated!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.event != null;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Title
            Text(
              isEdit ? 'Edit event' : 'New event',
              style: const TextStyle(
                fontFamily: 'Georgia',
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isEdit
                  ? 'Update the details below.'
                  : 'Fill in the details to get started.',
              style: const TextStyle(
                fontFamily: 'Georgia',
                fontSize: 13,
                color: AppColors.textMuted,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 24),

            _FormField(
              controller: _titleCtrl,
              hint: 'Event title',
              icon: Icons.celebration_outlined,
              errorText: _titleErr,
            ),
            const SizedBox(height: 12),
            _FormField(
              controller: _venueCtrl,
              hint: 'Venue',
              icon: Icons.location_on_outlined,
              errorText: _venueErr,
            ),
            const SizedBox(height: 12),
            _FormField(
              controller: _cityCtrl,
              hint: 'City',
              icon: Icons.location_city_outlined,
              errorText: _cityErr,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _FormField(
                    controller: _guestsCtrl,
                    hint: 'Guests',
                    icon: Icons.people_outline,
                    keyboardType: TextInputType.number,
                    errorText: _guestsErr,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _FormField(
                    controller: _budgetCtrl,
                    hint: 'Budget ₹',
                    icon: Icons.currency_rupee_outlined,
                    keyboardType: TextInputType.number,
                    errorText: _budgetErr,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Event type dropdown
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _type,
                  isExpanded: true,
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 14,
                    color: AppColors.ink,
                  ),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textMuted),
                  items: _eventTypes
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _type = v);
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Date picker
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime(2024),
                  lastDate: DateTime(2035),
                  initialDate: _date,
                  builder: (context, child) => Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: AppColors.accent,
                        onPrimary: Colors.white,
                      ),
                    ),
                    child: child!,
                  ),
                );
                if (picked != null) setState(() => _date = picked);
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border:
                  Border.all(color: AppColors.border, width: 0.5),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined,
                        color: AppColors.textMuted, size: 18),
                    const SizedBox(width: 12),
                    Text(
                      _date.toIso8601String().split('T').first,
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 14,
                        color: AppColors.ink,
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'Change',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 12,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.ink,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
                    : Text(
                  isEdit ? 'Update event' : 'Save event',
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Form Field ────────────────────────────────────────────────────────────

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? errorText;

  const _FormField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(
        fontFamily: 'Georgia',
        fontSize: 14,
        color: AppColors.ink,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontFamily: 'Georgia',
          color: AppColors.textMuted,
          fontSize: 14,
          fontStyle: FontStyle.italic,
        ),
        prefixIcon: Icon(icon, color: AppColors.textMuted, size: 18),
        errorText: errorText,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
          const BorderSide(color: AppColors.border, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
          const BorderSide(color: AppColors.border, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
          const BorderSide(color: AppColors.accent, width: 1.5),
        ),
      ),
    );
  }
}