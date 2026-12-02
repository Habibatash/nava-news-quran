import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/app_config.dart';
import 'chat_strings.dart';
import '../../widgets/empty_state.dart';
import 'chat_conversation_screen.dart';
import 'chat_models.dart';
import 'chat_repository.dart';

class ChatInboxScreen extends StatefulWidget {
  const ChatInboxScreen({super.key});

  @override
  State<ChatInboxScreen> createState() => _ChatInboxScreenState();
}

class _ChatInboxScreenState extends State<ChatInboxScreen> {
  final ChatRepository _repository = ChatRepository();
  bool _loading = false;
  Map<String, dynamic>? _profile;
  List<ChatConversation> _conversations = const [];
  List<ChatRequest> _requests = const [];
  String? _loadError;

  @override
  void initState() {
    super.initState();
    if (AppConfig.supabaseInitialized && _repository.currentUser != null) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    if (!AppConfig.supabaseInitialized || _repository.currentUser == null) return;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final values = await Future.wait([
        _repository.loadMyProfile(),
        _repository.conversations(),
        _repository.incomingRequests(),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = values[0] as Map<String, dynamic>?;
        _conversations = values[1] as List<ChatConversation>;
        _requests = values[2] as List<ChatRequest>;
      });
    } catch (error) {
      if (mounted) setState(() => _loadError = ChatStrings.of(context).errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openNewChat() async {
    final strings = ChatStrings.of(context);
    final controller = TextEditingController();
    final username = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.get('new_chat')),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.none,
          decoration: InputDecoration(
            labelText: strings.get('username'),
            hintText: strings.get('enter_username'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(strings.get('close')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: Text(strings.get('send_request')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (username == null || username.trim().isEmpty) return;
    try {
      await _repository.sendChatRequest(username);
      if (!mounted) return;
      _toast(strings.get('request_sent'));
      await _refresh();
    } catch (_) {
      if (mounted) _toast(strings.get('search_user'));
    }
  }

  Future<void> _editProfile() async {
    final strings = ChatStrings.of(context);
    final usernameController = TextEditingController(
      text: _profile?['username'] as String? ?? '',
    );
    final displayController = TextEditingController(
      text: _profile?['display_name'] as String? ?? '',
    );
    var allowRequests = _profile?['allow_chat_requests'] == true;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(strings.get('profile')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: displayController,
                  maxLength: 48,
                  decoration: InputDecoration(labelText: strings.get('display_name')),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: usernameController,
                  maxLength: 24,
                  decoration: InputDecoration(
                    labelText: strings.get('username'),
                    helperText: strings.get('username_rules'),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: allowRequests,
                  onChanged: (value) => setDialogState(() => allowRequests = value),
                  title: Text(strings.get('allow_requests')),
                  subtitle: Text(strings.get('requests_off')),
                ),
                Text(strings.get('username_auto_note')),
                const SizedBox(height: 8),
                Text(strings.get('chat_request_privacy')),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(strings.get('close')),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await _repository.saveMyProfile(
                    username: usernameController.text,
                    displayName: displayController.text,
                    allowRequests: allowRequests,
                  );
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  await _refresh();
                  if (mounted) _toast(strings.get('profile_saved'));
                } catch (error) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text(ChatStrings.of(context).errorMessage(error))),
                    );
                  }
                }
              },
              child: Text(strings.get('save_profile')),
            ),
          ],
        ),
      ),
    );
    usernameController.dispose();
    displayController.dispose();
  }

  Future<void> _respond(ChatRequest request, bool accept) async {
    final strings = ChatStrings.of(context);
    try {
      await _repository.respondToRequest(requestId: request.id, accept: accept);
      await _refresh();
      if (mounted && accept) _toast(strings.get('open_chat'));
    } catch (error) {
      if (mounted) _toast(ChatStrings.of(context).errorMessage(error));
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = ChatStrings.of(context);
    if (!AppConfig.supabaseInitialized) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.get('messages'))),
        body: EmptyState(
          icon: Icons.cloud_off_outlined,
          title: strings.get('chat_setup'),
          message: strings.get('chat_backend'),
        ),
      );
    }

    if (_repository.currentUser == null) {
      return _MemberAuthPanel(
        repository: _repository,
        onAuthenticated: _refresh,
      );
    }

    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.get('messages')),
        actions: [
          IconButton(
            tooltip: strings.get('profile'),
            onPressed: _editProfile,
            icon: const Icon(Icons.manage_accounts_outlined),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'sign_out') {
                await _repository.signOut();
                if (mounted) {
                  setState(() {
                    _profile = null;
                    _conversations = const [];
                    _requests = const [];
                  });
                }
              } else {
                _editProfile();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'profile', child: Text(strings.get('profile'))),
              PopupMenuItem(value: 'sign_out', child: Text(strings.get('sign_out'))),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewChat,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(strings.get('new_chat')),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _loading && _profile == null
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 70),
                      EmptyState(
                        icon: Icons.error_outline,
                        title: strings.get('chat_setup'),
                        message: _loadError!,
                        actionLabel: strings.get('refresh'),
                        onAction: _refresh,
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    children: [
                      _ProfileSummary(profile: _profile, onTap: _editProfile),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.shield_outlined),
                            const SizedBox(width: 9),
                            Expanded(child: Text(strings.get('safety_note'))),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _SectionLabel(title: strings.get('requests')),
                      if (_requests.isEmpty)
                        _QuietLine(text: strings.get('no_requests'))
                      else
                        for (final request in _requests)
                          Card(
                            child: ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                              title: Text(request.senderDisplayName),
                              subtitle: Text('@${request.senderUsername}'),
                              trailing: Wrap(
                                spacing: 2,
                                children: [
                                  IconButton(
                                    tooltip: strings.get('accept'),
                                    onPressed: () => _respond(request, true),
                                    icon: Icon(Icons.check_circle, color: theme.colorScheme.primary),
                                  ),
                                  IconButton(
                                    tooltip: strings.get('decline'),
                                    onPressed: () => _respond(request, false),
                                    icon: const Icon(Icons.cancel_outlined),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      const SizedBox(height: 18),
                      _SectionLabel(title: strings.get('chats')),
                      if (_conversations.isEmpty)
                        _QuietLine(text: strings.get('no_chats'))
                      else
                        for (final conversation in _conversations)
                          Card(
                            child: ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                              title: Text(conversation.peerDisplayName),
                              subtitle: Text(
                                conversation.lastMessage?.isNotEmpty == true
                                    ? conversation.lastMessage!
                                    : '@${conversation.peerUsername}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const Icon(Icons.chevron_left),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ChatConversationScreen(
                                    conversation: conversation,
                                  ),
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
      ),
    );
  }
}

class _MemberAuthPanel extends StatefulWidget {
  const _MemberAuthPanel({
    required this.repository,
    required this.onAuthenticated,
  });

  final ChatRepository repository;
  final VoidCallback onAuthenticated;

  @override
  State<_MemberAuthPanel> createState() => _MemberAuthPanelState();
}

class _MemberAuthPanelState extends State<_MemberAuthPanel> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _displayName = TextEditingController();
  bool _creatingAccount = false;
  bool _busy = false;
  bool _hidePassword = true;
  bool _awaitingConfirmation = false;
  String? _pendingConfirmationEmail;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final strings = ChatStrings.of(context);
    try {
      if (_creatingAccount) {
        final response = await widget.repository.signUp(
          email: _email.text,
          password: _password.text,
          displayName: _displayName.text,
        );
        if (!mounted) return;
        if (response.session == null) {
          setState(() {
            _awaitingConfirmation = true;
            _pendingConfirmationEmail = _email.text.trim();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(strings.get('check_email'))),
          );
        } else {
          widget.onAuthenticated();
        }
      } else {
        await widget.repository.signIn(
          email: _email.text,
          password: _password.text,
        );
        _awaitingConfirmation = false;
        widget.onAuthenticated();
      }
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ChatStrings.of(context).errorMessage(error))),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.get('invalid_login'))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }


  Future<void> _resendConfirmation() async {
    final email = (_pendingConfirmationEmail ?? _email.text).trim();
    if (email.isEmpty || _busy) return;
    setState(() => _busy = true);
    final strings = ChatStrings.of(context);
    try {
      await widget.repository.resendSignupConfirmation(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.get('confirmation_resent'))),
      );
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.errorMessage(error))),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.get('resend_confirmation_error'))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ChatStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.get('messages'))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(Icons.forum_outlined, size: 48, color: theme.colorScheme.primary),
                      const SizedBox(height: 12),
                      Text(
                        strings.get(_creatingAccount ? 'member_signup' : 'member_login'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 18),
                      if (_creatingAccount) ...[
                        TextFormField(
                          controller: _displayName,
                          decoration: InputDecoration(labelText: strings.get('display_name')),
                          validator: (value) => (value ?? '').trim().isEmpty
                              ? strings.get('required')
                              : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(labelText: strings.get('email')),
                        validator: (value) =>
                            (value ?? '').contains('@') ? null : strings.get('required'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: _hidePassword,
                        decoration: InputDecoration(
                          labelText: strings.get('password'),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _hidePassword = !_hidePassword),
                            icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
                          ),
                        ),
                        validator: (value) => (value ?? '').length >= 8
                            ? null
                            : strings.get('required'),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(strings.get(_creatingAccount ? 'create_account' : 'sign_in')),
                      ),
                      if (_awaitingConfirmation) ...[
                        const SizedBox(height: 10),
                        Text(
                          strings.get('email_delivery_note'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
                        ),
                        TextButton.icon(
                          onPressed: _busy ? null : _resendConfirmation,
                          icon: const Icon(Icons.mark_email_read_outlined),
                          label: Text(strings.get('resend_confirmation')),
                        ),
                      ],
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                  _creatingAccount = !_creatingAccount;
                                  _awaitingConfirmation = false;
                                  _pendingConfirmationEmail = null;
                                }),
                        child: Text(strings.get(_creatingAccount ? 'member_login' : 'member_signup')),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        strings.get('safety_note'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileSummary extends StatelessWidget {
  const _ProfileSummary({required this.profile, required this.onTap});
  final Map<String, dynamic>? profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = ChatStrings.of(context);
    final username = profile?['username'] as String?;
    final displayName = profile?['display_name'] as String?;
    final allow = profile?['allow_chat_requests'] == true;
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: const CircleAvatar(child: Icon(Icons.account_circle_outlined)),
        title: Text(displayName?.isNotEmpty == true ? displayName! : strings.get('profile')),
        subtitle: Text(username == null ? strings.get('username_rules') : '@$username'),
        trailing: Icon(
          allow ? Icons.person_add_alt_1 : Icons.lock_outline,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, bottom: 9),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
      );
}

class _QuietLine extends StatelessWidget {
  const _QuietLine({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
        child: Text(
          text,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );
}
