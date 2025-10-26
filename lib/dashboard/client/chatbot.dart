import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:string_similarity/string_similarity.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';

class ChatBotPage extends StatefulWidget {
  const ChatBotPage({super.key});

  @override
  _ChatBotPageState createState() => _ChatBotPageState();
}

class _ChatBotPageState extends State<ChatBotPage> with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  final ScrollController _scrollController = ScrollController();
  final Set<String> _askedQuestions = {};
  bool _isLoading = false;
  bool _isFirstLoad = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _showScrollDownButton = false;
  bool _showScrollUpButton = false;
  bool _isDarkMode = false;
  bool _expertMode = false;
  String? _selectedCategory;
  String _searchQuery = '';
  Timer? _debounceTimer;

  // 📋 Enhanced Knowledge Base with Categories
  final Map<String, List<Map<String, dynamic>>> _qaCategories = {
    'resolvit': [
      {'question': 'Qu\'est-ce que ResolvIT ?', 'answer': 'Resolv_IT est une application mobile pour créer, suivre et résoudre vos tickets d\'incidents facilement.', 'keywords': ['resolvit', 'application', 'appli']},
      {'question': 'Comment utiliser ResolvIT ?', 'answer': 'Pour utiliser ResolvIT :\n1. Connectez-vous\n2. Créez un ticket\n3. Décrivez votre problème\n4. Suivez les mises à jour', 'keywords': ['fonctionnement', 'utiliser', 'comment']},
    ],
    'support': [
      {'question': 'Comment créer un ticket ?', 'answer': 'Un ticket est une demande d\'assistance qui décrit votre problème technique. Créez-le via l\'application en décrivant votre problème par un seul clic sur le bouton en vert + .', 'keywords': ['ticket', 'demande', 'support']},
      {'question': 'Quels sont les statuts des tickets ?', 'answer': 'Les statuts possibles sont :\n- Ouvert\n- En cours\n- Résolu\n- Fermé', 'keywords': ['statut', 'état', 'avancement']},
      {'question': 'Comment signaler un problème technique ?', 'answer': 'Pour signaler un problème technique :\n1. Créez un ticket\n2. Décrivez le problème\n3. Ajoutez des captures si possible\n4. Envoyez', 'keywords': ['problème', 'bug', 'incident', 'erreur']},
    ],
    'contact': [
      {'question': 'Comment contacter le support ?', 'answer': 'Contactez-nous par :\n📧 supportTechnique@gmail.com\n📞 +216 71 338 826\n📞 +216 23 367 211', 'keywords': ['contact', 'email', 'téléphone']},
      {'question': 'Que faire en cas d\'urgence ?', 'answer': 'Service d\'urgence disponible 24/7 au :\n📞 +216 71 338 826\n📧 urgent@pictor-solutions.com', 'keywords': ['urgence', 'urgent', 'critique']},
    ],
    'company': [
      {'question': 'Qui est PICTOR Solutions ?', 'answer': 'PICTOR Solutions est une entreprise spécialisée dans les solutions numériques et la gestion d\'incidents IT depuis 2010.', 'keywords': ['pictor', 'entreprise', 'société']},
      {'question': 'Où se trouve PICTOR Solutions ?', 'answer': 'PICTOR Solutions se trouve au :\n12 Rue Ibn Al Jazzar, Nouvelle Ariana - 2080, Tunis, Tunisie', 'keywords': ['adresse', 'localisation', 'où']},
      {'question': 'Quels sont les horaires ?', 'answer': 'Nos horaires sont :\nLundi à Vendredi, de 8h30 à 17h30', 'keywords': ['horaires', 'heure', 'disponible']},
    ],
    'account': [
      {'question': 'Comment créer un compte ?', 'answer': 'Pour créer un compte :\n1. Téléchargez l\'application\n2. Cliquez sur \'S\'inscrire\'\n3. Remplissez le formulaire\n4. Confirmez votre email', 'keywords': ['compte', 'connexion', 'login']},
      {'question': 'Comment réinitialiser mon mot de passe ?', 'answer': 'Si vous avez oublié votre mot de passe :\n1. Cliquez sur \'Mot de passe oublié\'\n2. Entrez votre email\n3. Suivez le lien reçu\n4. Réinitialisez', 'keywords': ['mot de passe', 'password', 'mdp']},
    ],
  };

  final List<Map<String, String>> _quickReplies = [
    {'label': 'ResolvIT', 'payload': 'resolvit'},
    {'label': 'Support', 'payload': 'support'},
    {'label': 'Contact', 'payload': 'contact'},
    {'label': 'Entreprise', 'payload': 'company'},
    {'label': 'Compte', 'payload': 'account'},
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeInOut);
    _scrollController.addListener(_scrollListener);
    _showWelcomeMessage();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _controller.dispose();
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.maxScrollExtent > 0) {
      setState(() {
        _showScrollDownButton = _scrollController.offset < _scrollController.position.maxScrollExtent - 100;
        _showScrollUpButton = _scrollController.offset > 100;
      });
    }
  }

  void _showWelcomeMessage() {
    if (_isFirstLoad) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _messages.add({
              'sender': 'bot',
              'text': 'Bienvenue sur Resolv_IT ! Je suis votre assistant virtuel. Posez-moi vos questions ou choisissez une catégorie ci-dessous. 😊',
              'timestamp': DateTime.now(),
            });
            _isFirstLoad = false;
          });
          _animationController.forward(from: 0.0);
          _scrollToBottom();
        }
      });
    }
  }

  void _scrollToTop() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _normalizeText(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '') // Remove special characters
        .replaceAll(RegExp(r'\s+'), ' ') // Normalize whitespace
        .trim();
  }

  Map<String, dynamic>? _findBestResponse(String question) {
    final normalizedQuery = _normalizeText(question);
    final queryWords = normalizedQuery.split(' ');
    double bestScore = 0.4;
    Map<String, dynamic>? bestMatch;
    String? bestCategory;

    // Greetings
    if (RegExp(r'(bonjour|salut|coucou|hello|hi)', caseSensitive: false).hasMatch(normalizedQuery)) {
      return {
        'answer': DateTime.now().hour < 12
            ? 'Bonjour ! Comment puis-je vous aider aujourd\'hui ? 😊'
            : 'Bonsoir ! En quoi puis-je vous aider ? 🌙',
      };
    }

    // Thanks
    if (RegExp(r'(merci|remercie|remerciment|thanks)', caseSensitive: false).hasMatch(normalizedQuery)) {
      return {'answer': 'Je vous en prie ! N\'hésitez pas si vous avez d\'autres questions. 😊'};
    }

    // Search through categories and questions
    for (final category in _qaCategories.entries) {
      for (final item in category.value) {
        final normalizedQuestion = _normalizeText(item['question'] as String);
        final keywords = (item['keywords'] as List<String>).map(_normalizeText).toList();
        double score = StringSimilarity.compareTwoStrings(normalizedQuery, normalizedQuestion);

        // Boost score for keyword matches
        final commonWords = queryWords.toSet().intersection(keywords.toSet());
        score += commonWords.length * 0.15;

        // Boost score if the question matches the selected category
        if (_selectedCategory == category.key) {
          score += 0.2;
        }

        if (score > bestScore) {
          bestScore = score;
          bestMatch = item;
          bestCategory = category.key;
        }
      }
    }

    if (bestMatch != null && !_askedQuestions.contains(bestMatch['question'] as String)) {
      _askedQuestions.add(bestMatch['question'] as String);
      return {
        'answer': bestMatch['answer'] as String,
        'category': bestCategory,
        'question': bestMatch['question'] as String,
      };
    }

    // Fallback response
    return {
      'answer': 'Je n\'ai pas compris. Essayez des questions comme :\n- Comment créer un ticket ?\n- Où se trouve PICTOR Solutions ?\n- Quels sont vos horaires ?',
    };
  }

  void _sendMessage(String message) {
    if (message.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez entrer un message', style: GoogleFonts.poppins())),
      );
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _messages.add({'sender': 'user', 'text': message, 'timestamp': DateTime.now()});
      _isLoading = true;
    });
    _scrollToBottom();

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        final response = _findBestResponse(message);
        setState(() {
          _messages.add({
            'sender': 'bot',
            'text': response!['answer'] as String,
            'timestamp': DateTime.now(),
            'questionKey': response['question'],
          });
          _isLoading = false;
        });
        _animationController.forward(from: 0.0);
        _scrollToBottom();
      }
    });

    _controller.clear();
    setState(() {
      _searchQuery = '';
    });
  }

  void _clearChat() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Effacer la conversation', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        content: Text('Voulez-vous vraiment effacer toute la conversation ?', style: GoogleFonts.poppins()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler', style: GoogleFonts.poppins(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              setState(() {
                _messages.clear();
                _askedQuestions.clear();
                _isFirstLoad = true;
                _expertMode = false;
                _selectedCategory = null;
                _searchQuery = '';
                _showWelcomeMessage();
              });
              Navigator.pop(context);
            },
            child: Text('Effacer', style: GoogleFonts.poppins(color: const Color(0xFF6C63FF))),
          ),
        ],
      ),
    );
  }

  void _toggleTheme() {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
  }

  void _showFaqResponse(String question) {
    HapticFeedback.selectionClick();
    if (_askedQuestions.contains(question)) {
      final index = _messages.indexWhere((msg) => msg['questionKey'] == question);
      if (index != -1 && _scrollController.hasClients) {
        final offset = index * 100.0; // Approximate offset per message
        _scrollController.animateTo(
          offset,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    setState(() {
      _messages.add({'sender': 'user', 'text': question, 'timestamp': DateTime.now()});
      _isLoading = true;
    });
    _scrollToBottom();

    final response = _findBestResponse(question);
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _messages.add({
            'sender': 'bot',
            'text': response!['answer'] as String,
            'timestamp': DateTime.now(),
            'questionKey': response['question'],
          });
          _isLoading = false;
        });
        _animationController.forward(from: 0.0);
        _scrollToBottom();
      }
    });
  }

  void _handleQuickReplyClick(String payload) {
    if (payload == 'contact' && !_expertMode) {
      setState(() {
        _expertMode = true;
        _selectedCategory = null;
        _askedQuestions.clear();
        _searchQuery = '';
        _messages.add({
          'sender': 'bot',
          'text': 'Vous êtes maintenant en mode expert. Choisissez un moyen de contact ci-dessous.',
          'timestamp': DateTime.now(),
        });
      });
      _scrollToBottom();
      return;
    }

    setState(() {
      _selectedCategory = payload;
      _messages.add({
        'sender': 'user',
        'text': 'Catégorie : ${_quickReplies.firstWhere((q) => q['payload'] == payload)['label']}',
        'timestamp': DateTime.now(),
      });
    });
    _scrollToBottom();
  }

  void _handleBackClick() {
    setState(() {
      _selectedCategory = null;
      _expertMode = false;
      _messages.add({
        'sender': 'user',
        'text': 'Retour aux options principales',
        'timestamp': DateTime.now(),
      });
    });
    _scrollToBottom();
  }

  void _handleEmailExpert() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'supportTechnique@gmail.com',
      queryParameters: {
        'subject': 'Demande d\'assistance - ResolvIT',
        'body': 'Bonjour,\n\nJe souhaite obtenir de l\'aide concernant : [veuillez décrire votre demande].\n\nCordialement,\n[Votre nom]',
      },
    );
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d\'ouvrir l\'application email', style: GoogleFonts.poppins())),
      );
    }
  }

  void _handleCallExpert() async {
    final Uri phoneUri = Uri(scheme: 'tel', path: '+21671338826');
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d\'initier l\'appel', style: GoogleFonts.poppins())),
      );
    }
  }

  void _onSearchChanged(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      setState(() {
        _searchQuery = query;
      });
    });
  }

  String _formatTimestamp(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildMessage(Map<String, dynamic> message, double screenWidth, double screenHeight) {
    final isUser = message['sender'] == 'user';
    final timestamp = _formatTimestamp(message['timestamp'] as DateTime);
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        margin: EdgeInsets.symmetric(
          vertical: screenHeight * 0.01,
          horizontal: screenWidth * 0.03,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            if (!isUser)
              Container(
                margin: EdgeInsets.only(right: screenWidth * 0.02),
                child: CircleAvatar(
                  radius: screenWidth * 0.05,
                  backgroundColor: const Color(0xFF6C63FF),
                  backgroundImage: const AssetImage('assets/images/chatbot.jpg'),
                ),
              ),
            Flexible(
              child: Column(
                crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Container(
                    constraints: BoxConstraints(maxWidth: screenWidth * 0.75),
                    padding: EdgeInsets.symmetric(
                      horizontal: screenWidth * 0.04,
                      vertical: screenHeight * 0.015,
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? const Color(0xFF6C63FF)
                          : _isDarkMode
                          ? Colors.grey[800]
                          : const Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: Radius.circular(isUser ? 20 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 20),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: screenWidth * 0.015,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isUser)
                          Padding(
                            padding: EdgeInsets.only(right: screenWidth * 0.02),
                            child: Icon(Icons.smart_toy, size: screenWidth * 0.04, color: const Color(0xFF6C63FF)),
                          ),
                        Expanded(
                          child: Text(
                            message['text'] as String,
                            style: GoogleFonts.poppins(
                              color: isUser
                                  ? Colors.white
                                  : _isDarkMode
                                  ? Colors.white
                                  : const Color(0xFF333333),
                              fontSize: screenWidth * 0.04,
                              height: 1.5,
                            ),
                            softWrap: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: screenHeight * 0.005),
                    child: Text(
                      timestamp,
                      style: GoogleFonts.poppins(
                        fontSize: screenWidth * 0.03,
                        color: _isDarkMode ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isUser)
              Container(
                margin: EdgeInsets.only(left: screenWidth * 0.02),
                child: CircleAvatar(
                  radius: screenWidth * 0.05,
                  backgroundColor: const Color(0xFF4A90E2),
                  child: Icon(Icons.person, color: Colors.white, size: screenWidth * 0.06),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqButton(String question, double screenWidth, double screenHeight) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.015,
        vertical: screenHeight * 0.005,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: screenWidth * 0.4),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _isDarkMode ? Colors.grey[800] : const Color(0xFFF0F4FF),
            foregroundColor: const Color(0xFF6C63FF),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(screenWidth * 0.06),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.04,
              vertical: screenHeight * 0.015,
            ),
            elevation: _askedQuestions.contains(question) ? 0 : 2,
            shadowColor: Colors.transparent,
            textStyle: GoogleFonts.poppins(
              fontSize: screenWidth * 0.035,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: () => _showFaqResponse(question),
          child: Text(
            question,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: screenWidth * 0.035,
              fontWeight: FontWeight.w600,
              color: _isDarkMode ? Colors.white : const Color(0xFF6C63FF),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickReplyButton(Map<String, String> reply, double screenWidth, double screenHeight) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.015,
        vertical: screenHeight * 0.005,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: screenWidth * 0.4),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _isDarkMode ? Colors.grey[800] : const Color(0xFFF0F4FF),
            foregroundColor: const Color(0xFF6C63FF),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(screenWidth * 0.06),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.04,
              vertical: screenHeight * 0.015,
            ),
            elevation: 2,
            shadowColor: Colors.transparent,
            textStyle: GoogleFonts.poppins(
              fontSize: screenWidth * 0.035,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: () => _handleQuickReplyClick(reply['payload']!),
          child: Text(
            reply['label']!,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: screenWidth * 0.035,
              fontWeight: FontWeight.w600,
              color: _isDarkMode ? Colors.white : const Color(0xFF6C63FF),
            ),
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _filteredQuestions() {
    if (_searchQuery.isEmpty) {
      return _selectedCategory != null ? _qaCategories[_selectedCategory] ?? [] : [];
    }
    final normalizedQuery = _normalizeText(_searchQuery);
    final queryWords = normalizedQuery.split(' ');
    return _qaCategories.values
        .expand((category) => category)
        .where((item) {
      final normalizedQuestion = _normalizeText(item['question'] as String);
      final keywords = (item['keywords'] as List<String>).map(_normalizeText).toList();
      return queryWords.any((word) => normalizedQuestion.contains(word)) ||
          queryWords.any((word) => keywords.any((keyword) => keyword.contains(word))) ||
          keywords.any((keyword) => normalizedQuery.contains(keyword));
    })
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _isDarkMode ? ThemeData.dark() : ThemeData.light(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final screenHeight = constraints.maxHeight;
          final isMobile = screenWidth < 600;
          final isTablet = screenWidth >= 600 && screenWidth < 900;
          final visibleFaqCount = isMobile ? 2 : (isTablet ? 4 : 6);

          final filteredQuestions = _filteredQuestions();

          return Scaffold(
            backgroundColor: _isDarkMode ? Colors.grey[900] : const Color(0xFF6C63FF),
            body: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: _isDarkMode
                          ? [Colors.grey[900]!, Colors.grey[800]!]
                          : [const Color(0xFF6C63FF), const Color(0xFF8E8BFF)],
                    ),
                  ),
                ),
                Column(
                  children: [
                    // AppBar
                    AppBar(
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      title: Text(
                        '💬 Resolv_IT ChatBot',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: screenWidth * 0.045,
                        ),
                      ),
                      centerTitle: true,
                      actions: [
                        IconButton(
                          icon: Icon(
                            _isDarkMode ? Icons.light_mode : Icons.dark_mode,
                            size: screenWidth * 0.06,
                            color: Colors.white,
                          ),
                          onPressed: _toggleTheme,
                          tooltip: _isDarkMode ? 'Mode clair' : 'Mode sombre',
                        ),
                        IconButton(
                          icon: Icon(Icons.delete, size: screenWidth * 0.06, color: Colors.white),
                          onPressed: _clearChat,
                          tooltip: 'Effacer la conversation',
                        ),
                      ],
                      toolbarHeight: screenHeight * 0.08,
                    ),
                    // Avatar section
                    Container(
                      padding: EdgeInsets.symmetric(vertical: screenHeight * 0.02),
                      child: Center(
                        child: Image.asset(
                          'assets/images/chatboot.png',
                          width: screenWidth * 0.6,
                          height: screenHeight * 0.2,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(Icons.error, color: Colors.white, size: 50);
                          },
                        ),
                      ),
                    ),
                    // Search Bar
                    if (_expertMode || _selectedCategory != null || _searchQuery.isNotEmpty)
                      Container(
                        padding: EdgeInsets.all(screenWidth * 0.03),
                        margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.03),
                        child: TextField(
                          onChanged: _onSearchChanged,
                          decoration: InputDecoration(
                            hintText: 'Rechercher une question...',
                            hintStyle: GoogleFonts.poppins(
                              color: _isDarkMode ? Colors.grey[400] : Colors.grey[500],
                              fontSize: screenWidth * 0.04,
                            ),
                            filled: true,
                            fillColor: _isDarkMode ? Colors.grey[800] : const Color(0xFFF8F9FA),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(screenWidth * 0.06),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: screenWidth * 0.05,
                              vertical: screenHeight * 0.02,
                            ),
                            prefixIcon: Icon(Icons.search, color: _isDarkMode ? Colors.grey[400] : Colors.grey[500]),
                          ),
                          style: GoogleFonts.poppins(
                            fontSize: screenWidth * 0.04,
                            color: _isDarkMode ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                    // FAQ or Quick Replies
                    Container(
                      padding: EdgeInsets.all(screenWidth * 0.03),
                      decoration: BoxDecoration(
                        color: _isDarkMode ? Colors.grey[800] : Colors.white,
                        borderRadius: BorderRadius.circular(screenWidth * 0.05),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: screenWidth * 0.02,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.03),
                      constraints: BoxConstraints(maxHeight: screenHeight * 0.15),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: [
                            if (_expertMode) ...[
                              _buildFaqButton('Contacter par email', screenWidth, screenHeight),
                              _buildFaqButton('Appeler +216 71 338 826', screenWidth, screenHeight),
                            ] else if (_selectedCategory == null) ...[
                              ..._quickReplies.take(visibleFaqCount).map(
                                    (reply) => _buildQuickReplyButton(reply, screenWidth, screenHeight),
                              ),
                            ] else ...[
                              ...filteredQuestions.take(visibleFaqCount).map(
                                    (item) => _buildFaqButton(item['question'] as String, screenWidth, screenHeight),
                              ),
                            ],
                            if (_quickReplies.length > visibleFaqCount && _selectedCategory == null)
                              Padding(
                                padding: EdgeInsets.only(left: screenWidth * 0.02),
                                child: TextButton(
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Plus d\'options bientôt disponible !',
                                          style: GoogleFonts.poppins(),
                                        ),
                                        backgroundColor: const Color(0xFF6C63FF),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    'Voir plus',
                                    style: GoogleFonts.poppins(
                                      color: const Color(0xFF6C63FF),
                                      fontSize: screenWidth * 0.035,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (_selectedCategory != null)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.03, vertical: screenHeight * 0.01),
                        child: TextButton(
                          onPressed: _handleBackClick,
                          child: Row(
                            children: [
                              Icon(Icons.arrow_back, color: const Color(0xFF6C63FF), size: screenWidth * 0.05),
                              SizedBox(width: screenWidth * 0.02),
                              Text(
                                'Retour',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF6C63FF),
                                  fontSize: screenWidth * 0.035,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    SizedBox(height: screenHeight * 0.01),
                    // Messages
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: _isDarkMode ? Colors.grey[850] : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(screenWidth * 0.08),
                            topRight: Radius.circular(screenWidth * 0.08),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(screenWidth * 0.08),
                            topRight: Radius.circular(screenWidth * 0.08),
                          ),
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: EdgeInsets.only(
                              top: screenHeight * 0.02,
                              bottom: screenHeight * 0.1,
                              left: screenWidth * 0.02,
                              right: screenWidth * 0.02,
                            ),
                            reverse: false,
                            physics: const BouncingScrollPhysics(),
                            cacheExtent: 1000,
                            itemCount: _messages.length,
                            itemBuilder: (context, index) {
                              final message = _messages[index];
                              return _buildMessage(message, screenWidth, screenHeight);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // Input area
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: EdgeInsets.all(screenWidth * 0.03),
                    decoration: BoxDecoration(
                      color: _isDarkMode ? Colors.grey[850] : Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: screenWidth * 0.02,
                          offset: const Offset(0, -6),
                        ),
                      ],
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(screenWidth * 0.08),
                        topRight: Radius.circular(screenWidth * 0.08),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            decoration: InputDecoration(
                              hintText: 'Posez votre question...',
                              hintStyle: GoogleFonts.poppins(
                                color: _isDarkMode ? Colors.grey[400] : Colors.grey[500],
                                fontSize: screenWidth * 0.04,
                              ),
                              filled: true,
                              fillColor: _isDarkMode ? Colors.grey[800] : const Color(0xFFF8F9FA),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(screenWidth * 0.06),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: screenWidth * 0.05,
                                vertical: screenHeight * 0.02,
                              ),
                              suffixIcon: _isLoading
                                  ? Padding(
                                padding: EdgeInsets.all(screenWidth * 0.03),
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: const Color(0xFF6C63FF),
                                ),
                              )
                                  : null,
                            ),
                            style: GoogleFonts.poppins(
                              fontSize: screenWidth * 0.04,
                              color: _isDarkMode ? Colors.white : Colors.black,
                            ),
                            onSubmitted: _sendMessage,
                            textInputAction: TextInputAction.send,
                            maxLines: isMobile ? 3 : 4,
                            minLines: 1,
                          ),
                        ),
                        SizedBox(width: screenWidth * 0.02),
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF6C63FF).withOpacity(0.3),
                                blurRadius: screenWidth * 0.015,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: FloatingActionButton(
                            backgroundColor: const Color(0xFF6C63FF),
                            elevation: 0,
                            mini: isMobile,
                            onPressed: _isLoading
                                ? null
                                : () {
                              if (_expertMode && _controller.text.isEmpty) {
                                if (_controller.text == 'Contacter par email') {
                                  _handleEmailExpert();
                                } else if (_controller.text == 'Appeler +216 71 338 826') {
                                  _handleCallExpert();
                                }
                              } else {
                                _sendMessage(_controller.text);
                              }
                            },
                            child: Icon(
                              Icons.send,
                              color: Colors.white,
                              size: screenWidth * 0.06,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Scroll buttons
                if (_showScrollDownButton)
                  Positioned(
                    right: screenWidth * 0.05,
                    bottom: screenHeight * 0.15,
                    child: FloatingActionButton(
                      mini: true,
                      backgroundColor: _isDarkMode ? Colors.grey[800] : Colors.white,
                      onPressed: _scrollToBottom,
                      child: Icon(
                        Icons.keyboard_double_arrow_down,
                        color: const Color(0xFF6C63FF),
                        size: screenWidth * 0.06,
                      ),
                    ),
                  ),
                if (_showScrollUpButton)
                  Positioned(
                    right: screenWidth * 0.05,
                    bottom: screenHeight * 0.25,
                    child: FloatingActionButton(
                      mini: true,
                      backgroundColor: _isDarkMode ? Colors.grey[800] : Colors.white,
                      onPressed: _scrollToTop,
                      child: Icon(
                        Icons.keyboard_double_arrow_up,
                        color: const Color(0xFF6C63FF),
                        size: screenWidth * 0.06,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}