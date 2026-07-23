import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/dashboard_stats.dart';
import '../models/glucose_reading.dart';
import '../services/libre_link_service.dart';
import '../widgets/dashboard_faces.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.service});

  final LibreLinkService service;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  LibrePatient? _patient;
  List<GlucoseReading> _history = [];
  String? _error;
  bool _loading = true;
  Timer? _refreshTimer;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _bg = Color(0xFF0A0614);
  static const _accent = Color(0xFF00F5FF);
  static const _amber = Color(0xFFFFD700);
  static const _red = Color(0xFFFF3366);

  static const List<String> _faceNames = ['Navy Rings', 'Purple Gauge', 'Minimal Mono', 'Big Number'];

  @override
  void initState() {
    super.initState();
    _loadData();
    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (_) => _loadData());
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _clockTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final connections = await widget.service.getConnections();
      if (connections.isEmpty) {
        if (!mounted) return;
        setState(() {
          _error = 'No connected sensors found on this account.';
          _loading = false;
        });
        return;
      }
      final patient = connections.first;
      final history = await widget.service.getGraph(patient.patientId);

      if (!mounted) return;
      setState(() {
        _patient = patient;
        _history = history;
        _error = null;
        _loading = false;
        _now = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Color _colorForValue(double value, int low, int high) {
    if (value < low) return _red;
    if (value > high) return _amber;
    return const Color(0xFF00F5FF);
  }

  String _formatAge(int minutes) {
    if (minutes < 1) return 'now';
    if (minutes < 60) return '${minutes}m ago';
    final hours = (minutes / 60).floor();
    return '${hours}h ago';
  }

  String _deltaText() {
    if (_history.length < 2) return '';
    final delta = (_history.last.value - _history[_history.length - 2].value).round();
    if (delta == 0) return '';
    final sign = delta > 0 ? '+' : '';
    return '$sign$delta';
  }

  void _openFacePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1433),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      isScrollControlled: true,
      builder: (context) {
        final maxHeight = MediaQuery.of(context).size.height * 0.85;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(height: 12),
                  const Text('Dashboard style', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  for (var i = 0; i < _faceNames.length; i++)
                    ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      title: Text(_faceNames[i], style: const TextStyle(color: Colors.white, fontSize: 14)),
                      trailing: i == _currentPage ? const Icon(Icons.check_rounded, color: _accent, size: 20) : null,
                      onTap: () {
                        Navigator.pop(context);
                        _pageController.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOut,
                        );
                      },
                    ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _accent))
            : _error != null
                ? _buildError()
                : _buildDashboard(),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white30, size: 44),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    final patient = _patient!;
    final latest = _history.isNotEmpty ? _history.last : patient.latest;
    final ageMinutes = latest != null ? _now.difference(latest.timestamp).inMinutes : null;
    final color =
        latest != null ? _colorForValue(latest.value, patient.targetLow, patient.targetHigh) : Colors.white38;

    final stats = DashboardStats.compute(
      history: _history,
      targetLow: patient.targetLow,
      targetHigh: patient.targetHigh,
      now: _now,
    );

    final faceData = FaceData(
      patient: patient,
      latest: latest,
      history: _history,
      stats: stats,
      statusColor: color,
      deltaText: _deltaText(),
    );

    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    DateFormat('h:mm').format(_now),
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.wifi_rounded, color: Colors.white54, size: 14),
                  const SizedBox(width: 8),
                  Text(
                    ageMinutes != null ? _formatAge(ageMinutes) : '—',
                    style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              GestureDetector(
                onTap: _openFacePicker,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.menu_rounded, color: Colors.white54, size: 22),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (i) => setState(() => _currentPage = i),
              children: [
                NavyRingFace(data: faceData),
                PurpleGaugeFace(data: faceData),
                MinimalWatchFace(data: faceData),
                BigNumberFace(data: faceData),
              ],
            ),
          ),
        ],
      ),
    );
  }
}