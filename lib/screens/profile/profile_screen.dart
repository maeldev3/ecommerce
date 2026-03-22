import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../services/auth_service.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            title: const Text('Mon Profil'),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6C63FF), Color(0xFF8B85FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: profileAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
                  error: (_, __) => const SizedBox(),
                  data: (profile) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      CircleAvatar(
                        radius: 40,
                        backgroundImage: profile?.avatarUrl != null ? NetworkImage(profile!.avatarUrl!) : null,
                        child: profile?.avatarUrl == null
                            ? Text(
                                (profile?.fullName ?? user?.email ?? '?').substring(0, 1).toUpperCase(),
                                style: const TextStyle(fontSize: 32, color: Colors.white),
                              )
                            : null,
                        backgroundColor: Colors.white24,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profile?.fullName ?? 'Utilisateur',
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        profile?.email ?? user?.email ?? '',
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _MenuSection(
                    title: 'Mon compte',
                    items: [
                      _MenuItem(icon: Icons.receipt_long, label: 'Mes commandes', onTap: () => context.go('/orders')),
                      _MenuItem(icon: Icons.location_on_outlined, label: 'Mes adresses', onTap: () => context.push('/profile/addresses')),
                      _MenuItem(icon: Icons.favorite_outline, label: 'Mes favoris', onTap: () => context.push('/products')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _MenuSection(
                    title: 'Paramètres',
                    items: [
                      _MenuItem(icon: Icons.notifications_outlined, label: 'Notifications', onTap: () {}),
                      _MenuItem(icon: Icons.language, label: 'Langue', onTap: () {}),
                      _MenuItem(icon: Icons.lock_outline, label: 'Sécurité', onTap: () {}),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _MenuSection(
                    title: 'Aide',
                    items: [
                      _MenuItem(icon: Icons.help_outline, label: 'Centre d\'aide', onTap: () {}),
                      _MenuItem(icon: Icons.privacy_tip_outlined, label: 'Politique de confidentialité', onTap: () {}),
                      _MenuItem(icon: Icons.info_outline, label: 'À propos', onTap: () {}),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Sign Out
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.logout, color: Colors.red),
                      title: const Text('Se déconnecter', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500)),
                      onTap: () async {
                        await ref.read(authServiceProvider).signOut();
                        if (context.mounted) context.go('/auth/login');
                      },
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  final String title;
  final List<_MenuItem> items;
  const _MenuSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        ),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: items.asMap().entries.map((e) {
              final item = e.value;
              final isLast = e.key == items.length - 1;
              return Column(
                children: [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(item.icon, color: const Color(0xFF6C63FF), size: 20),
                    ),
                    title: Text(item.label, style: const TextStyle(fontWeight: FontWeight.w500)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                    onTap: item.onTap,
                  ),
                  if (!isLast) const Divider(height: 1, indent: 56),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MenuItem({required this.icon, required this.label, required this.onTap});
}
