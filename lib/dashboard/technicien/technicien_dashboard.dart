import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pfaproject/auth/login_page.dart';
import 'package:intl/intl.dart';
import 'profile.dart';

class DashboardTechnicien extends StatefulWidget {
  const DashboardTechnicien({Key? key}) : super(key: key);

  @override
  State<DashboardTechnicien> createState() => _DashboardTechnicienState();
}

class _DashboardTechnicienState extends State<DashboardTechnicien> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final currentUser = FirebaseAuth.instance.currentUser;
  final _firestore = FirebaseFirestore.instance;

  final List<Tab> _tabs = const [
    Tab(icon: Icon(Icons.list_alt)),
    Tab(icon: Icon(Icons.analytics)),
    Tab(icon: Icon(Icons.history)),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    if (currentUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      });
    }
  }

  Future<void> _markNotificationAsRead(String notificationId) async {
    try {
      final doc = await _firestore.collection('notifications').doc(notificationId).get();
      if (doc.exists && doc.data()?['userId'] == currentUser?.uid) {
        await _firestore.collection('notifications').doc(notificationId).update({
          'read': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur lors de la mise à jour de la notification: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showNotifications(BuildContext context) async {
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
                .where('userId', isEqualTo: currentUser?.uid)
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
              final notificationCount =
                  notifications.where((doc) => !(doc['read'] as bool)).length;

              return Column(
                children: [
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

                        return ListTile(
                          title: Text(data['title'] ?? 'Sans titre'),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(data['message'] ?? 'Aucun message'),
                              Text(
                                formattedDate,
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                          trailing: !(data['read'] as bool)
                              ? IconButton(
                            icon: const Icon(Icons.circle,
                                color: Colors.blue, size: 12),
                            onPressed: () =>
                                _markNotificationAsRead(notification.id),
                          )
                              : null,
                          onTap: () {
                            _markNotificationAsRead(notification.id);
                            Navigator.pop(context);
                            if (data['ticketId'] != null) {
                              // Navigation vers le ticket si nécessaire
                            }
                          },
                        );
                      },
                    ),
                  ),
                  if (notificationCount > 0)
                    TextButton(
                      onPressed: () async {
                        final unreadNotifications = notifications
                            .where((doc) => !(doc['read'] as bool));
                        for (final notification in unreadNotifications) {
                          await _markNotificationAsRead(notification.id);
                        }
                      },
                      child: const Text('Tout marquer comme lu'),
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

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _statusColor(String? status) {
    switch (status) {
      case "open":
        return const Color(0xFF4285F4);
      case "in_progress":
        return const Color(0xFFFBBC05);
      case "resolved":
        return const Color(0xFF34A853);
      case "closed":
        return const Color(0xFFEA4335);
      default:
        return Colors.grey;
    }
  }

  IconData _statusIcon(String? status) {
    switch (status) {
      case "open":
        return Icons.fiber_new;
      case "in_progress":
        return Icons.hourglass_top;
      case "resolved":
        return Icons.check_circle;
      case "closed":
        return Icons.lock;
      default:
        return Icons.help_outline;
    }
  }

  Future<void> _updateTicket(String ticketId) async {
    String duree = '';
    String resultat = '';
    final currentUser = FirebaseAuth.instance.currentUser;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text("Mettre à jour le ticket",
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: InputDecoration(
                  labelText: "Durée estimée",
                  hintText: "ex: 1 jour",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  prefixIcon: const Icon(Icons.timer),
                ),
                onChanged: (value) => duree = value,
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: InputDecoration(
                  labelText: "Résultat / Solution",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  prefixIcon: const Icon(Icons.description),
                ),
                maxLines: 3,
                onChanged: (value) => resultat = value,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text("Annuler",
                style: TextStyle(color: Colors.grey)),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4285F4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text("Enregistrer"),
            onPressed: () async {
              if (resultat.isEmpty && duree.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Veuillez remplir au moins un champ"),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }

              try {
                // Créer l'objet de mise à jour
                Map<String, dynamic> updateData = {
                  'updatedAt': FieldValue.serverTimestamp(),
                };

                // Mettre à jour la durée si remplie
                if (duree.isNotEmpty) {
                  updateData['duree'] = duree;
                }

                // Mettre à jour le résultat et le statut si rempli
                if (resultat.isNotEmpty) {
                  updateData['resultat'] = resultat;
                  updateData['status'] = 'resolved';
                  updateData['dateResolution'] = FieldValue.serverTimestamp();
                  updateData['resolvedBy'] = currentUser?.uid;
                  updateData['resolvedByName'] = currentUser?.displayName ?? 'Technicien';
                } else if (duree.isNotEmpty) {
                  updateData['status'] = 'in_progress';
                }

                // Effectuer la mise à jour dans Firestore
                await _firestore.collection('tickets').doc(ticketId).update(updateData);

                // Envoyer une notification si le ticket est résolu
                if (resultat.isNotEmpty) {
                  final ticketDoc = await _firestore.collection('tickets').doc(ticketId).get();
                  final ticketData = ticketDoc.data() as Map<String, dynamic>?;

                  if (ticketData != null && ticketData['assignedBy'] != null) {
                    await _firestore.collection('notifications').add({
                      'userId': ticketData['assignedBy'],
                      'title': 'Ticket résolu',
                      'message': 'Le ticket "${ticketData['subject'] ?? 'Sans titre'}" a été résolu',
                      'ticketId': ticketId,
                      'read': false,
                      'createdAt': FieldValue.serverTimestamp(),
                      'type': 'ticket_resolved',
                    });
                  }
                }

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Ticket mis à jour avec succès"),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Erreur: ${e.toString()}"),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTicketOverview() {
    if (currentUser == null) {
      return const Center(child: Text("Utilisateur non connecté"));
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildHeader("Mes tickets assignés"),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('tickets')
                  .where('assignedTo', isEqualTo: currentUser?.uid)
                  .limit(100)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFF4285F4)),
                  );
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
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.assignment,
                            size: 60, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          "Aucun ticket assigné",
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final tickets = snapshot.data!.docs;

                return ListView.separated(
                  itemCount: tickets.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final ticket = tickets[index];
                    final data = ticket.data() as Map<String, dynamic>;
                    final dateCreation = data['createdAt']?.toDate();
                    final formattedDate = dateCreation != null
                        ? DateFormat('dd/MM/yyyy HH:mm').format(dateCreation)
                        : 'Date inconnue';
                    final assignedDate = data['dateAssigned']?.toDate();
                    final formattedAssignedDate = assignedDate != null
                        ? DateFormat('dd/MM/yyyy HH:mm').format(assignedDate)
                        : 'Non assigné';
                    final assignedBy = data['assignedByName'] ?? 'Inconnu';

                    return ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _updateTicket(ticket.id),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        data['subject'] ?? 'Sans titre',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: _statusColor(data['status'])
                                            .withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _statusIcon(data['status']),
                                            size: 16,
                                            color: _statusColor(data['status']),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            data['status'] ?? 'Inconnu',
                                            style: TextStyle(
                                              color:
                                              _statusColor(data['status']),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  data['description'] ?? 'Aucune description',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(Icons.priority_high,
                                        size: 16,
                                        color:
                                        _getPriorityColor(data['priority'])),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Priorité: ${data['priority'] ?? 'Non spécifiée'}",
                                      style: TextStyle(
                                        color:
                                        _getPriorityColor(data['priority']),
                                      ),
                                    ),
                                    const Spacer(),
                                    Icon(Icons.calendar_today,
                                        size: 16, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(
                                      formattedDate,
                                      style: TextStyle(color: Colors.grey[600]),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.person,
                                        size: 16, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Assigné par: $assignedBy",
                                      style: TextStyle(color: Colors.grey[600]),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.calendar_today,
                                        size: 16, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Assigné le: $formattedAssignedDate",
                                      style: TextStyle(color: Colors.grey[600]),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(String? priority) {
    switch (priority) {
      case "Haute":
        return Colors.red;
      case "Moyenne":
        return Colors.orange;
      case "Basse":
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Widget _buildStatistiques() {
    if (currentUser == null) {
      return const Center(child: Text("Utilisateur non connecté"));
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildHeader("Mes statistiques"),
          const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('tickets')
                  .where('assignedTo', isEqualTo: currentUser?.uid)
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
                  return Center(
                    child: Text(
                      "Aucune donnée statistique disponible",
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  );
                }

                final tickets = snapshot.data!.docs;
                final resolvedCount = tickets
                    .where((ticket) =>
                (ticket.data() as Map<String, dynamic>)['status'] ==
                    'resolved')
                    .length;
                final inProgressCount = tickets
                    .where((ticket) =>
                (ticket.data() as Map<String, dynamic>)['status'] ==
                    'in_progress')
                    .length;
                final totalCount = tickets.length;

                return Column(
                  children: [
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      alignment: WrapAlignment.center,
                      children: [
                        _buildStatCard(
                          "Total",
                          totalCount,
                          Icons.assignment,
                          Colors.blue,
                        ),
                        _buildStatCard(
                          "En cours",
                          inProgressCount,
                          Icons.hourglass_top,
                          const Color(0xFFFBBC05),
                        ),
                        _buildStatCard(
                          "Résolus",
                          resolvedCount,
                          Icons.check_circle,
                          const Color(0xFF34A853),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Card(
                        elevation: 6,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Répartition des tickets",
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF4285F4),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Container(
                                height: 200,
                                child: Row(
                                  children: _buildBarSegments(
                                    0,
                                    inProgressCount,
                                    resolvedCount,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Wrap(
                                spacing: 20,
                                runSpacing: 10,
                                alignment: WrapAlignment.center,
                                children: [
                                  if (inProgressCount > 0)
                                    _buildLegendItem(
                                      const Color(0xFFFBBC05),
                                      "En cours",
                                      inProgressCount,
                                      totalCount,
                                    ),
                                  if (resolvedCount > 0)
                                    _buildLegendItem(
                                      const Color(0xFF34A853),
                                      "Résolus",
                                      resolvedCount,
                                      totalCount,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  List<Widget> _buildBarSegments(
      int openCount,
      int inProgressCount,
      int resolvedCount,
      ) {
    List<Widget> segments = [];
    bool isFirst = true;

    if (inProgressCount > 0) {
      segments.add(_buildBarSegment(
        inProgressCount,
        const Color(0xFFFBBC05),
        isFirst: isFirst,
        isLast: resolvedCount == 0,
      ));
      isFirst = false;
    }
    if (resolvedCount > 0) {
      segments.add(_buildBarSegment(
        resolvedCount,
        const Color(0xFF34A853),
        isFirst: isFirst,
        isLast: true,
      ));
    }

    if (segments.isEmpty) {
      segments.add(
        const Expanded(
          child: Center(
            child: Text(
              "Aucun ticket",
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ),
      );
    }

    return segments;
  }

  Widget _buildBarSegment(
      int count,
      Color color, {
        required bool isFirst,
        required bool isLast,
      }) {
    return Expanded(
      flex: count,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.horizontal(
            left: isFirst ? const Radius.circular(10) : Radius.zero,
            right: isLast ? const Radius.circular(10) : Radius.zero,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Center(
          child: Text(
            "$count",
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, int count, IconData icon, Color color) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 150),
      child: Card(
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        color: Colors.white,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.1), Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 40, color: color),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  count.toString(),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text, int count, int total) {
    final percent = total > 0 ? (count / total * 100).toStringAsFixed(0) : '0';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text('$text ($count - $percent%)',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildHistorique() {
    if (currentUser == null) {
      return const Center(child: Text("Utilisateur non connecté"));
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildHeader("Historique des tickets résolus"),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('tickets')
                  .where('assignedTo', isEqualTo: currentUser?.uid)
                  .where('status', isEqualTo: 'resolved')
                  .limit(100)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF4285F4),
                    ),
                  );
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
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history,
                            size: 60, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          "Aucun ticket résolu",
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final tickets = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: tickets.length,
                  itemBuilder: (context, index) {
                    final ticket = tickets[index];
                    final data = ticket.data() as Map<String, dynamic>;
                    final dateResolution = data['dateResolution']?.toDate();
                    final formattedDate = dateResolution != null
                        ? DateFormat('dd/MM/yyyy HH:mm').format(dateResolution)
                        : 'Date inconnue';

                    return ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        margin: const EdgeInsets.only(bottom: 16),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['subject'] ?? 'Sans titre',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF4285F4),
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (data['resultat'] != null)
                                Text(
                                  "Solution: ${data['resultat']}",
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.grey[700]),
                                ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.timer,
                                          size: 18, color: Colors.grey[700]),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Durée: ${data['duree'] ?? 'Non spécifiée'}",
                                        style: TextStyle(color: Colors.grey[700]),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.calendar_today,
                                          size: 18, color: Colors.grey[700]),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Résolu le: $formattedDate",
                                        style: TextStyle(color: Colors.grey[700]),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String title) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF4285F4),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Tableau de Bord Technicien',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFF4285F4),
        actions: [
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('notifications')
                .where('userId', isEqualTo: currentUser?.uid)
                .where('read', isEqualTo: false)
                .limit(100)
                .snapshots(),
            builder: (context, snapshot) {
              final notificationCount = snapshot.hasData
                  ? snapshot.data!.docs.length
                  : 0;
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications, size: 28),
                    tooltip: 'Notifications',
                    onPressed: () => _showNotifications(context),
                  ),
                  if (notificationCount > 0)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        child: Text(
                          '$notificationCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          PopupMenuButton<String>(
            icon: CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white,
              child: Text(
                currentUser?.email?.substring(0, 1).toUpperCase() ?? "T",
                style: const TextStyle(
                  color: Color(0xFF4285F4),
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            onSelected: (String value) {
              if (value == 'profil') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ProfilePage()),
                );
              } else if (value == 'logout') {
                FirebaseAuth.instance.signOut();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              }
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem<String>(
                value: 'profil',
                child: ListTile(
                  leading: Icon(Icons.person, color: Color(0xFF4285F4)),
                  title: Text('Mon profil', style: TextStyle(fontSize: 16)),
                ),
              ),
              const PopupMenuItem<String>(
                value: 'logout',
                child: ListTile(
                  leading: Icon(Icons.logout, color: Color(0xFF4285F4)),
                  title: Text('Se déconnecter', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withOpacity(0.7),
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorWeight: 4,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTicketOverview(),
          _buildStatistiques(),
          _buildHistorique(),
        ],
      ),
    );
  }
}