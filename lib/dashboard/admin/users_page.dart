import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gestion Utilisateurs',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const UsersPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class UsersPage extends StatelessWidget {
  const UsersPage({super.key});

  // Méthode sécurisée pour récupérer l'email
  String _getUserEmail(DocumentSnapshot user) {
    try {
      return user['email'] ?? user['mail'] ?? 'Aucun email';
    } catch (e) {
      return 'Email non disponible';
    }
  }

  // Méthode sécurisée pour récupérer le nom
  String _getUserName(DocumentSnapshot user) {
    try {
      return user['name'] ?? 'Sans nom';
    } catch (e) {
      return 'Nom non disponible';
    }
  }

  // Méthode sécurisée pour récupérer la date de création
  String _getCreatedAt(DocumentSnapshot user) {
    try {
      if (user['createdAt'] != null) {
        return (user['createdAt'] as Timestamp).toDate().toString();
      }
      return 'Date non disponible';
    } catch (e) {
      return 'Date non disponible';
    }
  }

  Future<void> _showUserForm(BuildContext context, {DocumentSnapshot? user}) async {
    final emailController = TextEditingController(
      text: user != null ? _getUserEmail(user) : '',
    );
    final nameController = TextEditingController(
      text: user != null ? _getUserName(user) : '',
    );
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          user == null ? 'Créer utilisateur' : 'Modifier utilisateur',
          style: GoogleFonts.lato(),
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nom'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez entrer un nom';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez entrer un email';
                    }
                    if (!value.contains('@')) {
                      return 'Email invalide';
                    }
                    return null;
                  },
                  keyboardType: TextInputType.emailAddress,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final name = nameController.text.trim();
                final email = emailController.text.trim();

                try {
                  if (user == null) {
                    // Création
                    await FirebaseFirestore.instance.collection('users').add({
                      'name': name,
                      'email': email,
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                    await FirebaseFirestore.instance.collection('notifications').add({
                      'title': 'Nouvel utilisateur',
                      'message': 'L\'utilisateur $name a été ajouté.',
                      'timestamp': FieldValue.serverTimestamp(),
                    });

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Utilisateur créé avec succès')),
                    );
                  } else {
                    // Modification
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.id)
                        .update({
                      'name': name,
                      'email': email,
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Utilisateur modifié avec succès')),
                    );
                  }
                  Navigator.of(ctx).pop();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erreur: ${e.toString()}')),
                  );
                }
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, DocumentSnapshot user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Supprimer utilisateur', style: GoogleFonts.lato()),
        content: Text('Voulez-vous vraiment supprimer ${_getUserName(user)} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(user.id).delete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Utilisateur supprimé')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: ${e.toString()}')),
        );
      }
    }
  }

  void _showUserDetails(BuildContext context, DocumentSnapshot user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Détails utilisateur', style: GoogleFonts.lato()),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nom : ${_getUserName(user)}', style: GoogleFonts.lato(fontSize: 16)),
              const SizedBox(height: 8),
              Text('Email : ${_getUserEmail(user)}', style: GoogleFonts.lato(fontSize: 16)),
              const SizedBox(height: 8),
              Text(
                'Créé le : ${_getCreatedAt(user)}',
                style: GoogleFonts.lato(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text('ID : ${user.id}', style: GoogleFonts.lato(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<List<DocumentSnapshot>> _getAllUsers() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance.collection('users').get();
      return querySnapshot.docs;
    } catch (e) {
      print('Erreur lors de la récupération des utilisateurs: ${e.toString()}');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('Gestion Utilisateurs', style: GoogleFonts.lato(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showUserForm(context),
        child: const Icon(Icons.add),
        tooltip: 'Ajouter un utilisateur',
      ),
      body: FutureBuilder<List<DocumentSnapshot>>(
        future: _getAllUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Erreur de chargement',
                style: GoogleFonts.lato(fontSize: 18, color: Colors.red),
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Text(
                'Aucun utilisateur trouvé',
                style: GoogleFonts.lato(fontSize: 18),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final user = snapshot.data![index];
              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.shade300,
                    child: Text(
                      _getUserName(user)[0].toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(
                    _getUserName(user),
                    style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _getUserEmail(user),
                    style: GoogleFonts.lato(color: Colors.grey[700]),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.visibility, color: Colors.blue),
                        onPressed: () => _showUserDetails(context, user),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.orange),
                        onPressed: () => _showUserForm(context, user: user),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmDelete(context, user),
                      ),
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