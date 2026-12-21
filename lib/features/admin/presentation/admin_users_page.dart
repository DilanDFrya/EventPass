import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/auth/data/user_dto.dart';
import 'package:eventpass/features/auth/domain/role.dart';
import 'package:eventpass/features/auth/domain/user.dart';
import 'package:eventpass/features/auth/presentation/auth_controller.dart';
import 'package:eventpass/shared/network/dio_client.dart';
import 'package:eventpass/shared/ui/premium_widgets.dart';

/// Super Admin dashboard focused strictly on managing users and Organizer
/// accounts (`/v1/admin/users`).
class AdminUsersPage extends ConsumerStatefulWidget {
  const AdminUsersPage({super.key});

  @override
  ConsumerState<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends ConsumerState<AdminUsersPage> {
  final TextEditingController _searchController = TextEditingController();
  List<User> _users = const [];
  bool _loading = true;
  String? _error;
  Role? _roleFilter;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadUsers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      final query = <String, dynamic>{};
      if (_roleFilter != null) {
        query['role'] = _roleFilter!.apiValue;
      }
      final search = _searchController.text.trim();
      if (search.isNotEmpty) {
        query['search'] = search;
      }
      final response = await dio.get<List<dynamic>>(
        '/v1/admin/users',
        queryParameters: query.isEmpty ? null : query,
      );
      final items = (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((json) => UserDto.fromJson(json).toDomain())
          .toList();
      if (!mounted) return;
      setState(() {
        _users = items;
        _loading = false;
      });
    } on DioException catch (err) {
      if (!mounted) return;
      final data = err.response?.data;
      final msg = data is Map && data['message'] is String
          ? data['message'] as String
          : (err.message ?? 'Failed to load users.');
      setState(() {
        _error = msg;
        _loading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openUserDialog({User? existing}) async {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final deptCtrl = TextEditingController(text: existing?.department ?? '');
    final passCtrl = TextEditingController();
    Role selectedRole = existing?.role ?? Role.organizer;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Create User' : 'Edit User'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: l10n.fullName),
                ),
                const SizedBox(height: 10),
                if (existing == null) ...[
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: l10n.email),
                  ),
                  const SizedBox(height: 10),
                ],
                DropdownButtonFormField<Role>(
                  initialValue: selectedRole,
                  decoration: InputDecoration(labelText: l10n.accountRole),
                  items: [
                    DropdownMenuItem(
                      value: Role.organizer,
                      child: Text(l10n.roleOrganizer),
                    ),
                    DropdownMenuItem(
                      value: Role.attendee,
                      child: Text(l10n.roleAttendee),
                    ),
                    DropdownMenuItem(
                      value: Role.superAdmin,
                      child: Text(l10n.roleSuperAdmin),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedRole = value);
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: deptCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.departmentOptional,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: existing == null
                        ? l10n.password
                        : '${l10n.password} (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );

    if (saved != true || !mounted) return;

    try {
      final dio = ref.read(dioProvider);
      final dept = deptCtrl.text.trim();
      if (existing == null) {
        await dio.post<Map<String, dynamic>>(
          '/v1/admin/users',
          data: {
            'name': nameCtrl.text.trim(),
            'email': emailCtrl.text.trim(),
            'password': passCtrl.text,
            'role': selectedRole.apiValue,
            if (dept.isNotEmpty) 'department': dept,
          },
        );
      } else {
        final payload = <String, dynamic>{
          'name': nameCtrl.text.trim(),
          'role': selectedRole.apiValue,
          'department': dept.isEmpty ? null : dept,
        };
        if (passCtrl.text.isNotEmpty) {
          payload['password'] = passCtrl.text;
        }
        await dio.patch<Map<String, dynamic>>(
          '/v1/admin/users/${existing.id}',
          data: payload,
        );
      }
      await _loadUsers();
    } on DioException catch (err) {
      if (!mounted) return;
      final data = err.response?.data;
      final msg = data is Map && data['message'] is String
          ? data['message'] as String
          : l10n.actionFailed;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _deleteUser(User user) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete),
        content: Text('${user.name} (${user.email})'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(dioProvider).delete<void>('/v1/admin/users/${user.id}');
      await _loadUsers();
    } on DioException catch (err) {
      if (!mounted) return;
      final data = err.response?.data;
      final msg = data is Map && data['message'] is String
          ? data['message'] as String
          : l10n.actionFailed;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  String _roleLabel(AppLocalizations l10n, Role role) {
    return switch (role) {
      Role.superAdmin => l10n.roleSuperAdmin,
      Role.organizer => l10n.roleOrganizer,
      Role.attendee => l10n.roleAttendee,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentUserId = ref.watch(authControllerProvider).user?.id;

    return AmbientGlowBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(l10n.userManagementDashboard),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: IconButton.filledTonal(
                onPressed: () => _openUserDialog(),
                icon: const Icon(Icons.person_add_rounded, size: 20),
              ),
            ),
          ],
        ),
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 76),
          child: FloatingActionButton.extended(
            onPressed: () => _openUserDialog(),
            icon: const Icon(Icons.person_add_rounded),
            label: Text(l10n.roleOrganizer),
          ),
        ),
        body: RefreshIndicator(
          onRefresh: _loadUsers,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 160),
            children: [
              TextField(
                controller: _searchController,
                onSubmitted: (_) => _loadUsers(),
                decoration: InputDecoration(
                  hintText: l10n.searchEventsHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: _loadUsers,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: Text(l10n.allCategories),
                      selected: _roleFilter == null,
                      onSelected: (_) {
                        setState(() => _roleFilter = null);
                        _loadUsers();
                      },
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(l10n.roleOrganizer),
                      selected: _roleFilter == Role.organizer,
                      onSelected: (_) {
                        setState(() => _roleFilter = Role.organizer);
                        _loadUsers();
                      },
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(l10n.roleAttendee),
                      selected: _roleFilter == Role.attendee,
                      onSelected: (_) {
                        setState(() => _roleFilter = Role.attendee);
                        _loadUsers();
                      },
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(l10n.roleSuperAdmin),
                      selected: _roleFilter == Role.superAdmin,
                      onSelected: (_) {
                        setState(() => _roleFilter = Role.superAdmin);
                        _loadUsers();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (_loading)
                const EventPassLoadingState(compact: true)
              else if (_error != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(_error!, style: TextStyle(color: colorScheme.error)),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: _loadUsers,
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ..._users.map(
                  (user) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: colorScheme.primaryContainer,
                        child: Icon(
                          user.isSuperAdmin
                              ? Icons.admin_panel_settings_rounded
                              : user.isOrganizer
                              ? Icons.verified_rounded
                              : Icons.person_rounded,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      title: Text(
                        user.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${user.email} • ${_roleLabel(l10n, user.role)}',
                      ),
                      trailing: user.isSuperAdmin
                          ? null
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () =>
                                      _openUserDialog(existing: user),
                                ),
                                if (user.id != currentUserId)
                                  IconButton(
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: colorScheme.error,
                                    ),
                                    onPressed: () => _deleteUser(user),
                                  ),
                              ],
                            ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
