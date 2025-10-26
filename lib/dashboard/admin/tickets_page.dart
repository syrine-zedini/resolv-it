import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TicketsPage extends StatefulWidget {
  const TicketsPage({super.key});

  @override
  State<TicketsPage> createState() => _TicketsPageState();
}

class _TicketsPageState extends State<TicketsPage> {
  final currentUser = FirebaseAuth.instance.currentUser;
  final _firestore = FirebaseFirestore.instance;

  String formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final date = timestamp.toDate();
    return DateFormat('dd MMMM yyyy à HH:mm:ss').format(date);
  }

  String getStatusLabel(String code) {
    final Map<String, String> statusMap = {
      'open': 'Ouvert',
      'in_progress': 'En cours',
      'resolved': 'Résolu',
      'closed': 'Fermé',
    };
    return statusMap[code] ?? code;
  }

  String getStatusCode(String label) {
    final Map<String, String> reverseMap = {
      'Ouvert': 'open',
      'En cours': 'in_progress',
      'Résolu': 'resolved',
      'Fermé': 'closed',
    };
    return reverseMap[label] ?? label;
  }

  String getStatusFromTicket(DocumentSnapshot ticket) {
    final data = ticket.data() as Map<String, dynamic>? ?? {};
    if (data.containsKey('status')) {
      return getStatusLabel(data['status']);
    }
    return 'Inconnu';
  }

  dynamic getField(DocumentSnapshot ticket, String field, {dynamic defaultValue = ''}) {
    final data = ticket.data() as Map<String, dynamic>? ?? {};
    return data.containsKey(field) ? data[field] : defaultValue;
  }

  void _showTicketDetails(BuildContext context, DocumentSnapshot ticket) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Détails du ticket', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sujet : ${getField(ticket, 'subject', defaultValue: 'Sujet inconnu')}', style: GoogleFonts.poppins(fontSize: 16)),
              const SizedBox(height: 8),
              Text('Description : ${getField(ticket, 'description')}', style: GoogleFonts.poppins()),
              const SizedBox(height: 8),
              Text('Statut : ${getStatusFromTicket(ticket)}', style: GoogleFonts.poppins()),
              const SizedBox(height: 8),
              Text('Priorité : ${getField(ticket, 'priority')}', style: GoogleFonts.poppins()),
              const SizedBox(height: 8),
              Text('Créé le : ${formatTimestamp(getField(ticket, 'createdAt') as Timestamp?)}', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Text('ID Utilisateur : ${getField(ticket, 'userId')}', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Text('Assigné à : ${getField(ticket, 'assignedToName', defaultValue: 'Non assigné')}', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              if (getField(ticket, 'assignedBy') != '')
                Text('Assigné par : ${getField(ticket, 'assignedByName', defaultValue: 'Admin')}', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Fermer')),
        ],
      ),
    );
  }

  Future<void> _showAssignTechnicianDialog(BuildContext context, DocumentSnapshot ticket) async {
    final technicians = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'technician')
        .get();

    if (technicians.docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun technicien disponible')),
      );
      return;
    }

    final currentAssignedTo = getField(ticket, 'assignedTo') as String? ?? '';
    String? selectedTechnicianId = currentAssignedTo.isNotEmpty ? currentAssignedTo : null;
    String? selectedTechnicianName = getField(ticket, 'assignedToName', defaultValue: 'Non assigné');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Assigner à un technicien', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedTechnicianId,
                  decoration: const InputDecoration(labelText: 'Technicien'),
                  items: technicians.docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return DropdownMenuItem(
                      value: doc.id,
                      child: Text('${data['name']} '),
                    );
                  }).toList(),
                  onChanged: (String? value) {
                    if (value != null) {
                      setState(() {
                        selectedTechnicianId = value;
                        final doc = technicians.docs.firstWhere((doc) => doc.id == value);
                        selectedTechnicianName = doc['name'];
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: () async {
                if (selectedTechnicianId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Veuillez sélectionner un technicien')),
                  );
                  return;
                }

                try {
                  // Mettre à jour le ticket
                  await FirebaseFirestore.instance.collection('tickets').doc(ticket.id).update({
                    'assignedTo': selectedTechnicianId,
                    'assignedToName': selectedTechnicianName,
                    'assignedBy': currentUser?.uid,
                    'assignedByName': currentUser?.displayName ?? 'Admin',
                    'status': 'in_progress',
                    'dateAssigned': FieldValue.serverTimestamp(),
                  });

                  // Créer une notification pour le technicien
                  await _firestore.collection('notifications').add({
                    'userId': selectedTechnicianId,
                    'title': 'Nouveau ticket assigné',
                    'message': 'Le ticket "${getField(ticket, 'subject', defaultValue: '')}" vous a été assigné',
                    'ticketId': ticket.id,
                    'read': false,
                    'createdAt': FieldValue.serverTimestamp(),
                    'type': 'ticket_assigned',
                  });

                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ticket assigné avec succès')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erreur : $e')),
                  );
                }
              },
              child: const Text('Assigner'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditTicketForm(BuildContext context, DocumentSnapshot ticket) async {
    final List<String> statusLabels = ['Ouvert', 'En cours', 'Résolu', 'Fermé'];
    String selectedStatus = getStatusFromTicket(ticket);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Modifier le ticket', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedStatus,
                decoration: const InputDecoration(labelText: 'Statut'),
                items: statusLabels.map((label) {
                  return DropdownMenuItem(
                    value: label,
                    child: Text(label),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) selectedStatus = val;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              try {
                final newStatusCode = getStatusCode(selectedStatus);
                await FirebaseFirestore.instance.collection('tickets').doc(ticket.id).update({
                  'status': newStatusCode,
                });

                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ticket mis à jour')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Erreur : $e')),
                );
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  Future<void> _resolveTicket(BuildContext context, DocumentSnapshot ticket) async {
    try {
      await FirebaseFirestore.instance.collection('tickets').doc(ticket.id).update({
        'status': 'resolved',
        'dateResolution': FieldValue.serverTimestamp(),
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ticket marqué comme résolu')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, DocumentSnapshot ticket) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Supprimer le ticket', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Text('Voulez-vous vraiment supprimer ce ticket ?\nSujet: ${getField(ticket, 'subject', defaultValue: 'Sujet inconnu')}'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Supprimer')),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance.collection('tickets').doc(ticket.id).delete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ticket supprimé')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Tickets', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('tickets')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs;
          if (snapshot.hasError || docs == null || docs.isEmpty) {
            return Center(
              child: Text('Aucun ticket trouvé', style: GoogleFonts.poppins(fontSize: 18)),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final ticket = docs[index];
              final subject = getField(ticket, 'subject', defaultValue: 'Sujet inconnu');
              final description = getField(ticket, 'description');
              final status = getStatusFromTicket(ticket);
              final priority = getField(ticket, 'priority');
              final createdAt = formatTimestamp(getField(ticket, 'createdAt') as Timestamp?);
              final userId = getField(ticket, 'userId');
              final assignedTo = getField(ticket, 'assignedToName', defaultValue: 'Non assigné');
              final assignedBy = getField(ticket, 'assignedByName', defaultValue: '');

              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  leading: Icon(Icons.confirmation_num, color: Colors.blue.shade700),
                  title: Text(subject, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Description : $description', maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text('Statut : $status'),
                      Text('Priorité : $priority'),
                      Text('Assigné à : $assignedTo', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      if (assignedBy.isNotEmpty)
                        Text('Assigné par : $assignedBy', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      Text('Créé le : $createdAt', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      Text('Utilisateur : $userId', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'details') {
                        _showTicketDetails(context, ticket);
                      } else if (value == 'edit') {
                        _showEditTicketForm(context, ticket);
                      } else if (value == 'assign') {
                        _showAssignTechnicianDialog(context, ticket);
                      } else if (value == 'resolve') {
                        _resolveTicket(context, ticket);
                      } else if (value == 'delete') {
                        _confirmDelete(context, ticket);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'details', child: Text('Consulter')),
                      const PopupMenuItem(value: 'assign', child: Text('Assigner à')),
                      const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}