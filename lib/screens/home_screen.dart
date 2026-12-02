import 'dart:async';
import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_languages.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/speech_service.dart';
import '../widgets/service_navigation_card.dart';
import 'complaint_history_screen.dart';
import 'complaint_review_screen.dart';
import 'generic_info_screen.dart';
import 'notifications_screen.dart';
import 'raise_complaint_screen.dart';
import 'user_profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final SpeechService _speechService = SpeechService();
  Timer? _unreadTimer;

  bool _isListening = false;
  bool _speechAvailable = false;
  bool _isRefreshingCount = false;

  String _recognizedText = '';
  String selectedLanguage = 'en_IN';
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeSpeech();
    _safeLoadUnreadCount();
    _unreadTimer = Timer.periodic(
      const Duration(seconds: 45),
      (_) => _safeLoadUnreadCount(),
    );
  }

  @override
  void dispose() {
    _unreadTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _safeLoadUnreadCount();
    }
  }

  Future<void> _initializeSpeech() async {
    final available = await _speechService.initialize();

    if (!mounted) return;

    setState(() {
      _speechAvailable = available;
    });
  }

  Future<void> _safeLoadUnreadCount() async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      if (_unreadCount != 0 && mounted) {
        setState(() {
          _unreadCount = 0;
        });
      }
      return;
    }
    if (_isRefreshingCount) {
      return;
    }
    _isRefreshingCount = true;

    try {
      final count = await NotificationService.unreadCount();
      if (!mounted) return;
      setState(() {
        _unreadCount = count;
      });
    } finally {
      _isRefreshingCount = false;
    }
  }

  Future<void> _startListening() async {
    if (!_speechAvailable) {
      _showMessage('Speech recognition is not available on this device.');
      return;
    }

    setState(() {
      _isListening = true;
      _recognizedText = '';
    });

    await _speechService.startListening(
      localeId: selectedLanguage,
      onResult: (text) {
        if (!mounted) return;

        setState(() {
          _recognizedText = text;
        });
      },
    );
  }

  Future<void> _stopListening() async {
    await _speechService.stopListening();

    if (!mounted) return;

    setState(() {
      _isListening = false;
    });

    if (_recognizedText.trim().isEmpty) {
      _showMessage('No speech was detected. Please try again.');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ComplaintReviewScreen(
          complaintText: _recognizedText,
          language: AppLanguages.getLanguageName(selectedLanguage),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationsScreen()),
    );
    _safeLoadUnreadCount();
  }

  void _openPrivacyPolicy() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const GenericInfoScreen(
          title: 'Privacy Policy',
          icon: Icons.privacy_tip_outlined,
          subtitle: 'Data Protection & Grievance Confidentiality',
          contentItems: [
            {
              'header': 'Voice & Data Security',
              'body':
                  'All grievance submissions are encrypted and stored locally in device storage.',
            },
            {
              'header': 'Location Privacy',
              'body':
                  'GPS data is used exclusively to tag complaint locations for Panchayat resolution.',
            },
          ],
        ),
      ),
    );
  }

  void _openFaqs() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const GenericInfoScreen(
          title: 'FAQs & Help',
          icon: Icons.help_outline,
          subtitle: 'Frequently Asked Questions & Portal Support',
          contentItems: [
            {
              'header': 'How does voice submission work?',
              'body':
                  'Select your language, tap the microphone, speak naturally, and AI will classify your grievance.',
            },
            {
              'header': 'Can I edit my grievance before submitting?',
              'body':
                  'Yes! You can edit recognized text directly on the review screen before final submission.',
            },
          ],
        ),
      ),
    );
  }

  void _openContactUs() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const GenericInfoScreen(
          title: 'Contact Us',
          icon: Icons.contact_support_outlined,
          subtitle: 'Panchayati Raj Helpline & Assistance',
          contentItems: [
            {
              'header': 'Village Grievance Helpline',
              'body':
                  'Contact details will be provided by your Gram Panchayat office.',
            },
            {
              'header': 'Panchayat Helpdesk',
              'body':
                  'Visit your local Gram Panchayat office during working hours.',
            },
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Village Complaint Portal',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),
            Text(
              'AI-Powered Grievance Management',
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none, color: Colors.white),
                tooltip: 'Notifications',
                onPressed: _openNotifications,
              ),
              if (_unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      _unreadCount > 9 ? '9+' : '$_unreadCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // WELCOME BANNER
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.how_to_reg,
                              color: Colors.white,
                              size: 30,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Citizen Dashboard',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Fast, transparent & AI-powered grievance resolution for your village.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // QUICK ACTION GRID
                  Row(
                    children: [
                      Expanded(
                        child: _quickActionButton(
                          icon: Icons.edit_note,
                          title: 'Raise Complaint',
                          subtitle: 'Text Form Submit',
                          color: AppColors.primary,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const RaiseComplaintScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _quickActionButton(
                          icon: Icons.history,
                          title: 'My Complaints',
                          subtitle: 'Track Status',
                          color: const Color(0xFF1E88E5),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ComplaintHistoryScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // VOICE COMPLAINT SECTION
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'File a Complaint by Voice',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Select your language and tap the microphone',
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                        const SizedBox(height: 16),

                        // LANGUAGE DROPDOWN
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedLanguage,
                              isExpanded: true,
                              icon: const Icon(
                                Icons.language,
                                color: AppColors.primary,
                              ),
                              items: AppLanguages.languages.map((language) {
                                return DropdownMenuItem<String>(
                                  value: language['code'],
                                  child: Text(
                                    language['name']!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: _isListening
                                  ? null
                                  : (value) {
                                      if (value == null) return;
                                      setState(() {
                                        selectedLanguage = value;
                                      });
                                    },
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // MICROPHONE BUTTON
                        GestureDetector(
                          onTap: _isListening
                              ? _stopListening
                              : _startListening,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isListening
                                  ? Colors.red
                                  : AppColors.primary,
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      (_isListening
                                              ? Colors.red
                                              : AppColors.primary)
                                          .withValues(alpha: 0.25),
                                  blurRadius: 20,
                                  spreadRadius: 6,
                                ),
                              ],
                            ),
                            child: Icon(
                              _isListening ? Icons.stop : Icons.mic,
                              color: Colors.white,
                              size: 55,
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        Text(
                          _isListening
                              ? 'Listening... Tap to stop'
                              : 'Tap the microphone to speak',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: _isListening
                                ? Colors.red
                                : AppColors.textDark,
                          ),
                        ),

                        if (_recognizedText.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.text_snippet_outlined,
                                      color: AppColors.primary,
                                      size: 18,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Recognized Speech:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _recognizedText,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.4,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  // SERVICES SECTION
                  const Text(
                    'Services & Quick Links',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),

                  ServiceNavigationCard(
                    icon: Icons.edit_note,
                    title: 'Raise Complaint (Text Form)',
                    subtitle: 'Register grievance using detailed text form',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RaiseComplaintScreen(),
                        ),
                      );
                    },
                  ),

                  ServiceNavigationCard(
                    icon: Icons.mic_none,
                    title: 'Voice Grievance',
                    subtitle: 'Register grievance using AI voice input',
                    onTap: () {
                      if (_isListening) {
                        _stopListening();
                      } else {
                        _startListening();
                      }
                    },
                  ),

                  ServiceNavigationCard(
                    icon: Icons.history,
                    title: 'Complaint History',
                    subtitle: 'View submitted complaints & track status',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ComplaintHistoryScreen(),
                        ),
                      );
                    },
                  ),

                  ServiceNavigationCard(
                    icon: Icons.person_outline,
                    title: 'My Profile',
                    subtitle: 'View citizen details and portal preferences',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const UserProfileScreen(),
                        ),
                      );
                    },
                  ),

                  ServiceNavigationCard(
                    icon: Icons.notifications_none,
                    title: 'Notifications',
                    subtitle: 'Panchayat announcements & grievance alerts',
                    onTap: _openNotifications,
                  ),

                  ServiceNavigationCard(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy Policy',
                    subtitle: 'Data protection & security guidelines',
                    onTap: _openPrivacyPolicy,
                  ),

                  ServiceNavigationCard(
                    icon: Icons.help_outline,
                    title: 'FAQs & Help',
                    subtitle: 'User guide & answers to common questions',
                    onTap: _openFaqs,
                  ),

                  ServiceNavigationCard(
                    icon: Icons.contact_support_outlined,
                    title: 'Contact Us',
                    subtitle: 'Gram Panchayat support & helpline details',
                    onTap: _openContactUs,
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickActionButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
