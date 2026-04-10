import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/events_provider.dart';
import '../models/event_model.dart';
import '../widgets/app_theme.dart';
import '../widgets/common_widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  final ScrollController _scroll = ScrollController();
  double _scrollOffset = 0;

  late AnimationController _heroAnim;
  late AnimationController _cardsAnim;
  late Animation<double> _heroFade;
  late Animation<Offset> _heroSlide;
  late Animation<double> _cardsFade;
  late Animation<Offset> _cardsSlide;

  @override
  void initState() {
    super.initState();

    _heroAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
    _cardsAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));

    _heroFade = CurvedAnimation(parent: _heroAnim, curve: const Interval(0.0, 0.6, curve: Curves.easeOut));
    _heroSlide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _heroAnim, curve: const Interval(0.0, 0.7, curve: Curves.easeOut)));

    _cardsFade = CurvedAnimation(parent: _cardsAnim, curve: Curves.easeOut);
    _cardsSlide = Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(CurvedAnimation(parent: _cardsAnim, curve: Curves.easeOut));

    _heroAnim.forward();
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _cardsAnim.forward();
    });

    _scroll.addListener(() {
      setState(() => _scrollOffset = _scroll.offset);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _heroAnim.dispose();
    _cardsAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<EventsProvider>(
      builder: (context, provider, _) {
        final events = provider.events;
        final stats = provider.stats;
        final upcoming = events.isEmpty ? null : events.first;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: RefreshIndicator(
            color: AppColors.accent,
            onRefresh: provider.refresh,
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              slivers: [
                // ── Cinematic Hero ────────────────────────────────────
                SliverToBoxAdapter(
                  child: _CinematicHero(
                    scrollOffset: _scrollOffset,
                    heroFade: _heroFade,
                    heroSlide: _heroSlide,
                    loading: provider.loading,
                  ),
                ),

                // ── Stats strip ───────────────────────────────────────
                SliverToBoxAdapter(
                  child: SlideTransition(
                    position: _cardsSlide,
                    child: FadeTransition(
                      opacity: _cardsFade,
                      child: _StatsStrip(stats: stats),
                    ),
                  ),
                ),

                // ── Section header ────────────────────────────────────
                SliverToBoxAdapter(
                  child: FadeTransition(
                    opacity: _cardsFade,
                    child: const _RunningHead('Next Event'),
                  ),
                ),

                // ── Upcoming event ────────────────────────────────────
                SliverToBoxAdapter(
                  child: SlideTransition(
                    position: _cardsSlide,
                    child: FadeTransition(
                      opacity: _cardsFade,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                        child: upcoming == null
                            ? const _EmptySlot()
                            : _HeroEventCard(event: upcoming),
                      ),
                    ),
                  ),
                ),

                // ── More events ───────────────────────────────────────
                if (events.length > 1) ...[
                  SliverToBoxAdapter(
                    child: FadeTransition(
                      opacity: _cardsFade,
                      child: const _RunningHead('All Events'),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (ctx, i) => FadeTransition(
                        opacity: _cardsFade,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                          child: _MiniEventTile(event: events[i + 1]),
                        ),
                      ),
                      childCount: events.length - 1,
                    ),
                  ),
                ],

                const SliverToBoxAdapter(child: SizedBox(height: 110)),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── Cinematic Hero with parallax ──────────────────────────────────────────

class _CinematicHero extends StatelessWidget {
  final double scrollOffset;
  final Animation<double> heroFade;
  final Animation<Offset> heroSlide;
  final bool loading;

  const _CinematicHero({
    required this.scrollOffset,
    required this.heroFade,
    required this.heroSlide,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final parallax = scrollOffset * 0.35;

    return SizedBox(
      height: 340,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ── Dark ink background with grain texture ──────────────
          Positioned.fill(
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
              child: Transform.translate(
                offset: Offset(0, -parallax * 0.4),
                child: Container(
                  decoration: const BoxDecoration(color: AppColors.ink),
                  child: CustomPaint(painter: _GrainPainter()),
                ),
              ),
            ),
          ),

          // ── Decorative floating circles (parallax) ──────────────
          Positioned(
            right: -30,
            top: 20 - parallax * 0.2,
            child: _FloatingOrb(size: 180, opacity: 0.06, color: AppColors.accent),
          ),
          Positioned(
            left: -60,
            bottom: 40 - parallax * 0.1,
            child: _FloatingOrb(size: 240, opacity: 0.04, color: AppColors.accent),
          ),
          Positioned(
            right: 60,
            bottom: 60 - parallax * 0.3,
            child: _FloatingOrb(size: 80, opacity: 0.10, color: Colors.white),
          ),

          // ── Floating accent line (decorative) ──────────────────
          Positioned(
            left: 20,
            top: 90 - parallax * 0.15,
            child: FadeTransition(
              opacity: heroFade,
              child: Container(
                width: 1,
                height: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.accent.withOpacity(0),
                      AppColors.accent,
                      AppColors.accent.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Foreground text (slower parallax) ──────────────────
          Positioned(
            left: 0, right: 0,
            top: 0, bottom: 0,
            child: Transform.translate(
              offset: Offset(0, -parallax * 0.15),
              child: FadeTransition(
                opacity: heroFade,
                child: SlideTransition(
                  position: heroSlide,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 72, 32, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 24, height: 1,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'EVENT PLANNING',
                              style: TextStyle(
                                fontFamily: 'Georgia',
                                fontSize: 10,
                                letterSpacing: 2.5,
                                color: AppColors.accent,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            if (loading) ...[
                              const SizedBox(width: 12),
                              SizedBox(
                                width: 10, height: 10,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: AppColors.accent.withOpacity(0.6),
                                ),
                              ),
                            ]
                          ],
                        ),
                        const SizedBox(height: 20),

                        RichText(
                          text: const TextSpan(
                            children: [
                              TextSpan(
                                text: 'Feast',
                                style: TextStyle(
                                  fontFamily: 'Georgia',
                                  fontSize: 58,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -2.5,
                                  height: 0.92,
                                ),
                              ),
                              TextSpan(
                                text: 'IQ',
                                style: TextStyle(
                                  fontFamily: 'Georgia',
                                  fontSize: 58,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accent,
                                  letterSpacing: -2.5,
                                  height: 0.92,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          'Every feast, perfectly planned.',
                          style: TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 15,
                            color: Colors.white.withOpacity(0.50),
                            fontStyle: FontStyle.italic,
                            height: 1.5,
                          ),
                        ),

                        const Spacer(),

                        Row(
                          children: [
                            Container(width: 40, height: 0.5, color: Colors.white24),
                            const SizedBox(width: 8),
                            Container(
                              width: 6, height: 6,
                              decoration: const BoxDecoration(
                                  color: AppColors.accent, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 8),
                            Container(width: 40, height: 0.5, color: Colors.white24),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Floating orb decoration ───────────────────────────────────────────────

class _FloatingOrb extends StatelessWidget {
  final double size;
  final double opacity;
  final Color color;
  const _FloatingOrb({required this.size, required this.opacity, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withOpacity(opacity),
    ),
  );
}

// ── Grain texture painter ─────────────────────────────────────────────────

class _GrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.018);
    final rng = math.Random(42);
    for (int i = 0; i < 800; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        rng.nextDouble() * 1.2,
        paint,
      );
    }
  }
  @override
  bool shouldRepaint(_) => false;
}

// ── Stats strip ───────────────────────────────────────────────────────────

class _StatsStrip extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _StatsStrip({required this.stats});

  @override
  Widget build(BuildContext context) {
    final items = [
      ('${stats['events'] ?? 0}', 'EVENTS'),
      ('${stats['tasks'] ?? 0}', 'TASKS'),
      ('${stats['vendors'] ?? 0}', 'VENDORS'),
      ('${stats['foods'] ?? 0}', 'DISHES'),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: items.asMap().entries.map((e) {
          final i = e.key;
          final item = e.value;
          return Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                border: Border(
                  right: i < items.length - 1
                      ? const BorderSide(color: AppColors.border, width: 0.5)
                      : BorderSide.none,
                ),
              ),
              child: Column(children: [
                Text(
                  item.$1,
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    letterSpacing: -0.8,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.$2,
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 9,
                    letterSpacing: 1.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ]),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Running head ─────────────────────────────────────────────────────────

class _RunningHead extends StatelessWidget {
  final String text;
  const _RunningHead(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 32, 20, 14),
    child: Row(children: [
      Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontFamily: 'Georgia',
          fontSize: 10,
          letterSpacing: 2.5,
          color: AppColors.textMuted,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(child: Container(height: 0.5, color: AppColors.border)),
    ]),
  );
}

// ── Hero event card ───────────────────────────────────────────────────────

class _HeroEventCard extends StatelessWidget {
  final EventModel event;
  const _HeroEventCard({required this.event});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withOpacity(0.22),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: AppColors.accent.withOpacity(0.12),
            blurRadius: 48,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              right: -40, top: -40,
              child: Container(
                width: 180, height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withOpacity(0.08),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      event.type.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 9,
                        letterSpacing: 1.8,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    event.title,
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -1.0,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${event.venue}, ${event.city}',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.45),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 22),

                  Container(height: 0.5, color: Colors.white.withOpacity(0.12)),
                  const SizedBox(height: 16),

                  Row(children: [
                    _MetaChip(Icons.calendar_today_outlined, event.date),
                    const SizedBox(width: 14),
                    _MetaChip(Icons.people_outline, '${event.guestCount} guests'),
                    const Spacer(),
                    Text(
                      '₹${_fmt(event.budget)}',
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accent,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(double v) {
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000)   return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip(this.icon, this.label);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: Colors.white38),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(
        fontFamily: 'Georgia', fontSize: 12, color: Colors.white38,
      )),
    ],
  );
}

// ── Mini event tile ───────────────────────────────────────────────────────

class _MiniEventTile extends StatelessWidget {
  final EventModel event;
  const _MiniEventTile({required this.event});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border, width: 0.5),
      boxShadow: [
        BoxShadow(
          color: AppColors.ink.withOpacity(0.03),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(children: [
      Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: AppColors.accentLight,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(_emoji(event.type), style: const TextStyle(fontSize: 18)),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(event.title, style: const TextStyle(
            fontFamily: 'Georgia', fontSize: 14,
            fontWeight: FontWeight.w700, color: AppColors.ink,
          )),
          Text('${event.type} · ${event.date}', style: const TextStyle(
            fontFamily: 'Georgia', fontSize: 11, color: AppColors.textMuted,
          )),
        ],
      )),
      Text('${event.guestCount} guests', style: const TextStyle(
        fontFamily: 'Georgia', fontSize: 11, color: AppColors.textMuted,
      )),
    ]),
  );

  String _emoji(String t) {
    switch (t.toLowerCase()) {
      case 'birthday': return '🎂';
      case 'wedding': return '💍';
      case 'college event': return '🎓';
      case 'office party': return '🏢';
      case 'anniversary': return '🥂';
      case 'festival': return '🪔';
      default: return '🎉';
    }
  }
}

// ── Empty slot ────────────────────────────────────────────────────────────

class _EmptySlot extends StatelessWidget {
  const _EmptySlot();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(40),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.border, width: 0.5),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(children: [
      Container(
        width: 48, height: 48,
        decoration: BoxDecoration(
          color: AppColors.accentLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.add_rounded, color: AppColors.accent, size: 24),
      ),
      const SizedBox(height: 16),
      const Text('No events yet', style: TextStyle(
        fontFamily: 'Georgia', fontSize: 17,
        fontWeight: FontWeight.w700, color: AppColors.ink,
      )),
      const SizedBox(height: 8),
      const Text('Create your first event\nfrom the Events tab.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Georgia', fontSize: 13,
          color: AppColors.textMuted, fontStyle: FontStyle.italic, height: 1.6,
        ),
      ),
    ]),
  );
}