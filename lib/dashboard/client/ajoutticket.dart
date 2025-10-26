import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AjouterTicketPage extends StatefulWidget {
  const AjouterTicketPage({Key? key}) : super(key: key);

  @override
  State<AjouterTicketPage> createState() => _AjouterTicketPageState();
}

class _AjouterTicketPageState extends State<AjouterTicketPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  String? _priority;
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;

  // Updated color palette for a modern, vibrant, and accessible design
  final Color _primaryColor = const Color(0xFF0066FF); // Bright blue for primary actions
  final Color _secondaryColor = const Color(0xFF7C3AED); // Vibrant purple for accents
  final Color _accentColor = const Color(0xFF10B981); // Emerald green for success states
  final Color _backgroundColor = const Color(0xFFF5F7FA); // Light gray-blue for background
  final Color _textColor = const Color(0xFF1F2A44); // Dark slate for text
  final Color _hintColor = const Color(0xFF6B7280); // Neutral gray for hints
  final Color _surfaceColor = const Color(0xFFFFFFFF); // White for input fields
  final Color _errorColor = const Color(0xFFEF4444); // Red for errors

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600), // Slightly faster for snappier feel
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.97, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _createTicket() async {
    if (_formKey.currentState!.validate()) {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Vous devez être connecté pour créer un ticket.',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            backgroundColor: _errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 3),
          ),
        );
        return;
      }

      final newTicket = {
        'subject': _subjectController.text.trim(),
        'priority': _priority,
        'description': _descriptionController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'userId': user.uid,
      };

      try {
        await FirebaseFirestore.instance.collection('tickets').add(newTicket);
        await FirebaseFirestore.instance.collection('notifications').add({
          'title': 'Nouveau ticket',
          'message': 'Un nouveau ticket a été créé : "${_subjectController.text}"',
          'timestamp': FieldValue.serverTimestamp(),
        });

        final snackBar = SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_outline, color: _surfaceColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Ticket "${_subjectController.text}" créé avec succès !',
                  style: TextStyle(
                    color: _surfaceColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: _accentColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          elevation: 6,
          duration: const Duration(seconds: 3),
          dismissDirection: DismissDirection.horizontal,
        );

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(snackBar);

        _subjectController.clear();
        _descriptionController.clear();
        setState(() {
          _priority = null;
        });

        Future.delayed(const Duration(seconds: 1), () {
          Navigator.pop(context);
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erreur lors de la création du ticket : $e',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            backgroundColor: _errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: InputDecorationTheme(
          floatingLabelStyle: TextStyle(color: _primaryColor, fontWeight: FontWeight.w600),
          labelStyle: TextStyle(color: _hintColor, fontSize: 16),
          hintStyle: TextStyle(color: _hintColor.withOpacity(0.5)),
          errorStyle: TextStyle(color: _errorColor, fontWeight: FontWeight.w500),
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
          bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
          titleLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
      ),
      child: Scaffold(
        backgroundColor: _backgroundColor,
        appBar: AppBar(
          backgroundColor: _surfaceColor,
          elevation: 0,
          title: Text(
            'Nouveau Ticket',
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.w700,
              fontSize: 24,
              letterSpacing: 0.3,
            ),
          ),
          centerTitle: true,
          iconTheme: IconThemeData(color: _primaryColor),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
          ),
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_surfaceColor, _surfaceColor.withOpacity(0.95)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  spreadRadius: 1,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
          ),
        ),
        body: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
                    child: Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Column(
                              children: [
                                Icon(
                                  Icons.support_agent_rounded,
                                  size: 48,
                                  color: _secondaryColor,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Créer un nouveau ticket',
                                  style: TextStyle(
                                    fontSize: 20,
                                    color: _textColor,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Décrivez votre problème en détail',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: _hintColor,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 32),
                              ],
                            ),
                            TextFormField(
                              controller: _subjectController,
                              style: TextStyle(color: _textColor, fontSize: 16),
                              decoration: InputDecoration(
                                labelText: 'Sujet du Ticket',
                                hintText: 'Ex: Problème de connexion au réseau',
                                filled: true,
                                fillColor: _surfaceColor,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _hintColor.withOpacity(0.2)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _primaryColor, width: 2),
                                ),
                                errorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _errorColor, width: 1.5),
                                ),
                                focusedErrorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _errorColor, width: 2),
                                ),
                                contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                prefixIcon: Icon(Icons.title_rounded, color: _hintColor.withOpacity(0.6)),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez entrer un sujet';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            DropdownButtonFormField<String>(
                              dropdownColor: _surfaceColor,
                              style: TextStyle(color: _textColor, fontSize: 16),
                              decoration: InputDecoration(
                                labelText: 'Priorité',
                                filled: true,
                                fillColor: _surfaceColor,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _hintColor.withOpacity(0.2)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _primaryColor, width: 2),
                                ),
                                errorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _errorColor, width: 1.5),
                                ),
                                focusedErrorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _errorColor, width: 2),
                                ),
                                contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                prefixIcon: Icon(Icons.priority_high_rounded, color: _hintColor.withOpacity(0.6)),
                              ),
                              value: _priority,
                              hint: Text(
                                'Sélectionner la priorité',
                                style: TextStyle(color: _hintColor.withOpacity(0.5), fontSize: 16),
                              ),
                              items: [
                                _buildPriorityItem('Low', 'Faible', const Color(0xFF10B981)),
                                _buildPriorityItem('Medium', 'Moyenne', const Color(0xFFF59E0B)),
                                _buildPriorityItem('High', 'Haute', const Color(0xFFEF4444)),
                                _buildPriorityItem('Critical', 'Critique', const Color(0xFF7C3AED)),
                              ],
                              onChanged: (value) {
                                setState(() => _priority = value);
                              },
                              validator: (value) {
                                if (value == null) {
                                  return 'Veuillez sélectionner une priorité';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: _descriptionController,
                              maxLines: 6,
                              style: TextStyle(color: _textColor, fontSize: 16),
                              decoration: InputDecoration(
                                labelText: 'Description détaillée',
                                hintText: 'Décrivez votre problème en détail...',
                                filled: true,
                                fillColor: _surfaceColor,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _hintColor.withOpacity(0.2)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _primaryColor, width: 2),
                                ),
                                errorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _errorColor, width: 1.5),
                                ),
                                focusedErrorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: _errorColor, width: 2),
                                ),
                                contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                alignLabelWithHint: true,
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez entrer une description';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 32),
                            SizedBox(
                              height: 56,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _primaryColor,
                                  foregroundColor: _surfaceColor,
                                  shadowColor: _primaryColor.withOpacity(0.3),
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                                  animationDuration: const Duration(milliseconds: 200),
                                ),
                                onPressed: () {
                                  if (_formKey.currentState!.validate()) {
                                    _animationController.reverse().then((_) {
                                      _animationController.forward();
                                      _createTicket();
                                    });
                                  }
                                },
                                child: AnimatedBuilder(
                                  animation: _animationController,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: 1.0 + (_animationController.value * 0.03),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.add_rounded, size: 24, color: _surfaceColor),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Créer le Ticket',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 0.4,
                                              color: _surfaceColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  DropdownMenuItem<String> _buildPriorityItem(String value, String text, Color color) {
    return DropdownMenuItem(
      value: value,
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.2), width: 1),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.w500,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}