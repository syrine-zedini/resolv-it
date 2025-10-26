import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import 'package:pfaproject/auth/login_page.dart';
import 'package:pfaproject/dashboard/client/profil.dart';
import 'package:pfaproject/dashboard/client/mestickets.dart';
import 'package:pfaproject/dashboard/client/chatbot.dart';
import 'package:pfaproject/dashboard/client/resultat.dart';

class AjoutTicketPage extends StatelessWidget {
  const AjoutTicketPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau Ticket')),
      body: const Center(child: Text('Formulaire d\'ajout de ticket')),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentNavIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int allTickets = 0;
  int pendingTickets = 0;
  int openTickets = 0;
  int resolvedTickets = 0;
  int closedTickets = 0;
  int unreadNotifications = 0;
  StreamSubscription<QuerySnapshot>? _ticketsSubscription;
  StreamSubscription<QuerySnapshot>? _notificationsSubscription;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _fetchTicketCounts();
    _setupNotificationsListener();
    _setupTicketStatusListener();
  }

  @override
  void dispose() {
    _ticketsSubscription?.cancel();
    _notificationsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _setupNotificationsListener() async {
    final user = _auth.currentUser;
    if (user == null) return;

    _notificationsSubscription = _firestore
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        setState(() {
          unreadNotifications = snapshot.docs.where((doc) => !(doc['read'] as bool)).length;
        });
      }
    });
  }

  Future<void> _fetchTicketCounts() async {
    final user = _auth.currentUser;
    if (user == null) return;

    _ticketsSubscription = _firestore
        .collection('tickets')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      int open = 0, resolved = 0, closed = 0, pending = 0;

      for (var doc in snapshot.docs) {
        final status = (doc.data()['status'] as String?) ?? 'open';
        final assignedTo = doc.data()['assignedTo'] as String?;

        if (status == 'resolved' || status == 'resolver' || status == 'résolu') {
          resolved++;
        } else if (status == 'closed' || status == 'fermé') {
          closed++;
        } else if (status == 'pending' && assignedTo != null) {
          pending++;
        } else if (status == 'open') {
          open++;
        }
      }

      if (mounted) {
        setState(() {
          openTickets = open;
          resolvedTickets = resolved;
          closedTickets = closed;
          pendingTickets = pending;
          allTickets = openTickets + resolvedTickets + closedTickets + pendingTickets;
        });
      }
    });
  }

  Future<void> _setupTicketStatusListener() async {
    final user = _auth.currentUser;
    if (user == null) return;

    _firestore
        .collection('tickets')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) async {
      for (var doc in snapshot.docChanges) {
        if (doc.type == DocumentChangeType.modified) {
          final data = doc.doc.data() as Map<String, dynamic>;
          final status = data['status'] as String? ?? 'open';
          final assignedTo = data['assignedTo'] as String?;
          final ticketId = doc.doc.id;
          final ticketSubject = data['subject'] as String? ?? 'Sans sujet';
          final result = data['resultat'] as String?;

          if (assignedTo != null && !(data['assignmentNotified'] ?? false)) {
            await _sendNotification(
              user!.uid,
              'Ticket assigné',
              'Votre ticket "$ticketSubject" a été pris en charge par notre équipe technique.',
              ticketSubject,
            );

            await _firestore.collection('tickets').doc(ticketId).update({
              'assignmentNotified': true,
              'status': 'pending',
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }

          if ((status == 'resolved' || status == 'resolver' || status == 'résolu') && !(data['resolutionNotified'] ?? false)) {
            String resolutionMessage = 'Votre ticket "$ticketSubject" a été résolu.';
            if (result != null) {
              resolutionMessage += ' Résultat : $result';
            }
            await _sendNotification(user!.uid, 'Ticket résolu', resolutionMessage, ticketSubject);
            await _firestore.collection('tickets').doc(ticketId).update({
              'resolutionNotified': true,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }

          if (status == 'open' && !(data['openNotified'] ?? false)) {
            await _sendNotification(
              user!.uid,
              'Ticket ouvert',
              'Votre ticket "$ticketSubject" est en cours de traitement.',
              ticketSubject,
            );
            if (mounted) {
              setState(() {
                pendingTickets++;
              });
            }
            await _firestore.collection('tickets').doc(ticketId).update({
              'openNotified': true,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }

          if (status == 'closed' && !(data['closedNotified'] ?? false)) {
            if (mounted) {
              setState(() {
                pendingTickets--;
              });
            }
            await _sendNotification(
              user!.uid,
              'Ticket fermé',
              'Votre ticket "$ticketSubject" a été fermé.',
              ticketSubject,
            );
            await _firestore.collection('tickets').doc(ticketId).update({
              'closedNotified': true,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }
    });
  }

  Future<void> _sendNotification(String userId, String title, String message, String ticketSubject) async {
    final cleanMessage = message
        .replaceAll(RegExp(r'ticket \S+'), 'ticket')
        .replaceAll(RegExp(r'technicien \S+'), 'notre équipe');

    final notificationRef = _firestore.collection('notifications').doc();
    await notificationRef.set({
      'userId': userId,
      'title': title,
      'message': cleanMessage,
      'ticketSubject': ticketSubject,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _markNotificationAsRead(String notificationId) async {
    try {
      final doc = await _firestore.collection('notifications').doc(notificationId).get();
      if (doc.exists && doc.data()?['userId'] == _auth.currentUser?.uid) {
        await _firestore.collection('notifications').doc(notificationId).update({
          'read': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  Future<void> _showNotifications(BuildContext context) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notifications'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('notifications')
                .where('userId', isEqualTo: user.uid)
                .limit(100)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    "Erreur de chargement: ${snapshot.error}",
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("Aucune notification"));
              }

              final notifications = snapshot.data!.docs;
              final unreadCount = notifications.where((doc) => !(doc['read'] as bool)).length;

              return Column(
                children: [
                  if (unreadCount > 0)
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () async {
                            for (final doc in notifications.where((doc) => !doc['read'])) {
                              await _markNotificationAsRead(doc.id);
                            }
                          },
                          child: const Text('Tout marquer comme lu'),
                        ),
                      ),
                    ),
                  Expanded(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: notifications.length,
                      itemBuilder: (context, index) {
                        final notification = notifications[index];
                        final data = notification.data() as Map<String, dynamic>;
                        final date = data['createdAt']?.toDate();
                        final formattedDate = date != null
                            ? DateFormat('dd/MM/yyyy HH:mm').format(date)
                            : 'Date inconnue';
                        final isResolved = data['title'] == 'Ticket résolu';
                        final resultMatch = RegExp(r'Résultat : (.+)$').firstMatch(data['message'] ?? '');

                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: data['read'] ? null : Colors.blue.withOpacity(0.1),
                          child: ListTile(
                            title: Text(
                              data['title'] ?? 'Sans titre',
                              style: TextStyle(
                                fontWeight: data['read'] ? FontWeight.normal : FontWeight.bold,
                                color: isResolved ? Colors.green : null,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data['message'] ?? 'Aucun message',
                                  style: TextStyle(
                                    color: isResolved ? Colors.green : null,
                                  ),
                                ),
                                if (resultMatch != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      'Solution: ${resultMatch.group(1) ?? ''}',
                                      style: const TextStyle(
                                        color: Colors.green,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                Text(
                                  'Sujet: ${data['ticketSubject'] ?? 'Problème de réseau'}',
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                                Text(
                                  formattedDate,
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                              ],
                            ),
                            trailing: !data['read']
                                ? IconButton(
                              icon: const Icon(Icons.circle, color: Colors.blue, size: 12),
                              onPressed: () => _markNotificationAsRead(notification.id),
                            )
                                : null,
                            onTap: () {
                              _markNotificationAsRead(notification.id);
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MesTicketsPage(),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _navigateToMesTickets(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MesTicketsPage()),
    );
  }

  void _navigateToResolvedTickets(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ResultatTicketsPage()),
    );
  }

  void _navigateToHelp(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChatBotPage()),
    );
  }

  void _logout(BuildContext context) {
    FirebaseAuth.instance.signOut();
    Navigator.pop(context);
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (Route<dynamic> route) => false,
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(FirebaseAuth.instance.currentUser?.displayName ?? 'Utilisateur'),
            accountEmail: Text(FirebaseAuth.instance.currentUser?.email ?? ''),
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/pictor_logo.jpg'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          _buildDrawerItem(Icons.dashboard, 'Dashboard', 0, () {}),
          _buildDrawerItem(Icons.confirmation_number, 'Mes tickets', 1, () => _navigateToMesTickets(context)),
          _buildDrawerItem(Icons.check_circle, 'Tickets résolus', 2, () => _navigateToResolvedTickets(context)),
          const Divider(),
          _buildDrawerItem(Icons.help, 'Aide', 4, () => _navigateToHelp(context)),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String text, int index, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: _getIconColor(index)),
      title: Text(text, style: TextStyle(color: _getTextColor(index))),
      selected: _currentNavIndex == index,
      selectedTileColor: Colors.blue.withOpacity(0.1),
      onTap: () {
        setState(() => _currentNavIndex = index);
        onTap();
      },
    );
  }

  Color _getIconColor(int index) =>
      _currentNavIndex == index ? Colors.blue : Colors.grey[700]!;

  Color _getTextColor(int index) =>
      _currentNavIndex == index ? Colors.blue : Colors.black87;

  Widget _buildProfileButton() {
    return Row(
      children: [
        const CircleAvatar(
          radius: 18,
          backgroundImage: AssetImage('assets/images/profile_icon.jpg'),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'profile') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilPage()),
              );
            } else if (value == 'logout') {
              _logout(context);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem<String>(
              value: 'profile',
              child: Row(children: [
                Icon(Icons.person),
                SizedBox(width: 8),
                Text('Mon profil'),
              ]),
            ),
            const PopupMenuItem<String>(
              value: 'logout',
              child: Row(children: [
                Icon(Icons.logout, color: Colors.blue),
                SizedBox(width: 8),
                Text('Déconnexion', style: TextStyle(color: Colors.blue)),
              ]),
            ),
          ],
          child: const Icon(Icons.arrow_drop_down),
        ),
      ],
    );
  }

  Widget _buildBreadcrumbs() {
    return Wrap(
      children: [
        Text('Accueil', style: TextStyle(color: Colors.grey[600])),
        const Icon(Icons.chevron_right, color: Colors.grey, size: 16),
        Text('Navigation', style: TextStyle(color: Colors.grey[600])),
        const Icon(Icons.chevron_right, color: Colors.grey, size: 16),
        const Text('Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildTicketCard(IconData icon, String title, int count, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 28, color: color),
            const SizedBox(height: 8),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            Text(
              '$count',
              style: Theme.of(context)
                  .textTheme
                  .headlineLarge
                  ?.copyWith(fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketOverviewCards(bool isSmallScreen) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: isSmallScreen ? 2 : 4,
      childAspectRatio: 1.2,
      crossAxisSpacing: 12.0,
      mainAxisSpacing: 12.0,
      children: [
        _buildTicketCard(Icons.grid_on, 'Tous', allTickets, Colors.blue),
        _buildTicketCard(Icons.check_circle, 'Résolues', resolvedTickets, Colors.green),
        _buildTicketCard(Icons.lock_open, 'Ouverts', openTickets, Colors.green),
        _buildTicketCard(Icons.lock_outline, 'Fermés', closedTickets, Colors.red),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildChartLegend(bool isSmallScreen) {
    return Wrap(
      spacing: isSmallScreen ? 8 : 16,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        _buildLegendItem('Fermés', const Color(0xFF4285F4)),
        _buildLegendItem('Ouverts', const Color(0xFF34A853)),
        _buildLegendItem('Résolues', const Color(0xFFFBBC05)),
      ],
    );
  }

  Widget _buildTicketOverviewChart(bool isSmallScreen) {
    final total = allTickets > 0 ? allTickets : 1; // Avoid division by zero
    final sections = <_PieChartSection>[];

    sections.add(_PieChartSection(closedTickets / total, const Color(0xFF4285F4))); // Fermés
    sections.add(_PieChartSection(openTickets / total, const Color(0xFF34A853))); // Ouverts
    sections.add(_PieChartSection(resolvedTickets / total, const Color(0xFFFBBC05))); // Résolues

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Center(
              child: SizedBox(
                width: isSmallScreen ? 180 : 220,
                height: isSmallScreen ? 180 : 220,
                child: CustomPaint(painter: _PieChartPainter(sections)),
              ),
            ),
            const SizedBox(height: 16),
            _buildChartLegend(isSmallScreen),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      key: _scaffoldKey,
      drawer: isSmallScreen ? _buildDrawer(context) : null,
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text('Dashboard'),
        leading: isSmallScreen
            ? IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => _scaffoldKey.currentState!.openDrawer(),
        )
            : null,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications),
                onPressed: () => _showNotifications(context),
              ),
              if (unreadNotifications > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '$unreadNotifications',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          _buildProfileButton(),
        ],
      ),
      body: Row(
        children: [
          if (!isSmallScreen) SizedBox(width: 250, child: _buildDrawer(context)),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildBreadcrumbs(),
                  const SizedBox(height: 16),
                  Text(
                    'Tickets - Vue d\'ensemble',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildTicketOverviewCards(isSmallScreen),
                  const SizedBox(height: 24),
                  _buildTicketOverviewChart(isSmallScreen),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PieChartSection {
  final double percentage;
  final Color color;
  _PieChartSection(this.percentage, this.color);
}

class _PieChartPainter extends CustomPainter {
  final List<_PieChartSection> sections;
  _PieChartPainter(this.sections);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    double startAngle = -3.14 / 2;

    for (var sec in sections) {
      if (sec.percentage > 0) {
        final sweep = 2 * 3.14 * sec.percentage;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          startAngle,
          sweep,
          true,
          Paint()..color = sec.color,
        );
        startAngle += sweep;
      }
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}