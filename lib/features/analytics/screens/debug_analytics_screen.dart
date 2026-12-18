import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/crashlytics_service.dart';

class DebugAnalyticsScreen extends StatefulWidget {
  const DebugAnalyticsScreen({super.key});

  @override
  State<DebugAnalyticsScreen> createState() => _DebugAnalyticsScreenState();
}

class _DebugAnalyticsScreenState extends State<DebugAnalyticsScreen> {
  final AnalyticsService _analytics = AnalyticsService();
  final CrashlyticsService _crashlytics = CrashlyticsService();
  User? _currentUser;
  final List<Map<String, dynamic>> _recentEvents = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    _currentUser = FirebaseAuth.instance.currentUser;
    setState(() => _isLoading = false);
  }

  void _logTestEvent(String eventName) {
    _analytics.logEvent(eventName, parameters: {
      'test': true,
      'timestamp': DateTime.now().toIso8601String(),
    });

    setState(() {
      _recentEvents.insert(0, {
        'name': eventName,
        'time': DateTime.now(),
        'status': 'success',
      });
      if (_recentEvents.length > 10) {
        _recentEvents.removeLast();
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Événement "$eventName" enregistré'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _testCrash() {
    _crashlytics.testCrash();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppColors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Debug Analytics',
          style: TextStyle(color: AppColors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildUserInfo(),
                  const SizedBox(height: AppSizes.space24),
                  _buildTestEvents(),
                  const SizedBox(height: AppSizes.space24),
                  _buildRecentEvents(),
                  const SizedBox(height: AppSizes.space24),
                  _buildCrashlyticsTest(),
                ],
              ),
            ),
    );
  }

  Widget _buildUserInfo() {
    return _buildSection(
      title: 'Utilisateur Connecté',
      icon: Icons.person,
      child: _currentUser != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow('UID', _currentUser!.uid),
                _buildInfoRow('Email', _currentUser!.email ?? 'Anonyme'),
                _buildInfoRow('Nom', _currentUser!.displayName ?? 'N/A'),
                _buildInfoRow('Anonyme', _currentUser!.isAnonymous ? 'Oui' : 'Non'),
              ],
            )
          : const Text(
              'Aucun utilisateur connecté',
              style: TextStyle(color: AppColors.textMuted),
            ),
    );
  }

  Widget _buildTestEvents() {
    final events = [
      ('quiz_started', 'Quiz Started'),
      ('quiz_completed', 'Quiz Completed'),
      ('millionaire_started', 'Millionaire Started'),
      ('daily_challenge_started', 'Daily Challenge'),
      ('achievement_unlocked', 'Achievement'),
      ('sign_in_google', 'Sign In Google'),
    ];

    return _buildSection(
      title: 'Tester des Événements',
      icon: Icons.play_arrow,
      child: Wrap(
        spacing: AppSizes.space8,
        runSpacing: AppSizes.space8,
        children: events.map((event) {
          return ElevatedButton(
            onPressed: () => _logTestEvent(event.$1),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentBlue.withValues(alpha: 0.2),
              foregroundColor: AppColors.accentBlue,
            ),
            child: Text(event.$2, style: const TextStyle(fontSize: AppSizes.fontSm)),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRecentEvents() {
    return _buildSection(
      title: 'Événements Récents',
      icon: Icons.history,
      child: _recentEvents.isEmpty
          ? const Text(
              'Aucun événement enregistré',
              style: TextStyle(color: AppColors.textMuted),
            )
          : Column(
              children: _recentEvents.map((event) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.space8),
                  child: Row(
                    children: [
                      Icon(
                        event['status'] == 'success'
                            ? Icons.check_circle
                            : Icons.error,
                        color: event['status'] == 'success'
                            ? AppColors.success
                            : AppColors.error,
                        size: 16,
                      ),
                      const SizedBox(width: AppSizes.space8),
                      Expanded(
                        child: Text(
                          event['name'],
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: AppSizes.fontSm,
                          ),
                        ),
                      ),
                      Text(
                        '${(event['time'] as DateTime).hour}:${(event['time'] as DateTime).minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: AppSizes.fontXs,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildCrashlyticsTest() {
    return _buildSection(
      title: 'Test Crashlytics',
      icon: Icons.bug_report,
      child: Column(
        children: [
          const Text(
            'En mode debug, vous pouvez tester Crashlytics.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: AppSizes.fontSm),
          ),
          const SizedBox(height: AppSizes.space12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _testCrash,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: BorderSide(color: AppColors.error.withValues(alpha: 0.3)),
              ),
              child: const Text('Tester un Crash'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.space16),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.textMuted.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.gold, size: 20),
              const SizedBox(width: AppSizes.space8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: AppSizes.fontMd,
                  fontWeight: FontWeight.bold,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.space12),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.space8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: AppSizes.fontSm,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: AppSizes.fontSm,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
