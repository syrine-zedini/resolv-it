import 'dart:collection';
import 'package:animate_do/animate_do.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage>
    with SingleTickerProviderStateMixin {
  int totalTickets = 0;
  int totalUsers = 0;
  int availableTechnicians = 1;

  final Map<String, int> _monthlyTickets = {};
  final Map<String, int> _userRoles = {
    'admin': 0,
    'technician': 0,
    'client': 0,
  };

  bool _isLoading = true;
  String? _errorMessage;

  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('fr_FR', null).then((_) {
      _loadStats();
      _loadStatistics();
    });

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
  }

  Future<void> _loadStats() async {
    try {
      final usersSnapshot = await FirebaseFirestore.instance.collection('users').get();
      final ticketsSnapshot = await FirebaseFirestore.instance.collection('tickets').get();

      setState(() {
        totalUsers = usersSnapshot.size;
        totalTickets = ticketsSnapshot.size;
        availableTechnicians = 1;
      });
    } catch (e) {
      debugPrint('Erreur loading stats: $e');
    }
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

      final usersQuery = await FirebaseFirestore.instance.collection('users').get();

      final Map<String, int> tempTickets = {};
      for (final doc in ticketsQuery.docs) {
        final timestamp = doc['created_at'] as Timestamp? ?? Timestamp.now();
        final date = timestamp.toDate();
        final monthYear = '${date.month.toString().padLeft(2, '0')}/${date.year}';
        tempTickets[monthYear] = (tempTickets[monthYear] ?? 0) + 1;
      }

      final Map<String, int> tempRoles = {
        'admin': 0,
        'technician': 0,
        'client': 0,
      };

      for (final doc in usersQuery.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final role = (data.containsKey('role') && data['role'] is String)
            ? data['role'].toString().toLowerCase().trim()
            : 'client';

        if (!tempRoles.containsKey(role)) {
          tempRoles[role] = 0;
        }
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
        _errorMessage = 'Erreur lors du chargement des données: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String currentDate =
    DateFormat('EEEE dd MMMM yyyy', 'fr_FR').format(DateTime.now());
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFFEDF3FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF91D4FF),
        centerTitle: true,
        automaticallyImplyLeading: false,
        elevation: 0,
        title: Column(
          children: [
            FadeInDown(
              child: Text(
                '📊 Tableau de Bord',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  fontSize: 20,
                ),
              ),
            ),
            FadeInDown(
              delay: const Duration(milliseconds: 200),
              child: Text(
                currentDate,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: Colors.white70,
                ),
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? Center(
        child: ElasticIn(
          child: CircularProgressIndicator(
            valueColor: const AlwaysStoppedAnimation(Color(0xFF91D4FF)),
          ),
        ),
      )
          : _errorMessage != null
          ? _buildError()
          : RefreshIndicator(
        onRefresh: () async {
          await _loadStats();
          await _loadStatistics();
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundImage:
                    AssetImage('assets/images/admine.jpg'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Bienvenue dans votre espace admin !',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo.shade800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCardRapid(
                          title: 'Total tickets',
                          value: totalTickets.toString(),
                          color: const Color(0xFF3EB3F3),
                          icon: Icons.confirmation_num,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCardRapid(
                          title: 'Utilisateurs',
                          value: totalUsers.toString(),
                          color: const Color(0xFF2DD6A7),
                          icon: Icons.people,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: SizedBox(
                      width: size.width * 0.7,
                      child: _buildStatCardRapid(
                        title: 'Techniciens dispo',
                        value: availableTechnicians.toString(),
                        color: const Color(0xFFF5B143),
                        icon: Icons.engineering,
                        centerContent: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FadeInUp(
                delay: const Duration(milliseconds: 200),
                child: _buildChartCard(
                  title: "👥 Répartition des Rôles",
                  child: _buildRolesChart(),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCardRapid({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
    bool centerContent = false,
  }) {
    return ScaleTransition(
      scale: CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black12.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment:
          centerContent ? MainAxisAlignment.center : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(10),
              child: Icon(icon, size: 28, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard({required String title, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: GoogleFonts.poppins(
                  fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          SizedBox(height: 250, child: child),
        ],
      ),
    );
  }

  Widget _buildRolesChart() {
    final total = _userRoles.values.fold(0, (sum, v) => sum + v);
    return PieChart(
      PieChartData(
        centerSpaceRadius: 60,
        sectionsSpace: 2,
        sections: _userRoles.entries.map((e) {
          final pct = total > 0 ? e.value / total * 100 : 0;
          return PieChartSectionData(
            value: e.value.toDouble(),
            title: "${e.value}\n${pct.toStringAsFixed(1)}%",
            color: _getRoleColor(e.key.toLowerCase().trim()),
            radius: 50,
            titleStyle: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.white,
            ),
          );
        }).toList(),
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return const Color(0xFF2DD6A7); // Vert
      case 'technician':
        return const Color(0xFFF5B143); // Jaune/orange
      case 'client':
        return const Color(0xFF3EB3F3); // Bleu
      default:
        return Colors.grey;
    }
  }

  Widget _buildError() {
    return Center(
      child: Text(_errorMessage ?? "Erreur", style: GoogleFonts.poppins()),
    );
  }
}
