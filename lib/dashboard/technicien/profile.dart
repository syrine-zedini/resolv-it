import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();// Initialise Firebase
  runApp(const MaterialApp(
    home: ProfilePage(),
    debugShowCheckedModeBanner: false,
  ));
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _oldPassController = TextEditingController();
  final TextEditingController _newPassController = TextEditingController();

  User? user;
  bool loading = false;
  bool _obscureOldPass = true;
  bool _obscureNewPass = true;

  @override
  void initState() {
    super.initState();
    user = FirebaseAuth.instance.currentUser;// récupére le user connecté
    if (user != null) {
      _nameController.text = user!.displayName ?? '';
      _emailController.text = user!.email ?? '';
    }
  }

  Future<void> updateProfile() async {// fonction de mise à jour ............................
    if (!_formKey.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      await user!.updateDisplayName(_nameController.text);// update nom
      if (_emailController.text != user!.email && _emailController.text.isNotEmpty) {
        await user!.updateEmail(_emailController.text);// update l' email si diff
      }
      await user!.reload();// Recharge l'utilisateur
      user = FirebaseAuth.instance.currentUser;// Met à jour l'objet user dans firebase
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Profil mis à jour")),
      );
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Erreur : ${e.message}")),
      );
    }
    setState(() => loading = false);
  }

  Future<void> changePassword() async {
    if (_oldPassController.text.isEmpty || _newPassController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⚠️ Remplis les deux champs de mot de passe")),
      );
      return;
    }
    setState(() => loading = true);
    try {
      final credential = EmailAuthProvider.credential(
          email: user!.email ?? '', password: _oldPassController.text);
      await user!.reauthenticateWithCredential(credential);
      await user!.updatePassword(_newPassController.text);// update mot de pase dans firebase 
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Mot de passe changé")),
      );
      _oldPassController.clear();
      _newPassController.clear();
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Erreur : ${e.message}")),
      );
    }
    setState(() => loading = false);
  }

  InputDecoration _inputDecoration(String label, {Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.blue),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.blue),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.blue, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Mon Profil", style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.blue,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.blue))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("⚙️ Gestion du profil",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue)),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameController,
                decoration: _inputDecoration("Nom d'utilisateur"),
                validator: (v) => (v == null || v.isEmpty) ? "Nom requis" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: _inputDecoration("Email"),
                validator: (v) => (v == null || !v.contains('@'))
                    ? "Email invalide"
                    : null,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.save, color: Colors.white),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: updateProfile,
                label: const Text("Enregistrer", style: TextStyle(fontSize: 16, color: Colors.white)),
              ),
              const SizedBox(height: 32),
              const Text("🔒 Changer de mot de passe",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.blue)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _oldPassController,
                obscureText: _obscureOldPass,
                decoration: _inputDecoration(
                  "Ancien mot de passe",
                  suffixIcon: IconButton(
                    icon: Icon(_obscureOldPass ? Icons.visibility_off : Icons.visibility, color: Colors.blue),
                    onPressed: () => setState(() => _obscureOldPass = !_obscureOldPass),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newPassController,
                obscureText: _obscureNewPass,
                decoration: _inputDecoration(
                  "Nouveau mot de passe",
                  suffixIcon: IconButton(
                    icon: Icon(_obscureNewPass ? Icons.visibility_off : Icons.visibility, color: Colors.blue),
                    onPressed: () => setState(() => _obscureNewPass = !_obscureNewPass),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.lock_reset, color: Colors.white),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: changePassword,
                label: const Text("Changer le mot de passe", style: TextStyle(fontSize: 16, color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
