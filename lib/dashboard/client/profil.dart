import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'client_dashboard.dart';
import 'mestickets.dart';
import 'chatbot.dart';
import 'resultat.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({Key? key}) : super(key: key);

  @override
  _ProfilPageState createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> with SingleTickerProviderStateMixin {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _currentPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  int _selectedIndex = 0;
  int _currentNavIndex = 3;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  bool _isLoading = true;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        DocumentSnapshot userDoc = await _firestore.collection('users').doc(user.uid).get();

        if (userDoc.exists) {
          setState(() {
            _usernameController.text = userDoc['username'] ?? '';
            _emailController.text = user.email ?? '';
            _firstNameController.text = userDoc['fullName'] ?? '';
            _phoneController.text = userDoc['phone'] ?? '';
            _isLoading = false;
          });
        } else {
          setState(() {
            _emailController.text = user.email ?? '';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackbar('Erreur lors du chargement des données');
    }
  }

  Future<void> _updateUserInfo() async {
    if (_isUpdating) return;

    setState(() => _isUpdating = true);

    try {
      User? user = _auth.currentUser;
      if (user != null) {
        if (_emailController.text.trim() != user.email) {
          await user.updateEmail(_emailController.text.trim());
        }

        await _firestore.collection('users').doc(user.uid).set({
          'username': _usernameController.text.trim(),
          'email': _emailController.text.trim(),
          'fullName': _firstNameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        _showSuccessSnackbar('Informations mises à jour avec succès !');
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Une erreur est survenue';
      if (e.code == 'requires-recent-login') {
        errorMessage = 'Cette action nécessite une reconnexion récente';
      } else if (e.code == 'email-already-in-use') {
        errorMessage = 'Cet email est déjà utilisé par un autre compte';
      }
      _showErrorSnackbar(errorMessage);
    } catch (e) {
      _showErrorSnackbar('Erreur lors de la mise à jour');
    } finally {
      setState(() => _isUpdating = false);
    }
  }

  Future<void> _updatePassword() async {
    if (_isUpdating) return;

    if (_newPasswordController.text.trim() != _confirmPasswordController.text.trim()) {
      _showErrorSnackbar('Les mots de passe ne correspondent pas');
      return;
    }

    if (_newPasswordController.text.trim().length < 6) {
      _showErrorSnackbar('Le mot de passe doit contenir au moins 6 caractères');
      return;
    }

    setState(() => _isUpdating = true);

    try {
      User? user = _auth.currentUser;
      if (user != null) {
        AuthCredential credential = EmailAuthProvider.credential(
          email: user.email!,
          password: _currentPasswordController.text.trim(),
        );

        await user.reauthenticateWithCredential(credential);
        await user.updatePassword(_newPasswordController.text.trim());

        _showSuccessSnackbar('Mot de passe changé avec succès !');

        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Erreur lors du changement de mot de passe';
      if (e.code == 'wrong-password') {
        errorMessage = 'Mot de passe actuel incorrect';
      } else if (e.code == 'weak-password') {
        errorMessage = 'Le mot de passe est trop faible';
      }
      _showErrorSnackbar(errorMessage);
    } catch (e) {
      _showErrorSnackbar('Erreur lors du changement de mot de passe');
    } finally {
      setState(() => _isUpdating = false);
    }
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _firstNameController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // =================== DRAWER ===================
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

  void _navigateToDashboard(BuildContext context) {
    Navigator.pop(context);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const DashboardScreen()),
    );
  }

  void _navigateToMesTickets(BuildContext context) {
    Navigator.pop(context);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MesTicketsPage()),
    );
  }

  void _navigateToResolvedTickets(BuildContext context) {
    Navigator.pop(context);
    Navigator.pushReplacement(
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

  // ================== UI PRINCIPALE ==================
  @override
  Widget build(BuildContext context) {
    final bool isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      key: _scaffoldKey,
      drawer: isSmallScreen ? _buildDrawer(context) : null,
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text('Mon profil'),
        leading: isSmallScreen
            ? IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        )
            : null,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Row(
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
            child: Column(
              children: [
                _buildTabSelector(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SizeTransition(
                        sizeFactor: animation,
                        child: child,
                      ),
                    ),
                    child: _selectedIndex == 0
                        ? _buildMesInformationsTab()
                        : _buildMotDePasseTab(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =================== TABS ===================
  Widget _buildTabSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      decoration: const BoxDecoration(
        color: Color(0xFF3366CC),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(15)),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 5))
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildTabButton(0, 'Mes informations'),
          const SizedBox(width: 30),
          _buildTabButton(1, 'Mot de passe'),
        ],
      ),
    );
  }

  Widget _buildTabButton(int index, String title) {
    return InkWell(
      onTap: () => setState(() => _selectedIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 20.0),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: _selectedIndex == index ? Colors.white : Colors.transparent,
              width: 2.0,
            ),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: _selectedIndex == index ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  // ================== FORMULAIRES ==================
  Widget _buildMesInformationsTab() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Informations utilisateur'),
              const SizedBox(height: 15),
              _buildDoubleTextField(
                firstController: _usernameController,
                firstLabel: 'Nom d\'utilisateur*',
                secondController: _emailController,
                secondLabel: 'Adresse Email*',
              ),
              const SizedBox(height: 20),
              _buildTextField(_firstNameController, 'Prénom*'),
              const SizedBox(height: 30),
              _buildSectionTitle('Contact'),
              const SizedBox(height: 15),
              _buildTextField(_phoneController, 'Numéro de téléphone*',
                  keyboardType: TextInputType.phone),
              const SizedBox(height: 40),
              _buildSaveButton(
                'Modifier information',
                onPressed: _updateUserInfo,
                isLoading: _isUpdating,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMotDePasseTab() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Changer votre mot de passe'),
              const SizedBox(height: 20),
              _buildPasswordField('Ancien mot de passe*', _currentPasswordController),
              const SizedBox(height: 20),
              _buildPasswordField('Nouveau mot de passe*', _newPasswordController),
              const SizedBox(height: 20),
              _buildPasswordField('Confirmer le mot de passe*', _confirmPasswordController),
              const SizedBox(height: 40),
              _buildSaveButton(
                'Changer mot de passe',
                onPressed: _updatePassword,
                isLoading: _isUpdating,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.blueGrey,
      ),
    );
  }

  Widget _buildDoubleTextField({
    required TextEditingController firstController,
    required String firstLabel,
    required TextEditingController secondController,
    required String secondLabel,
  }) {
    return Row(
      children: [
        Expanded(child: _buildTextField(firstController, firstLabel)),
        const SizedBox(width: 20),
        Expanded(child: _buildTextField(secondController, secondLabel)),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String label,
      {TextInputType keyboardType = TextInputType.text}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: Colors.grey[50],
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 18),
      ),
    );
  }

  Widget _buildPasswordField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: Colors.grey[50],
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 18),
      ),
    );
  }

  Widget _buildSaveButton(String text,
      {required VoidCallback onPressed, bool isLoading = false}) {
    return Align(
      alignment: Alignment.bottomRight,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF3366CC),
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: isLoading
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : Text(text, style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}