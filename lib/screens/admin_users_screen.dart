import 'package:flutter/material.dart';

import '../l10n/admin_strings.dart';
import '../services/admin_repository.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Future<List<Map<String, dynamic>>> _users;

  @override
  void initState() {
    super.initState();
    _users = widget.repository.loadUserProfiles();
  }

  void _reload() => setState(() => _users = widget.repository.loadUserProfiles());

  Future<void> _setRole(Map<String, dynamic> user, String role) async {
    final strings = AdminStrings.of(context);
    final userId = user['user_id'] as String?;
    if (userId == null || userId == widget.repository.currentUserId) return;

    try {
      await widget.repository.updateUserRole(userId: userId, role: role);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.get('role_changed'))),
      );
      _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.errorMessage(error))),
        );
      }
    }
  }

  String _roleLabel(AdminStrings strings, String role) => switch (role) {
    'admin' => strings.get('make_admin'),
    'editor' => strings.get('make_editor'),
    _ => strings.get('make_reader'),
  };

  @override
  Widget build(BuildContext context) {
    final strings = AdminStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.get('manage_users'))),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _users,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(strings.errorMessage(snapshot.error!)),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _reload,
                      child: Text(strings.get('retry')),
                    ),
                  ],
                ),
              ),
            );
          }

          final users = snapshot.data ?? const <Map<String, dynamic>>[];
          if (users.isEmpty) {
            return Center(child: Text(strings.get('no_users')));
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: users.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final user = users[index];
                final userId = user['user_id'] as String? ?? '';
                final name = (user['display_name'] as String?)?.trim();
                final username = user['username'] as String?;
                final role = user['role'] as String? ?? 'reader';
                final isSelf = userId == widget.repository.currentUserId;
                final fallbackName = username == null
                    ? userId.substring(0, userId.length < 8 ? userId.length : 8)
                    : '@$username';

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Icon(
                        role == 'admin'
                            ? Icons.admin_panel_settings_outlined
                            : role == 'editor'
                                ? Icons.edit_outlined
                                : Icons.person_outline,
                      ),
                    ),
                    title: Text(name?.isNotEmpty == true ? name! : fallbackName),
                    subtitle: Text(
                      '${username == null ? '' : '@$username · '}${_roleLabel(strings, role)}',
                    ),
                    trailing: isSelf
                        ? Text(strings.get('current_account'))
                        : PopupMenuButton<String>(
                            tooltip: strings.get('role'),
                            onSelected: (value) => _setRole(user, value),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'reader',
                                child: Text(strings.get('make_reader')),
                              ),
                              PopupMenuItem(
                                value: 'editor',
                                child: Text(strings.get('make_editor')),
                              ),
                              PopupMenuItem(
                                value: 'admin',
                                child: Text(strings.get('make_admin')),
                              ),
                            ],
                          ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
