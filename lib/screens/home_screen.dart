import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/pressable.dart';
import '../widgets/fade_page_route.dart';
import 'balance/balance_screen.dart';
import 'tickets/tickets_screen.dart';
import 'todos/todos_screen.dart';
import 'notes/notes_screen.dart';
import 'debts/debts_screen.dart';
import 'goals/goals_screen.dart';
import 'settings_screen.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HASABYM'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Sazlamalar',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          // Внутри AppBar, после IconButton с настройками
          IconButton(
            icon: const Icon(Icons.wifi),
            tooltip: 'Проверка Supabase',
            onPressed: () async {
              try {
                final data = await Supabase.instance.client
                    .from('transactions')
                    .select('id')
                    .timeout(const Duration(seconds: 10));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Успех! Записей: ${data.length}')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Ошибка: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 8),
            FadeSlideIn(
              delay: const Duration(milliseconds: 40),
              child: Pressable(
                onTap: () => Navigator.push(
                  context,
                  FadePageRoute(page: const BalanceScreen()),
                ),
                child: _MenuCard(
                  title: 'Balans',
                  subtitle: 'Girdeji we çykdajylar',
                  icon: Icons.account_balance_wallet_outlined,
                  accent: AppColors.gold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 120),
              child: Pressable(
                onTap: () => Navigator.push(
                  context,
                  FadePageRoute(page: const TicketsScreen()),
                ),
                child: _MenuCard(
                  title: 'Putýowka',
                  subtitle: 'Putýowkalar hasabaty we girdejisi',
                  icon: Icons.confirmation_number_outlined,
                  accent: AppColors.purple,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 200),
              child: Pressable(
                onTap: () => Navigator.push(
                  context,
                  FadePageRoute(page: const TodosScreen()),
                ),
                child: _MenuCard(
                  title: 'Etmeli işler',
                  subtitle: 'Gündelik etmeli işlerim, ýatlatmalar',
                  icon: Icons.checklist_outlined,
                  accent: AppColors.gold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 280),
              child: Pressable(
                onTap: () => Navigator.push(
                  context,
                  FadePageRoute(page: const NotesScreen()),
                ),
                child: _MenuCard(
                  title: 'Bellikler',
                  subtitle: 'Gerekli bellikler we pikirler',
                  icon: Icons.sticky_note_2_outlined,
                  accent: AppColors.purple,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 360),
              child: Pressable(
                onTap: () => Navigator.push(
                  context,
                  FadePageRoute(page: const DebtsScreen()),
                ),
                child: _MenuCard(
                  title: 'Bergi & Algy',
                  subtitle: 'Bergilerim we Algylarym',
                  icon: Icons.handshake_outlined,
                  accent: AppColors.gold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 440),
              child: Pressable(
                onTap: () => Navigator.push(
                  context,
                  FadePageRoute(page: const GoalsScreen()),
                ),
                child: _MenuCard(
                  title: 'Maksatlar',
                  subtitle: 'Islegler we maksat edinen zadym',
                  icon: Icons.flag_outlined,
                  accent: AppColors.purple,
                ),
              ),
            ),
            const SizedBox(height: 40),
            FadeSlideIn(
              delay: const Duration(milliseconds: 540),
              child: const Center(
                child: Text(
                  '2026 © AGALY',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;

  const _MenuCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: null,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border(left: BorderSide(color: accent, width: 4)),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: accent.withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
