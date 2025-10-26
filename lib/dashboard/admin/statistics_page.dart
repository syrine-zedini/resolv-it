import 'dart:collection';
import 'package:animate_do/animate_do.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StatisticsDashboard extends StatefulWidget {
  const StatisticsDashboard({super.key});

  @override
  State<StatisticsDashboard> createState() => _StatisticsDashboardState();
}

class _StatisticsDashboardState extends State<StatisticsDashboard> {
  final Map<String, int> _monthlyTickets = {};
  final Map<String, int> _userRoles = {
    'admin': 0,
    'technicien': 0,
    'utilisateur': 0,
  };

  bool _isLoading = true;
  String? _errorMessage;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('fr_FR', null).then((_) {
      _loadStatistics();
      _loadNote();
    });
  }

  Future<void> _loadStatistics() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final ticketsQuery = await FirebaseFirestore.instance
          .collection('tickets')
          .orderBy('created_at')
          .get();

      final usersQuery =
      await FirebaseFirestore.instance.collection('users').get();

      final Map<String, int> tempTickets = {};
      for (final doc in ticketsQuery.docs) {
        final timestamp = doc['created_at'] as Timestamp? ?? Timestamp.now();
        final date = timestamp.toDate();
        final monthYear =
            '${date.month.toString().padLeft(2, '0')}/${date.year}';
        tempTickets[monthYear] = (tempTickets[monthYear] ?? 0) + 1;
      }

      final Map<String, int> tempRoles = {
        'admin': 0,
        'technicien': 0,
        'utilisateur': 0,
      };
      for (final doc in usersQuery.docs) {
        final role =
        (doc['role'] as String? ?? 'utilisateur').toLowerCase().trim();
        tempRoles[role] = (tempRoles[role] ?? 0) + 1;
      }

      setState(() {
        _monthlyTickets
          ..clear()
          ..addAll(SplayTreeMap<String, int>.from(tempTickets));
        _userRoles
          ..clear()
          ..addAll(tempRoles);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage =
        'Erreur lors du chargement des données: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveNote() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dashboard_note', _noteController.text);
  }

  Future<void> _loadNote() async {
    final prefs = await SharedPreferences.getInstance();
    _noteController.text = prefs.getString('dashboard_note') ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final String currentDate =
    DateFormat('EEEE dd MMMM yyyy', 'fr_FR').format(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(
          'Dashboard',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF00AEEF),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadStatistics,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? _buildError()
          : _buildContent(),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF00AEEF),
        onPressed: () {
          _scrollController.animateTo(0,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut);
        },
        child: const Icon(Icons.arrow_upward, color: Colors.white),
      ),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: _loadStatistics,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tickets - Vue d\'ensemble',
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            _buildTicketOverview(),
            const SizedBox(height: 30),
            _buildPieChartSummary(),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketOverview() {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildSimpleStatCard(
            'Tous', '2', Icons.grid_view, const Color(0xFF00AEEF)),
        _buildSimpleStatCard('En cours', '1', Icons.hourglass_bottom,
            Colors.amber.shade700),
        _buildSimpleStatCard(
            'Ouverts', '1', Icons.check_circle_outline, const Color(0xFF007F00)),
        _buildSimpleStatCard('Fermés', '0', Icons.cancel_outlined,
            Colors.red.shade700),
      ],
    );
  }

  Widget _buildSimpleStatCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      width: (MediaQuery.of(context).size.width / 2) - 32,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.grey.shade200,
              blurRadius: 6,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildPieChartSummary() {
    final total = _userRoles.values.fold(0, (sum, v) => sum + v);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 6)]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Répartition des Rôles",
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 50,
                sectionsSpace: 2,
                sections: _userRoles.entries.map((e) {
                  final pct = total > 0 ? e.value / total * 100 : 0;
                  return PieChartSectionData(
                    value: e.value.toDouble(),
                    title: "${e.value}\n${pct.toStringAsFixed(1)}%",
                    color: _getRoleColor(e.key),
                    radius: 50,
                    titleStyle: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.white),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return const Color(0xFF00AEEF);
      case 'technicien':
        return const Color(0xFF00C4B4);
      default:
        return const Color(0xFFFF6B6B);
    }
  }

  Widget _buildError() {
    return Center(
      child: Text(_errorMessage ?? "Erreur", style: GoogleFonts.poppins(color: Colors.black87)),
    );
  }
}