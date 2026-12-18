import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';

const _forest = Color(0xFF173B32);
const _moss = Color(0xFF78916A);
const _cream = Color(0xFFF7F5EF);
const _ink = Color(0xFF26342D);
const _muted = Color(0xFF7C857D);

void main() => runApp(const WildsightApp());

class WildsightApp extends StatelessWidget {
  const WildsightApp({
    super.key,
    this.sightingStore = const LocalSightingStore(),
  });

  final SightingStore sightingStore;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wildsight',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _cream,
        colorScheme: ColorScheme.fromSeed(seedColor: _forest),
        fontFamily: 'Roboto',
      ),
      home: SplashScreen(sightingStore: sightingStore),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.sightingStore});

  final SightingStore sightingStore;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2600), _openHome);
  }

  void _openHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => HomeScreen(store: widget.sightingStore),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 450),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: _SplashLandscapePainter()),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF173B32).withValues(alpha: .05),
                  const Color(0xFF102C27).withValues(alpha: .24),
                  const Color(0xFF102C27).withValues(alpha: .9),
                ],
                stops: const [0, .48, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 30, 28, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      BinocularsLogo(size: 27, color: Colors.white),
                      SizedBox(width: 9),
                      Text(
                        'WILDSIGHT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          letterSpacing: 3.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const Text(
                    'Every sighting\ntells a story.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 46,
                      height: 1.08,
                      letterSpacing: -1.6,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Discover the wild. Help protect it.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .83),
                      fontSize: 16,
                      letterSpacing: .2,
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: _openHome,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF3F0E7),
                        foregroundColor: _forest,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Explore Wildsight',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          SizedBox(width: 9),
                          Icon(Icons.arrow_forward_rounded, size: 19),
                        ],
                      ),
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final SightingStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  String _selectedHabitat = 'All habitats';
  final List<String> _habitats = ['All habitats', 'Land', 'Sea'];
  List<Sighting> _sightings = [];
  bool _isLoadingSightings = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadSightings();
  }

  Future<void> _loadSightings() async {
    setState(() {
      _isLoadingSightings = true;
      _loadError = null;
    });
    try {
      final sightings = await widget.store.loadSightings();
      if (!mounted) return;
      setState(() {
        _sightings = sightings;
        _isLoadingSightings = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load saved sightings: $error';
        _isLoadingSightings = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isExplore = _selectedTab == 0;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedTab,
          children: [
            _buildExplore(),
            _buildSavedSightings(),
            _SimpleTab(
              icon: Icons.person_outline_rounded,
              title: 'Your profile',
              subtitle: 'Your contributions help wildlife thrive.',
              action: 'Start exploring',
              onAction: () => setState(() => _selectedTab = 0),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 70,
        selectedIndex: _selectedTab,
        backgroundColor: const Color(0xFFFFFEFB),
        indicatorColor: const Color(0xFFE6EBE2),
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
      floatingActionButton: isExplore
          ? FloatingActionButton.extended(
              onPressed: _isLoadingSightings ? null : _showReportSheet,
              backgroundColor: _forest,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Report a sighting'),
            )
          : null,
    );
  }

  Widget _buildExplore() {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _buildTopBar(),
              const SizedBox(height: 28),
              const Text(
                'Nature is closer\nthan you think.',
                style: TextStyle(
                  color: _ink,
                  fontSize: 34,
                  height: 1.12,
                  letterSpacing: -1,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'A living field guide, written by all of us.',
                style: TextStyle(color: _muted, fontSize: 14.5),
              ),
              const SizedBox(height: 23),
              _buildFeaturedCard(),
              const SizedBox(height: 28),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Recent sightings',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.4,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {},
                    style: TextButton.styleFrom(foregroundColor: _forest),
                    child: const Text('View all'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildHabitatFilters(),
              const SizedBox(height: 15),
              if (_isLoadingSightings)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: CircularProgressIndicator(color: _forest),
                  ),
                )
              else if (_loadError != null)
                _buildLoadError()
              else if (_visibleSightings.isEmpty)
                _buildEmptySightings()
              else
                ..._visibleSightings.map(_buildSightingCard),
              const SizedBox(height: 78),
            ]),
          ),
        ),
      ],
    );
  }

  List<Sighting> get _visibleSightings => _selectedHabitat == 'All habitats'
      ? _sightings
      : _sightings
            .where((sighting) => sighting.habitat == _selectedHabitat)
            .toList();

  List<Sighting> get _savedSightings =>
      _sightings.where((sighting) => sighting.isSaved).toList();

  Widget _buildSavedSightings() {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const Text(
                'Saved sightings',
                style: TextStyle(
                  color: _ink,
                  fontSize: 29,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -.7,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Keep the moments you want to find again.',
                style: TextStyle(color: _muted, fontSize: 14),
              ),
              const SizedBox(height: 22),
              if (_isLoadingSightings)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: CircularProgressIndicator(color: _forest),
                  ),
                )
              else if (_loadError != null)
                _buildLoadError()
              else if (_savedSightings.isEmpty)
                _buildEmptySavedSightings()
              else
                ..._savedSightings.map(_buildSightingCard),
              const SizedBox(height: 70),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptySavedSightings() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFEFB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECEBE4)),
      ),
      child: const Column(
        children: [
          Icon(Icons.bookmark_border_rounded, color: _moss, size: 29),
          SizedBox(height: 9),
          Text(
            'No saved sightings yet',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Open a sighting and tap Save to keep it here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySightings() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFEFB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECEBE4)),
      ),
      child: Column(
        children: [
          const Icon(Icons.nature_people_outlined, color: _moss, size: 29),
          const SizedBox(height: 9),
          Text(
            _selectedHabitat == 'All habitats'
                ? 'No sightings yet'
                : 'No ${_selectedHabitat.toLowerCase()} sightings yet',
            style: const TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Be the first to share a moment from the wild.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFEFB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECEBE4)),
      ),
      child: Column(
        children: [
          Text(
            _loadError!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _ink, fontSize: 13),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: _loadSightings, child: const Text('Try again')),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFE7EBDD),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const BinocularsLogo(size: 25, color: _forest),
        ),
        const SizedBox(width: 10),
        const Text(
          'wildsight',
          style: TextStyle(
            color: _forest,
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: -.7,
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: () {},
          tooltip: 'Notifications',
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFFEFEEE7),
            foregroundColor: _ink,
          ),
          icon: const Icon(Icons.notifications_none_rounded, size: 21),
        ),
      ],
    );
  }

  Widget _buildFeaturedCard() {
    return Container(
      height: 208,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        color: const Color(0xFF567462),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: _FeatureLandscapePainter()),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xFF102C27).withValues(alpha: .82),
                  const Color(0xFF102C27).withValues(alpha: .44),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 17, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'FIELD NOTE  ·  01',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                const Text(
                  'The wild is\nall around us.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    height: 1.12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.5,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Share a moment. Make a difference.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .84),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            right: 15,
            top: 15,
            child: Icon(
              Icons.wb_sunny_outlined,
              color: Colors.white70,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitatFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _habitats.map((habitat) {
          final selected = _selectedHabitat == habitat;
          final icon = switch (habitat) {
            'Land' => Icons.park_outlined,
            'Sea' => Icons.waves_rounded,
            _ => Icons.public_rounded,
          };
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              avatar: Icon(icon, size: 16),
              label: Text(habitat),
              selected: selected,
              showCheckmark: false,
              onSelected: (_) => setState(() => _selectedHabitat = habitat),
              labelStyle: TextStyle(
                color: selected ? Colors.white : _ink,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              avatarBorder: const CircleBorder(),
              backgroundColor: const Color(0xFFEFEEE7),
              selectedColor: _forest,
              side: BorderSide.none,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSightingCard(Sighting sighting) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFEFB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECEBE4)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _showSightingDetails(sighting),
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Row(
              children: [
                Container(
                  width: 76,
                  height: 78,
                  decoration: BoxDecoration(
                    color: sighting.color,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: sighting.photo == null
                              ? CustomPaint(
                                  painter: _CardLandscapePainter(
                                    sighting: sighting,
                                  ),
                                )
                              : Image.memory(
                                  sighting.photo!,
                                  fit: BoxFit.cover,
                                ),
                        ),
                      ),
                      if (sighting.photo == null)
                        Center(
                          child: Icon(
                            sighting.icon,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Icon(
                          sighting.habitat == 'Sea'
                              ? Icons.waves_rounded
                              : Icons.park_outlined,
                          color: Colors.white.withValues(alpha: .86),
                          size: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sighting.name,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        sighting.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 11.5),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: _moss,
                            size: 14,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              sighting.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                          Text(
                            sighting.time,
                            style: const TextStyle(color: _muted, fontSize: 10),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFA8AEA6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSightingDetails(Sighting sighting) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SightingDetailsSheet(
        sighting: sighting,
        onSavedChanged: _updateSighting,
      ),
    );
  }

  Future<Sighting> _updateSighting(Sighting sighting, bool isSaved) async {
    final updated = await widget.store.setSaved(sighting, isSaved);
    if (!mounted) return updated;
    setState(() {
      final index = _sightings.indexWhere(
        (item) => item.id != null && item.id == updated.id,
      );
      if (index >= 0) {
        _sightings[index] = updated;
      } else {
        final identityIndex = _sightings.indexOf(sighting);
        if (identityIndex >= 0) _sightings[identityIndex] = updated;
      }
    });
    return updated;
  }

  Future<void> _showReportSheet() async {
    final result = await showModalBottomSheet<Sighting>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ReportSightingSheet(store: widget.store),
    );
    if (!mounted || result == null) return;
    setState(() {
      _sightings.insert(0, result);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Your sighting was added to the field guide.'),
      ),
    );
  }
}

class _ReportSightingSheet extends StatefulWidget {
  const _ReportSightingSheet({required this.store});

  final SightingStore store;

  @override
  State<_ReportSightingSheet> createState() => _ReportSightingSheetState();
}

class _SightingDetailsSheet extends StatefulWidget {
  const _SightingDetailsSheet({
    required this.sighting,
    required this.onSavedChanged,
  });

  final Sighting sighting;
  final Future<Sighting> Function(Sighting sighting, bool isSaved)
  onSavedChanged;

  @override
  State<_SightingDetailsSheet> createState() => _SightingDetailsSheetState();
}

class _SightingDetailsSheetState extends State<_SightingDetailsSheet> {
  late bool _isSaved = widget.sighting.isSaved;
  bool _isSaving = false;
  String? _saveError;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sighting = widget.sighting;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .9,
      ),
      decoration: const BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(22, 12, 22, 24 + bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8D8CE),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: SizedBox(
                  width: double.infinity,
                  height: 230,
                  child: sighting.photo == null
                      ? ColoredBox(
                          color: sighting.color,
                          child: Center(
                            child: Icon(
                              sighting.icon,
                              color: Colors.white,
                              size: 64,
                            ),
                          ),
                        )
                      : Image.memory(sighting.photo!, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 19),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      sighting.name,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 27,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.5,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close sighting details',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: _ink),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                sighting.description,
                style: const TextStyle(color: _muted, fontSize: 14),
              ),
              const SizedBox(height: 17),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _detailTag(
                    sighting.habitat == 'Sea'
                        ? Icons.waves_rounded
                        : Icons.park_outlined,
                    sighting.habitat,
                  ),
                  _detailTag(
                    Icons.schedule_rounded,
                    _fullDate(sighting.createdAt),
                  ),
                ],
              ),
              const SizedBox(height: 21),
              const Text(
                'SIGHTING LOCATION',
                style: TextStyle(
                  color: _muted,
                  fontSize: 10,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: _moss,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      sighting.location,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 28),
                child: Text(
                  '${sighting.latitude.toStringAsFixed(6)}, '
                  '${sighting.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ),
              const SizedBox(height: 19),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _isSaving ? null : _toggleSaved,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _forest,
                    side: const BorderSide(color: Color(0xFFD8DED2)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          _isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: 19,
                        ),
                  label: Text(_isSaved ? 'Saved' : 'Save sighting'),
                ),
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _saveError!,
                  style: const TextStyle(
                    color: Color(0xFFB34335),
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: () async {
                    try {
                      final opened = await _launchGoogleMaps(
                        sighting.latitude,
                        sighting.longitude,
                      );
                      if (!opened && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not open Google Maps.'),
                          ),
                        );
                      }
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not open Google Maps: $error'),
                          ),
                        );
                      }
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _forest,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.map_outlined, size: 19),
                  label: const Text('Open in Google Maps'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleSaved() async {
    final nextSavedState = !_isSaved;
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      final updated = await widget.onSavedChanged(
        widget.sighting,
        nextSavedState,
      );
      if (!mounted) return;
      setState(() {
        _isSaved = updated.isSaved;
        _isSaving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Could not update saved sighting: $error';
      });
    }
  }

  Widget _detailTag(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EBDD),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: _forest),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: _forest,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _fullDate(DateTime date) {
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '$day/$month/${local.year} · ${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}

class _ReportSightingSheetState extends State<_ReportSightingSheet> {
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _exactLocationController = TextEditingController();
  final _imagePicker = ImagePicker();
  Uint8List? _capturedPhoto;
  Position? _position;
  bool _isCapturing = false;
  bool _isLocating = false;
  bool _isSaving = false;
  String _habitat = 'Land';
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _exactLocationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(22, 12, 22, 24 + bottom),
      decoration: const BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD8D8CE),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 23),
            const Text(
              'Share a sighting',
              style: TextStyle(
                color: _ink,
                fontSize: 25,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Your observation helps build a picture of local wildlife.',
              style: TextStyle(color: _muted, fontSize: 13),
            ),
            const SizedBox(height: 22),
            const Text('Where did you spot it?', style: _fieldLabel),
            const SizedBox(height: 9),
            Row(
              children: [
                _HabitatOption(
                  label: 'On land',
                  icon: Icons.park_outlined,
                  selected: _habitat == 'Land',
                  onTap: () => setState(() => _habitat = 'Land'),
                ),
                const SizedBox(width: 10),
                _HabitatOption(
                  label: 'At sea',
                  icon: Icons.waves_rounded,
                  selected: _habitat == 'Sea',
                  onTap: () => setState(() => _habitat = 'Sea'),
                ),
              ],
            ),
            const SizedBox(height: 17),
            const Text('Capture the animal', style: _fieldLabel),
            const SizedBox(height: 9),
            _buildCameraCard(),
            const SizedBox(height: 17),
            const Text('Sighting coordinates', style: _fieldLabel),
            const SizedBox(height: 9),
            _buildLocationCard(),
            const SizedBox(height: 17),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: _inputDecoration('Animal or species name'),
            ),
            const SizedBox(height: 11),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Location from coordinates', style: _fieldLabel),
            ),
            const SizedBox(height: 7),
            TextField(
              controller: _locationController,
              readOnly: true,
              decoration: _inputDecoration(
                'Get location to fill this in',
                icon: Icons.location_on_outlined,
              ),
            ),
            const SizedBox(height: 11),
            TextField(
              controller: _exactLocationController,
              textCapitalization: TextCapitalization.words,
              decoration: _inputDecoration(
                'Exact location (optional)',
                icon: Icons.edit_location_alt_outlined,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Add an address, trail, beach, or nearby landmark.',
              style: TextStyle(color: _muted, fontSize: 11),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: Color(0xFFB34335), fontSize: 12),
              ),
            ],
            const SizedBox(height: 19),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _isSaving ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: _forest,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Add to field guide',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _fieldLabel = TextStyle(
    color: _ink,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  InputDecoration _inputDecoration(String hint, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _muted, fontSize: 13),
      prefixIcon: icon == null ? null : Icon(icon, size: 19, color: _moss),
      filled: true,
      fillColor: const Color(0xFFFFFEFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE8E7DF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _moss, width: 1.4),
      ),
    );
  }

  Widget _buildCameraCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFEFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8E7DF)),
      ),
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFE7EBDD),
              borderRadius: BorderRadius.circular(11),
            ),
            child: _capturedPhoto == null
                ? const Icon(
                    Icons.photo_camera_outlined,
                    color: _forest,
                    size: 26,
                  )
                : Image.memory(_capturedPhoto!, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _capturedPhoto == null
                  ? 'Add a photo from the camera'
                  : 'Photo ready to add',
              style: const TextStyle(
                color: _ink,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          OutlinedButton.icon(
            onPressed: _isCapturing ? null : _capturePhoto,
            icon: _isCapturing
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.camera_alt_outlined, size: 17),
            label: Text(_capturedPhoto == null ? 'Camera' : 'Retake'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _forest,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard() {
    final position = _position;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFEFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8E7DF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.my_location_rounded, color: _moss, size: 19),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  position == null
                      ? 'Location not set'
                      : '${position.latitude.toStringAsFixed(6)}, '
                            '${position.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              TextButton(
                onPressed: _isLocating ? null : _getCurrentLocation,
                child: _isLocating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(position == null ? 'Get location' : 'Refresh'),
              ),
            ],
          ),
          if (position != null) ...[
            const SizedBox(height: 2),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _openCoordinatesInMaps,
                icon: const Icon(Icons.map_outlined, size: 17),
                label: const Text('Open in Google Maps'),
                style: TextButton.styleFrom(
                  foregroundColor: _forest,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _capturePhoto() async {
    setState(() {
      _isCapturing = true;
      _error = null;
    });
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      setState(() => _capturedPhoto = bytes);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not open the camera: $error');
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLocating = true;
      _error = null;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceEnabled) {
        setState(
          () =>
              _error = 'Location services are off. Turn them on and try again.',
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (!mounted) return;
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (!mounted) return;
      }
      if (permission == LocationPermission.deniedForever) {
        setState(
          () => _error =
              'Location permission is blocked. Enable it in app settings.',
        );
        return;
      }
      if (permission == LocationPermission.denied) {
        setState(
          () => _error = 'Location permission is needed for coordinates.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      final coordinateLabel =
          '${position.latitude.toStringAsFixed(6)}, '
          '${position.longitude.toStringAsFixed(6)}';
      setState(() {
        _position = position;
        _locationController.text = coordinateLabel;
      });

      try {
        final placemarks = await Geocoding().placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (!mounted) return;
        if (placemarks.isNotEmpty) {
          final address = _formatPlacemark(placemarks.first);
          if (address.isNotEmpty) {
            setState(() => _locationController.text = address);
          } else {
            setState(
              () => _error = 'Coordinates saved; no address was found. The coordinates are shown instead.',
            );
          }
        } else {
          setState(
            () => _error = 'Coordinates saved; no address was found. The coordinates are shown instead.',
          );
        }
      } catch (_) {
        if (!mounted) return;
        setState(
          () => _error = 'Coordinates saved; address lookup failed. The coordinates are shown instead.',
        );
      }
    } on TimeoutException {
      if (!mounted) return;
      setState(
        () => _error = 'Could not get a GPS fix. Please try again outdoors.',
      );
    } on PermissionDeniedException {
      if (!mounted) return;
      setState(() => _error = 'Location permission was denied.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not get your location: $error');
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _openCoordinatesInMaps() async {
    final position = _position;
    if (position == null) return;
    try {
      if (!await _launchGoogleMaps(position.latitude, position.longitude) &&
          mounted) {
        setState(() => _error = 'Could not open Google Maps on this device.');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not open Google Maps: $error');
      }
    }
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final exactLocation = _exactLocationController.text.trim();
    if (_capturedPhoto == null) {
      setState(() => _error = 'Capture a photo of the animal to continue.');
      return;
    }
    if (_position == null) {
      setState(() => _error = 'Get your current coordinates to continue.');
      return;
    }
    if (name.isEmpty) {
      setState(() => _error = 'Add an animal or species name to continue.');
      return;
    }
    final sighting = Sighting(
      name: name,
      description: 'Community sighting',
      location: exactLocation.isEmpty
          ? _locationController.text
          : exactLocation,
      habitat: _habitat,
      latitude: _position!.latitude,
      longitude: _position!.longitude,
      photo: _capturedPhoto,
    );
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final savedSighting = await widget.store.saveSighting(sighting);
      if (!mounted) return;
      Navigator.of(context).pop(savedSighting);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Could not save your sighting on this device: $error';
      });
    }
  }

  String _formatPlacemark(Placemark placemark) {
    final parts =
        [
              placemark.name,
              placemark.street,
              placemark.subLocality,
              placemark.locality,
              placemark.administrativeArea,
              placemark.country,
            ]
            .whereType<String>()
            .map((part) => part.trim())
            .where((part) => part.isNotEmpty);
    return parts.toSet().join(', ');
  }
}

class _HabitatOption extends StatelessWidget {
  const _HabitatOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 48,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE6EBE2) : const Color(0xFFFFFEFB),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? _moss : const Color(0xFFE8E7DF),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: _forest, size: 19),
              const SizedBox(width: 7),
              Text(
                label,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SimpleTab extends StatelessWidget {
  const _SimpleTab({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: Color(0xFFE7EBDD),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 35, color: _forest),
            ),
            const SizedBox(height: 22),
            Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 25,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 14),
            ),
            const SizedBox(height: 20),
            FilledButton.tonal(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}

abstract interface class SightingStore {
  Future<List<Sighting>> loadSightings();
  Future<Sighting> saveSighting(Sighting sighting);
  Future<Sighting> setSaved(Sighting sighting, bool isSaved);
}

class LocalSightingStore implements SightingStore {
  const LocalSightingStore();

  static Database? _database;
  static Future<Database>? _openingDatabase;

  static Future<Database> get _db async {
    if (_database != null) return _database!;
    try {
      return await (_openingDatabase ??= _openDatabase());
    } catch (_) {
      _openingDatabase = null;
      rethrow;
    }
  }

  static Future<Database> _openDatabase() async {
    final databasePath = await getDatabasesPath();
    final db = await openDatabase(
      path.join(databasePath, 'wildsight.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE sightings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            description TEXT NOT NULL,
            location TEXT NOT NULL,
            habitat TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            photo BLOB,
            created_at INTEGER NOT NULL,
            is_saved INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE sightings ADD COLUMN is_saved INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
    );
    _database = db;
    return db;
  }

  @override
  Future<List<Sighting>> loadSightings() async {
    final rows = await (await _db).query(
      'sightings',
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Sighting.fromDatabase).toList();
  }

  @override
  Future<Sighting> saveSighting(Sighting sighting) async {
    final id = await (await _db).insert('sightings', sighting.toDatabase());
    return sighting.copyWith(id: id);
  }

  @override
  Future<Sighting> setSaved(Sighting sighting, bool isSaved) async {
    final id = sighting.id;
    if (id == null) {
      throw StateError('Cannot update a sighting that has not been saved.');
    }
    final updatedRows = await (await _db).update(
      'sightings',
      {'is_saved': isSaved ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (updatedRows != 1) {
      throw StateError('The sighting was not found in local storage.');
    }
    return sighting.copyWith(isSaved: isSaved);
  }
}

class Sighting {
  Sighting({
    required this.name,
    required this.description,
    required this.location,
    required this.habitat,
    required this.latitude,
    required this.longitude,
    this.photo,
    this.id,
    this.isSaved = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final int? id;
  final String name;
  final String description;
  final String location;
  final String habitat;
  final double latitude;
  final double longitude;
  final Uint8List? photo;
  final bool isSaved;
  final DateTime createdAt;

  IconData get icon =>
      habitat == 'Sea' ? Icons.set_meal_outlined : Icons.pets_outlined;

  Color get color =>
      habitat == 'Sea' ? const Color(0xFF568B91) : const Color(0xFF748662);

  String get time {
    final age = DateTime.now().difference(createdAt);
    if (age.inMinutes < 1) return 'now';
    if (age.inMinutes < 60) return '${age.inMinutes} min';
    if (age.inHours < 24) return '${age.inHours} hr';
    if (age.inDays < 7) return '${age.inDays} d';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  Map<String, Object?> toDatabase() => {
    'name': name,
    'description': description,
    'location': location,
    'habitat': habitat,
    'latitude': latitude,
    'longitude': longitude,
    'photo': photo,
    'created_at': createdAt.millisecondsSinceEpoch,
    'is_saved': isSaved ? 1 : 0,
  };

  factory Sighting.fromDatabase(Map<String, Object?> row) {
    return Sighting(
      name: row['name']! as String,
      description: row['description']! as String,
      location: row['location']! as String,
      habitat: row['habitat']! as String,
      latitude: (row['latitude']! as num).toDouble(),
      longitude: (row['longitude']! as num).toDouble(),
      photo: row['photo'] as Uint8List?,
      id: row['id']! as int,
      isSaved: (row['is_saved']! as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at']! as int),
    );
  }

  Sighting copyWith({int? id, bool? isSaved}) {
    return Sighting(
      id: id ?? this.id,
      name: name,
      description: description,
      location: location,
      habitat: habitat,
      latitude: latitude,
      longitude: longitude,
      photo: photo,
      isSaved: isSaved ?? this.isSaved,
      createdAt: createdAt,
    );
  }
}

Future<bool> _launchGoogleMaps(double latitude, double longitude) {
  final uri = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': '$latitude,$longitude',
  });
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

class BinocularsLogo extends StatelessWidget {
  const BinocularsLogo({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _BinocularsLogoPainter(color)),
    );
  }
}

class _BinocularsLogoPainter extends CustomPainter {
  const _BinocularsLogoPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 40;
    canvas.scale(scale);
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final detail = Paint()
      ..color = color.withValues(alpha: .72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(5, 11, 17, 31),
        const Radius.circular(5),
      ),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(23, 11, 35, 31),
        const Radius.circular(5),
      ),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(10, 5, 16, 13),
        const Radius.circular(2),
      ),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(24, 5, 30, 13),
        const Radius.circular(2),
      ),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(15, 11, 25, 16),
        const Radius.circular(2),
      ),
      fill,
    );
    canvas.drawCircle(const Offset(11, 27), 4, detail);
    canvas.drawCircle(const Offset(29, 27), 4, detail);
    canvas.drawLine(const Offset(19, 19), const Offset(21, 19), detail);
  }

  @override
  bool shouldRepaint(covariant _BinocularsLogoPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _SplashLandscapePainter extends CustomPainter {
  const _SplashLandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB7CFBE), Color(0xFF779A8C), Color(0xFF355F55)],
        ).createShader(bounds),
    );

    final sunPaint = Paint()
      ..color = const Color(0xFFF4D89C).withValues(alpha: .86);
    canvas.drawCircle(
      Offset(size.width * .76, size.height * .25),
      48,
      sunPaint,
    );

    _drawRidge(canvas, size, [
      Offset(0, size.height * .43),
      Offset(size.width * .3, size.height * .24),
      Offset(size.width * .58, size.height * .46),
      Offset(size.width, size.height * .27),
    ], const Color(0xFF8DAA93));
    _drawRidge(canvas, size, [
      Offset(0, size.height * .57),
      Offset(size.width * .28, size.height * .39),
      Offset(size.width * .59, size.height * .58),
      Offset(size.width, size.height * .4),
    ], const Color(0xFF587B68));

    final water = Path()
      ..moveTo(0, size.height * .53)
      ..quadraticBezierTo(
        size.width * .55,
        size.height * .47,
        size.width,
        size.height * .56,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      water,
      Paint()..color = const Color(0xFF365F59).withValues(alpha: .79),
    );

    final waterline = Paint()
      ..color = const Color(0xFFE6D9B6).withValues(alpha: .45)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 13; i++) {
      final y = size.height * (.61 + i * .027);
      final x = size.width * ((i * 37 % 83) / 100);
      canvas.drawLine(
        Offset(x, y),
        Offset(x + 24 + (i % 3) * 13, y),
        waterline,
      );
    }

    final foreground = Paint()..color = const Color(0xFF183B31);
    for (final xFactor in [.03, .12, .89, .97]) {
      final x = size.width * xFactor;
      final treeHeight = size.height * (xFactor < .2 ? .54 : .45);
      _drawPine(canvas, Offset(x, size.height * .61), treeHeight, foreground);
    }
    _drawDeer(
      canvas,
      Offset(size.width * .73, size.height * .57),
      size.width * .23,
    );
  }

  static void _drawRidge(
    Canvas canvas,
    Size size,
    List<Offset> points,
    Color color,
  ) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  static void _drawPine(
    Canvas canvas,
    Offset base,
    double height,
    Paint paint,
  ) {
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(base.dx, base.dy - height * .22),
        width: height * .045,
        height: height * .44,
      ),
      paint,
    );
    for (var layer = 0; layer < 3; layer++) {
      final top = base.dy - height + layer * height * .23;
      final spread = height * (.20 - layer * .035);
      final path = Path()
        ..moveTo(base.dx, top)
        ..lineTo(base.dx - spread, base.dy - layer * height * .12)
        ..lineTo(base.dx + spread, base.dy - layer * height * .12)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  static void _drawDeer(Canvas canvas, Offset base, double width) {
    final paint = Paint()..color = const Color(0xFF263D32);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(base.dx, base.dy - width * .23),
        width: width * .62,
        height: width * .28,
      ),
      paint,
    );
    canvas.drawCircle(
      Offset(base.dx + width * .31, base.dy - width * .39),
      width * .105,
      paint,
    );
    final legs = Paint()
      ..color = const Color(0xFF263D32)
      ..strokeWidth = width * .047
      ..strokeCap = StrokeCap.round;
    for (final x in [-.20, -.04, .18, .32]) {
      canvas.drawLine(
        Offset(base.dx + width * x, base.dy - width * .17),
        Offset(base.dx + width * (x + .02), base.dy + width * .03),
        legs,
      );
    }
    final antlers = Paint()
      ..color = const Color(0xFF263D32)
      ..strokeWidth = width * .027
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(base.dx + width * .34, base.dy - width * .47),
      Offset(base.dx + width * .39, base.dy - width * .64),
      antlers,
    );
    canvas.drawLine(
      Offset(base.dx + width * .39, base.dy - width * .58),
      Offset(base.dx + width * .46, base.dy - width * .64),
      antlers,
    );
    canvas.drawLine(
      Offset(base.dx + width * .38, base.dy - width * .59),
      Offset(base.dx + width * .33, base.dy - width * .65),
      antlers,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FeatureLandscapePainter extends CustomPainter {
  const _FeatureLandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD3C69A), Color(0xFF94A27A), Color(0xFF466957)],
        ).createShader(Offset.zero & size),
    );
    final sun = Paint()..color = const Color(0xFFF4D997).withValues(alpha: .85);
    canvas.drawCircle(Offset(size.width * .76, size.height * .32), 30, sun);
    _SplashLandscapePainter._drawRidge(canvas, size, [
      Offset(0, size.height * .59),
      Offset(size.width * .27, size.height * .34),
      Offset(size.width * .51, size.height * .55),
      Offset(size.width, size.height * .31),
    ], const Color(0xFF849478));
    _SplashLandscapePainter._drawRidge(canvas, size, [
      Offset(0, size.height * .68),
      Offset(size.width * .3, size.height * .48),
      Offset(size.width * .68, size.height * .67),
      Offset(size.width, size.height * .47),
    ], const Color(0xFF587661));
    final foreground = Paint()..color = const Color(0xFF264D3C);
    for (final x in [.69, .79, .9, .98]) {
      _SplashLandscapePainter._drawPine(
        canvas,
        Offset(size.width * x, size.height * .92),
        size.height * (x == .79 ? .65 : .46),
        foreground,
      );
    }
    _SplashLandscapePainter._drawDeer(
      canvas,
      Offset(size.width * .64, size.height * .94),
      size.width * .14,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CardLandscapePainter extends CustomPainter {
  const _CardLandscapePainter({required this.sighting});

  final Sighting sighting;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(sighting.color, const Color(0xFFD6D1A5), .55)!,
            sighting.color,
          ],
        ).createShader(bounds),
    );
    if (sighting.habitat == 'Sea') {
      final wavePaint = Paint()
        ..color = Colors.white.withValues(alpha: .24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (var row = 0; row < 3; row++) {
        final y = size.height * (.58 + row * .14);
        final path = Path()
          ..moveTo(0, y)
          ..quadraticBezierTo(size.width * .25, y - 5, size.width * .5, y)
          ..quadraticBezierTo(size.width * .75, y + 5, size.width, y);
        canvas.drawPath(path, wavePaint);
      }
    } else {
      final leafPaint = Paint()..color = Colors.white.withValues(alpha: .16);
      for (var i = 0; i < 5; i++) {
        final x = size.width * (.12 + (i * 29 % 82) / 100);
        final y = size.height * (.2 + (i * 17 % 62) / 100);
        canvas.drawCircle(Offset(x, y), 4 + (i % 3) * 2, leafPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CardLandscapePainter oldDelegate) =>
      oldDelegate.sighting.color != sighting.color ||
      oldDelegate.sighting.habitat != sighting.habitat;
}
