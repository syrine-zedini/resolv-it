import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pfaproject/auth/login_page.dart';
import 'ajoutticket.dart';
import 'client_dashboard.dart';
import 'profil.dart';
import 'chatbot.dart';
import 'resultat.dart';

class MesTicketsPage extends StatefulWidget {
  const MesTicketsPage({super.key});

  @override
  State<MesTicketsPage> createState() => _MesTicketsPageState();
}

class _MesTicketsPageState extends State<MesTicketsPage> {
  bool _isTicketSelected = false;
  String? _selectedTicketId;
  String? _selectedTicketStatus;
  int _currentNavIndex = 1;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearchBarVisible = false;
  final ScrollController _scrollController = ScrollController();
  bool _scrollToTop = false;
  bool _showPrintReturnButton = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _navigateToAddTicket(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AjouterTicketPage()),
    );
  }

  void _navigateToMesTickets(BuildContext context) {
    Navigator.pop(context);
  }

  void _navigateToDashboard(BuildContext context) {
    Navigator.pop(context);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const DashboardScreen()),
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
          _buildDrawerItem(Icons.dashboard, 'Dashboard', 0, () => _navigateToDashboard(context)),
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

  Widget _buildBreadcrumbs() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          GestureDetector(
            onTap: () => _navigateToDashboard(context),
            child: Text(
              'Dashboard',
              style: TextStyle(
                color: Colors.blue[700],
                fontSize: 16,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
          Icon(Icons.chevron_right, size: 20, color: Colors.grey[600]),
          Text(
            'Mes tickets',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      height: _isSearchBarVisible ? 60 : 0,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: _isSearchBarVisible
          ? TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Rechercher un ticket...',
          prefixIcon: Icon(Icons.search, color: Colors.blue[700]),
          suffixIcon: IconButton(
            icon: Icon(Icons.clear, color: Colors.grey[600]),
            onPressed: () {
              _searchController.clear();
              setState(() {
                _isSearchBarVisible = false;
              });
            },
          ),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.blue[100]!, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.blue[700]!, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        ),
        style: const TextStyle(fontSize: 16),
        autofocus: true,
      )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildActionButton(IconData icon, Color color,
      {VoidCallback? onTap, String? tooltip}) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
            border: Border.all(
              color: color.withOpacity(onTap != null ? 0.3 : 0.1),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Icon(
            icon,
            color: onTap != null ? color : color.withOpacity(0.5),
            size: 24,
          ),
        ),
      ),
    );
  }

  Future<void> _toggleTicketStatus() async {
    if (_selectedTicketId == null) return;

    setState(() {
      _selectedTicketStatus = _selectedTicketStatus == 'closed' ? 'open' : 'closed';
    });

    await FirebaseFirestore.instance
        .collection('tickets')
        .doc(_selectedTicketId)
        .update({'status': _selectedTicketStatus});
  }

  Future<void> _deleteTicket() async {
    if (_selectedTicketId == null) return;

    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: const Text('Voulez-vous vraiment supprimer ce ticket ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Annuler', style: TextStyle(color: Colors.grey[600])),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    if (confirm) {
      await FirebaseFirestore.instance
          .collection('tickets')
          .doc(_selectedTicketId)
          .delete();
      setState(() {
        _selectedTicketId = null;
        _isTicketSelected = false;
      });
    }
  }

  Future<void> _exportTicketAsPDF() async {
    if (_selectedTicketId == null) return;

    final docSnapshot = await FirebaseFirestore.instance
        .collection('tickets')
        .doc(_selectedTicketId)
        .get();
    if (!docSnapshot.exists) return;

    final data = docSnapshot.data()!;
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Détails du ticket',
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 20),
            pw.Text('Titre: ${data['subject'] ?? '—'}', style: const pw.TextStyle(fontSize: 16)),
            pw.Text('Statut: ${data['status'] ?? '—'}', style: const pw.TextStyle(fontSize: 16)),
            pw.Text('Date: ${(data['createdAt'] as Timestamp?)?.toDate() ?? '—'}',
                style: const pw.TextStyle(fontSize: 16)),
            pw.Text('Priorité: ${data['priority'] ?? '—'}', style: const pw.TextStyle(fontSize: 16)),
            pw.SizedBox(height: 20),
            pw.Text('Détails:', style: const pw.TextStyle(fontSize: 16)),
            pw.Text(data['description'] ?? 'Aucune description', style: const pw.TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
    );

    setState(() {
      _showPrintReturnButton = true;
    });
  }

  Future<void> _editTicket() async {
    if (_selectedTicketId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Veuillez sélectionner un ticket à modifier.'),
          backgroundColor: Colors.red[600],
        ),
      );
      return;
    }

    final docSnapshot = await FirebaseFirestore.instance
        .collection('tickets')
        .doc(_selectedTicketId)
        .get();
    if (!docSnapshot.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Le ticket sélectionné n\'existe pas.'),
          backgroundColor: Colors.red[600],
        ),
      );
      return;
    }

    final data = docSnapshot.data()!;
    final TextEditingController subjectController =
    TextEditingController(text: data['subject'] ?? '');
    final TextEditingController descriptionController =
    TextEditingController(text: data['description'] ?? '');
    String priority = data['priority'] ?? 'Low';

    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.edit, color: Colors.blue[700], size: 28),
              const SizedBox(width: 12),
              Text(
                'Modifier le ticket',
                style: TextStyle(
                  color: Colors.blue[900],
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: subjectController,
                  decoration: InputDecoration(
                    labelText: 'Titre',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.blue[700]!, width: 2),
                    ),
                    errorText:
                    subjectController.text.trim().isEmpty ? 'Le titre est requis' : null,
                  ),
                  onChanged: (value) => setState(() {}),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: ['Faible', 'Moyenne', 'Haute', 'Critique'].contains(priority) ? priority : null,
                  decoration: InputDecoration(
                    labelText: 'Priorité',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.blue[700]!, width: 2),
                    ),
                  ),
                  items: ['Faible', 'Moyenne', 'Haute', 'Critique'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (newValue) {
                    if (newValue != null) {
                      setState(() {
                        priority = newValue;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.blue[700]!, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Annuler',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            TextButton(
              onPressed: subjectController.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(context, true),
              child: Text(
                'Enregistrer',
                style: TextStyle(
                  color: subjectController.text.trim().isEmpty
                      ? Colors.grey[400]
                      : Colors.blue[700],
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirm == true) {
      try {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blue[700]!),
                ),
                const SizedBox(width: 16),
                Text('Enregistrement en cours...'),
              ],
            ),
            duration: const Duration(seconds: 2),
          ),
        );

        await FirebaseFirestore.instance
            .collection('tickets')
            .doc(_selectedTicketId)
            .update({
          'subject': subjectController.text.trim(),
          'priority': priority,
          'description': descriptionController.text.trim(),
          'updatedAt': Timestamp.now(),
        });

        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ticket mis à jour avec succès.'),
            backgroundColor: Colors.green[600],
            duration: const Duration(seconds: 2),
          ),
        );

        setState(() {});
      } catch (e) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la mise à jour: ${e.toString()}'),
            backgroundColor: Colors.red[600],
            duration: const Duration(seconds: 3),
          ),
        );
      } finally {
        subjectController.dispose();
        descriptionController.dispose();
      }
    }
  }

  Widget _buildActionButtons(bool isLargeScreen) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildActionButton(Icons.add, Colors.green[600]!,
                tooltip: 'Ajouter un ticket',
                onTap: () => _navigateToAddTicket(context)),
            const SizedBox(width: 12),
            _buildActionButton(Icons.remove_red_eye_outlined, Colors.blue[600]!,
                tooltip: 'Voir détails',
                onTap: _isTicketSelected ? () => _showTicketDetailsDialog(context) : null),
            const SizedBox(width: 12),
            _buildActionButton(Icons.edit, Colors.amber[600]!,
                tooltip: 'Modifier le ticket',
                onTap: _isTicketSelected ? _editTicket : null),
            const SizedBox(width: 12),
            _buildActionButton(
              _selectedTicketStatus == 'closed' ? Icons.lock_open : Icons.lock_outline,
              _selectedTicketStatus == 'closed' ? Colors.blue[600]! : Colors.green[600]!,
              tooltip: _selectedTicketStatus == 'closed' ? 'Ouvrir le ticket' : 'Fermer le ticket',
              onTap: _isTicketSelected ? _toggleTicketStatus : null,
            ),
            const SizedBox(width: 12),
            _buildActionButton(Icons.delete, Colors.red[600]!,
                tooltip: 'Supprimer',
                onTap: _isTicketSelected ? _deleteTicket : null),
            const SizedBox(width: 12),
            _buildActionButton(Icons.picture_as_pdf, Colors.purple[600]!,
                tooltip: 'Exporter en PDF',
                onTap: _isTicketSelected ? _exportTicketAsPDF : null),
          ],
        ),
      ),
    );
  }

  Widget _buildReturnButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      child: AnimatedOpacity(
        opacity: _showPrintReturnButton ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 300),
        child: _showPrintReturnButton
            ? ElevatedButton.icon(
          onPressed: () {
            setState(() {
              _showPrintReturnButton = false;
            });
          },
          icon: const Icon(Icons.arrow_back),
          label: const Text('Retour'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green[600],
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            elevation: 4,
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        )
            : const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildScrollButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      child: OutlinedButton.icon(
        onPressed: () {
          setState(() {
            _scrollToTop = !_scrollToTop;
          });
          if (_scrollToTop) {
            _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
            );
          } else {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
            );
          }
        },
        icon: Icon(
          _scrollToTop ? Icons.arrow_downward : Icons.arrow_upward,
          color: Colors.blue[700],
          size: 20,
        ),
        label: Text(
          _scrollToTop ? 'Défiler vers le bas' : 'Défiler vers le haut',
          style: TextStyle(
            color: Colors.blue[700],
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.blue[700]!, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          backgroundColor: Colors.white,
          elevation: 2,
        ),
      ),
    );
  }

  Future<void> _showTicketDetailsDialog(BuildContext context) async {
    if (_selectedTicketId == null) return;

    final docSnapshot = await FirebaseFirestore.instance
        .collection('tickets')
        .doc(_selectedTicketId)
        .get();
    if (!docSnapshot.exists) return;

    final data = docSnapshot.data()!;
    final status = data['status'] ?? 'open';

    Color statusColor = Colors.grey[600]!;
    if (status == 'open') statusColor = Colors.orange[600]!;
    if (status == 'closed') statusColor = Colors.green[600]!;
    if (status == 'pending') statusColor = Colors.blue[600]!;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.blue[700], size: 28),
            const SizedBox(width: 12),
            Text(
              'Détails du ticket',
              style: TextStyle(
                color: Colors.blue[900],
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Statut',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      status == 'open' ? 'OUVERT' : 'FERMÉ',
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Titre',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                data['subject'] ?? '—',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Date',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (data['createdAt'] as Timestamp?)?.toDate().toString() ?? '—',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Priorité',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.priority_high,
                              size: 18,
                              color: _getPriorityColor(data['priority'] ?? ''),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              data['priority'] ?? '—',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Description',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                data['description'] ?? 'Aucune description',
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Fermer',
              style: TextStyle(
                color: Colors.blue[700],
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red[600]!;
      case 'medium':
        return Colors.orange[600]!;
      case 'low':
        return Colors.green[600]!;
      case 'critical':
        return Colors.purple[600]!;
      default:
        return Colors.grey[600]!;
    }
  }

  Widget _buildTicketTable(bool isLargeScreen) {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tickets')
          .where('userId', isEqualTo: user?.uid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue[700]!),
            ),
          );
        }
        final tickets = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final subject = data['subject']?.toString().toLowerCase() ?? '';
          final description = data['description']?.toString().toLowerCase() ?? '';
          final query = _searchQuery.toLowerCase();
          return subject.contains(query) || description.contains(query);
        }).toList();

        if (tickets.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inbox, size: 48, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  'Aucun ticket trouvé',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }

        if (!isLargeScreen) {
          return ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            itemCount: tickets.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = tickets[index];
              final data = doc.data()! as Map<String, dynamic>;
              final id = doc.id;
              final title = data['subject'] ?? 'Sans titre';
              final status = data['status'] ?? 'open';
              final date = (data['createdAt'] as Timestamp?)?.toDate();
              final priority = data['priority'] ?? 'Low';
              final selected = _selectedTicketId == id;

              Color statusColor = Colors.grey[600]!;
              if (status == 'open') statusColor = Colors.orange[600]!;
              if (status == 'closed') statusColor = Colors.green[600]!;
              if (status == 'pending') statusColor = Colors.blue[600]!;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                  border: Border.all(
                    color: selected ? Colors.blue[700]! : Colors.grey[200]!,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    setState(() {
                      _selectedTicketId = id;
                      _selectedTicketStatus = status;
                      _isTicketSelected = true;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 18,
                                  color: Colors.black87,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: statusColor.withOpacity(0.3)),
                              ),
                              child: Text(
                                status == 'open' ? 'OUVERT' : 'FERMÉ',
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 18,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 8),
                            Text(
                              date != null
                                  ? '${date.day}/${date.month}/${date.year}'
                                  : '—',
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Icon(
                              Icons.priority_high,
                              size: 18,
                              color: _getPriorityColor(priority),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              priority,
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        if (data['description'] != null &&
                            data['description'].toString().isNotEmpty)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 12),
                              Text(
                                data['description'],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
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
        } else {
          return SingleChildScrollView(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            child: Container(
              constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 32),
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: DataTable(
                columnSpacing: 24,
                horizontalMargin: 16,
                dataRowHeight: 72,
                headingRowHeight: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                ),
                headingTextStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.blue[900],
                  fontSize: 14,
                  letterSpacing: 0.5,
                ),
                dataTextStyle: const TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                ),
                columns: const [
                  DataColumn(label: Text('ID')),
                  DataColumn(label: Text('TITRE')),
                  DataColumn(label: Text('STATUT')),
                  DataColumn(label: Text('DATE')),
                  DataColumn(label: Text('PRIORITÉ')),
                ],
                rows: tickets.map((doc) {
                  final data = doc.data()! as Map<String, dynamic>;
                  final id = doc.id;
                  final title = data['subject'] ?? 'Sans titre';
                  final status = data['status'] ?? 'open';
                  final date = (data['createdAt'] as Timestamp?)?.toDate();
                  final priority = data['priority'] ?? 'Low';
                  final selected = _selectedTicketId == id;

                  Color statusColor = Colors.grey[600]!;
                  if (status == 'open') statusColor = Colors.orange[600]!;
                  if (status == 'closed') statusColor = Colors.green[600]!;
                  if (status == 'pending') statusColor = Colors.blue[600]!;

                  return DataRow(
                    selected: selected,
                    onSelectChanged: (selected) {
                      setState(() {
                        _selectedTicketId = selected! ? id : null;
                        _selectedTicketStatus = status;
                        _isTicketSelected = selected;
                      });
                    },
                    cells: [
                      DataCell(
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            id.substring(0, 5),
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 200,
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: statusColor.withOpacity(0.3)),
                          ),
                          child: Text(
                            status == 'open' ? 'OUVERT' : 'FERMÉ',
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          date != null
                              ? '${date.day}/${date.month}/${date.year}'
                              : '—',
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      DataCell(
                        Row(
                          children: [
                            Icon(
                              Icons.priority_high,
                              size: 18,
                              color: _getPriorityColor(priority),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              priority,
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      key: _scaffoldKey,
      drawer: isSmallScreen ? _buildDrawer(context) : null,
      appBar: AppBar(
        title: Text(
          'Mes tickets',
          style: TextStyle(
            color: Colors.blue[900],
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        leading: isSmallScreen
            ? IconButton(
          icon: Icon(Icons.menu, color: Colors.blue[900], size: 28),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        )
            : null,
        actions: [
          IconButton(
            icon: Icon(
              _isSearchBarVisible ? Icons.close : Icons.search,
              color: Colors.blue[900],
              size: 28,
            ),
            onPressed: () {
              setState(() {
                _isSearchBarVisible = !_isSearchBarVisible;
                if (!_isSearchBarVisible) {
                  _searchController.clear();
                }
              });
            },
            tooltip: _isSearchBarVisible ? 'Fermer la recherche' : 'Rechercher',
          ),
        ],
      ),
      body: Row(
        children: [
          if (!isSmallScreen)
            Container(
              width: 250,
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(2, 0),
                  ),
                ],
              ),
              child: _buildDrawer(context),
            ),
          Expanded(
            child: Container(
              color: Colors.grey[50],
              child: Padding(
                padding: EdgeInsets.all(isSmallScreen ? 8 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBreadcrumbs(),
                    const SizedBox(height: 12),
                    _buildSearchBar(),
                    const SizedBox(height: 12),
                    _buildActionButtons(!isSmallScreen),
                    const SizedBox(height: 16),
                    Expanded(
                      child: _buildTicketTable(!isSmallScreen),
                    ),
                    _buildScrollButton(),
                    _buildReturnButton(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}