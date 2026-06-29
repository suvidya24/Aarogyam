import 'package:aarogyam/models/health_timeline_event.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/services/health_timeline_service.dart';
import 'package:aarogyam/utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

// ─── Filter tabs ──────────────────────────────────────────────────────────────
const _kFilters = [
  'All Activity',
  'Appointments',
  'Prescriptions',
  'Reports',
  'Doctor Notes',
];

// ─────────────────────────────────────────────────────────────────────────────
// SCREEN
// ─────────────────────────────────────────────────────────────────────────────
class HealthTimelineScreen extends StatefulWidget {
  final String? patientId;
  final bool isDoctorView;
  const HealthTimelineScreen({super.key, this.patientId, this.isDoctorView = false});

  @override
  State<HealthTimelineScreen> createState() => _HealthTimelineScreenState();
}

class _HealthTimelineScreenState extends State<HealthTimelineScreen>
    with SingleTickerProviderStateMixin {
  late final HealthTimelineService _service;
  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;

  String _activeFilter = 'All Activity';
  String _searchQuery  = '';
  final _searchCtrl    = TextEditingController();

  @override
  void initState() {
    super.initState();
    _service  = HealthTimelineService();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn);
    _animCtrl.forward();

    _searchCtrl.addListener(() {
      setState(() => _searchQuery = _searchCtrl.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Filtering logic ───────────────────────────────────────────
  List<HealthTimelineEvent> _applyFilters(List<HealthTimelineEvent> all) {
    var events = all;

    // Category filter
    if (_activeFilter != 'All Activity') {
      events = events
          .where((e) => e.eventType.filterCategory == _activeFilter)
          .toList();
    }

    // Search filter
    if (_searchQuery.isNotEmpty) {
      events = events.where((e) {
        return e.title.toLowerCase().contains(_searchQuery) ||
            e.description.toLowerCase().contains(_searchQuery) ||
            (e.doctorName?.toLowerCase().contains(_searchQuery) ?? false) ||
            DateFormat('dd MMM yyyy').format(e.createdAt).toLowerCase().contains(_searchQuery) ||
            e.eventType.filterCategory.toLowerCase().contains(_searchQuery);
      }).toList();
    }

    return events;
  }

  // ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final patientId = widget.patientId ?? (auth.firebaseUser?.uid ?? '');
    
    if (patientId.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.backgroundSoftWhite,
        appBar: AppBar(
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Medical Timeline',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundSoftWhite,
      appBar: AppBar(
        title: const Text(
          'Health Timeline',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        ),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.timeline_rounded, color: Colors.white, size: 20),
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: patientId.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : StreamBuilder<List<HealthTimelineEvent>>(
                stream: _service.getEventsStream(patientId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.primaryGreen),
                    );
                  }

                  final allEvents = snapshot.data ?? [];
                  final filtered  = _applyFilters(allEvents);

                  // Follow-ups from all events
                  final followUps = allEvents
                      .where((e) => e.eventType == TimelineEventType.followUpScheduled)
                      .take(3)
                      .toList();

                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // ── Summary Cards ───────────────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
                          child: _SummarySection(
                            service:   _service,
                            patientId: patientId,
                            totalEvents: allEvents.length,
                          ),
                        ),
                      ),

                      // ── Follow-Ups ─────────────────────────────────
                      if (followUps.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
                            child: _FollowUpSection(followUps: followUps),
                          ),
                        ),

                      // ── Search Bar ─────────────────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
                          child: _buildSearchBar(),
                        ),
                      ),

                      // ── Filter Tabs ────────────────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: _FilterTabBar(
                            active:   _activeFilter,
                            onSelect: (f) => setState(() => _activeFilter = f),
                          ),
                        ),
                      ),

                      // ── Timeline List ──────────────────────────────
                      filtered.isEmpty
                          ? SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 40),
                                child: _EmptyState(
                                  hasData:  allEvents.isNotEmpty,
                                  filter:   _activeFilter,
                                  query:    _searchQuery,
                                ),
                              ),
                            )
                          : SliverPadding(
                              padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (ctx, i) => _TimelineCard(
                                    event:    filtered[i],
                                    isFirst:  i == 0,
                                    isLast:   i == filtered.length - 1,
                                  ),
                                  childCount: filtered.length,
                                ),
                              ),
                            ),
                    ],
                  );
                },
              ),
      ),
    );
  }

  // ── Search Bar widget ─────────────────────────────────────────
  Widget _buildSearchBar() {
    return TextField(
      controller: _searchCtrl,
      decoration: InputDecoration(
        hintText: 'Search by doctor, event type, or date…',
        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primaryGreen),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() => _searchQuery = '');
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SUMMARY SECTION
// ─────────────────────────────────────────────────────────────────────────────
class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.service,
    required this.patientId,
    required this.totalEvents,
  });

  final HealthTimelineService service;
  final String patientId;
  final int totalEvents;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, int>>(
      stream: service.getSummaryCountsStream(patientId),
      builder: (context, snap) {
        final counts = snap.data ??
            {'appointments': 0, 'prescriptions': 0, 'reports': 0, 'doctorNotes': 0};

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Health Journey Summary',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    label: 'Appointments',
                    value: counts['appointments']!,
                    icon:  Icons.calendar_today_rounded,
                    color: const Color(0xFF3B82F6),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryCard(
                    label: 'Prescriptions',
                    value: counts['prescriptions']!,
                    icon:  Icons.medication_rounded,
                    color: const Color(0xFF8B5CF6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    label: 'Reports',
                    value: counts['reports']!,
                    icon:  Icons.upload_file_rounded,
                    color: const Color(0xFFF59E0B),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryCard(
                    label: 'Doctor Notes',
                    value: counts['doctorNotes']!,
                    icon:  Icons.note_alt_rounded,
                    color: const Color(0xFF0EA5E9),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String   label;
  final int      value;
  final IconData icon;
  final Color    color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value.toString(),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FOLLOW-UP SECTION
// ─────────────────────────────────────────────────────────────────────────────
class _FollowUpSection extends StatelessWidget {
  const _FollowUpSection({required this.followUps});
  final List<HealthTimelineEvent> followUps;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upcoming Follow-Ups',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 12),
        ...followUps.map((e) => _FollowUpCard(event: e)),
      ],
    );
  }
}

class _FollowUpCard extends StatelessWidget {
  const _FollowUpCard({required this.event});
  final HealthTimelineEvent event;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEC4899), Color(0xFFBE185D)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEC4899).withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.event_repeat_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Next Follow-Up',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  DateFormat('dd MMM yyyy').format(event.createdAt),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                if (event.doctorName != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    event.doctorName!,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 16),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FILTER TAB BAR
// ─────────────────────────────────────────────────────────────────────────────
class _FilterTabBar extends StatelessWidget {
  const _FilterTabBar({required this.active, required this.onSelect});
  final String active;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: _kFilters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final filter   = _kFilters[i];
          final selected = filter == active;
          return GestureDetector(
            onTap: () => onSelect(filter),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryGreen : Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: selected
                      ? AppColors.primaryGreen
                      : Colors.grey.shade300,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.primaryGreen.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : [],
              ),
              child: Text(
                filter,
                style: TextStyle(
                  color:      selected ? Colors.white : Colors.grey.shade600,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  fontSize:   13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TIMELINE CARD
// ─────────────────────────────────────────────────────────────────────────────
class _TimelineCard extends StatelessWidget {
  const _TimelineCard({
    required this.event,
    required this.isFirst,
    required this.isLast,
  });

  final HealthTimelineEvent event;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = event.eventType.color;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Timeline rail ────────────────────────────────────
          SizedBox(
            width: 44,
            child: Column(
              children: [
                // Top connector
                if (!isFirst)
                  Expanded(
                    child: Center(
                      child: Container(width: 2, color: Colors.grey.shade200),
                    ),
                  )
                else
                  const SizedBox(height: 8),

                // Event dot
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(event.eventType.icon, color: Colors.white, size: 17),
                ),

                // Bottom connector
                if (!isLast)
                  Expanded(
                    child: Center(
                      child: Container(width: 2, color: Colors.grey.shade200),
                    ),
                  )
                else
                  const SizedBox(height: 8),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // ── Card content ─────────────────────────────────────
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withValues(alpha: 0.15)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header stripe
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.08),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: color,
                            ),
                          ),
                        ),
                        _CategoryBadge(
                          label: event.eventType.filterCategory,
                          color: color,
                        ),
                      ],
                    ),
                  ),

                  // Body
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),

                        if (event.doctorName != null) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(Icons.person_outline_rounded,
                                  size: 14, color: color),
                              const SizedBox(width: 5),
                              Text(
                                event.doctorName!,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.calendar_today_outlined,
                                size: 12, color: Colors.grey.shade400),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat('dd MMM yyyy').format(event.createdAt),
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade500),
                            ),
                            const SizedBox(width: 12),
                            Icon(Icons.access_time_rounded,
                                size: 12, color: Colors.grey.shade400),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat('hh:mm a').format(event.createdAt),
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.label, required this.color});
  final String label;
  final Color  color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color:        color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color:      color,
          fontSize:   10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EMPTY STATE
// ─────────────────────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.hasData,
    required this.filter,
    required this.query,
  });
  final bool   hasData;
  final String filter;
  final String query;

  @override
  Widget build(BuildContext context) {
    final isFiltered = query.isNotEmpty || filter != 'All Activity';
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isFiltered
                  ? Icons.search_off_rounded
                  : Icons.timeline_rounded,
              color: AppColors.primaryGreen,
              size: 52,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            isFiltered
                ? 'No Results Found'
                : 'No Health Activity Yet',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isFiltered
                ? 'Try adjusting your search or filter.'
                : 'Your appointments, prescriptions, reports,\nand medical updates will appear here.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
