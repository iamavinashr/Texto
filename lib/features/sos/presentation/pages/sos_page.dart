import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../shared/services/sos_service.dart';
import '../../../../shared/services/location_service.dart';
import '../../../../shared/services/logging_service.dart';

/// SOS page for emergency contacts and sending distress messages.
class SosPage extends StatefulWidget {
  const SosPage({super.key});

  @override
  State<SosPage> createState() => _SosPageState();
}

class _SosPageState extends State<SosPage> {
  SosService? _sosService;

  bool _isInitialized = false;
  bool _isSending = false;
  List<EmergencyContact> _contacts = [];
  bool _includeLocation = true;
  String _sosMessage = 'I need help! This is an emergency.';

  final TextEditingController _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _messageController.text = _sosMessage;
    _initializeServices();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    _sosService = sl<SosService>();
    await _sosService!.init();

    final contacts = await _sosService!.getContacts();

    setState(() {
      _contacts = contacts;
      _isInitialized = true;
    });
  }

  Future<void> _addContact() async {
    if (_contacts.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.maxContactsReached)),
      );
      return;
    }

    final result = await showDialog<EmergencyContact>(
      context: context,
      builder: (context) => _ContactDialog(),
    );

    if (result != null) {
      final id = await _sosService!.addContact(result);
      await _refreshContacts();
    }
  }

  Future<void> _editContact(EmergencyContact contact) async {
    final result = await showDialog<EmergencyContact>(
      context: context,
      builder: (context) => _ContactDialog(contact: contact),
    );

    if (result != null) {
      await _sosService!.updateContact(result);
      await _refreshContacts();
    }
  }

  Future<void> _deleteContact(EmergencyContact contact) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.deleteContact),
        content: Text('Delete ${contact.name} from emergency contacts?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );

    if (confirm == true && contact.id != null) {
      await _sosService!.deleteContact(contact.id!);
      await _refreshContacts();
    }
  }

  Future<void> _refreshContacts() async {
    final contacts = await _sosService!.getContacts();
    setState(() {
      _contacts = contacts;
    });
  }

  Future<void> _sendSos() async {
    if (_contacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one emergency contact'),
        ),
      );
      return;
    }

    if (!_sosService!.canSendSos()) {
      final remaining = _sosService!.cooldownRemaining;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please wait ${remaining.inSeconds} seconds before sending another SOS',
          ),
        ),
      );
      return;
    }

    // Confirm dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: AppColors.sos),
            const SizedBox(width: 8),
            const Text('Send SOS?'),
          ],
        ),
        content: Text(AppStrings.sosConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.sos),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(AppStrings.sendSOS),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      _isSending = true;
    });

    try {
      final result = await _sosService!.sendSos(
        message: _messageController.text,
        includeLocation: _includeLocation,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: result.success
                ? AppColors.success
                : AppColors.error,
          ),
        );
      }
    } catch (e) {
      sl<LoggingService>().error('SOS error: $e', tag: 'SosPage');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.sosFailed),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.sos)),
      body: !_isInitialized
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: AppDimensions.pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // SOS Button
                  Center(
                    child: GestureDetector(
                      onTap: _isSending ? null : _sendSos,
                      child: Semantics(
                        button: true,
                        label: 'Send SOS emergency message',
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppColors.sos, AppColors.sosDark],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.sos.withValues(alpha: 0.4),
                                blurRadius: 30,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: _isSending
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                )
                              : const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.sos,
                                      size: 60,
                                      color: Colors.white,
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'SEND SOS',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppDimensions.spacingXl),

                  // Message input
                  Text(
                    AppStrings.sosMessage,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _messageController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Enter your emergency message',
                    ),
                    onChanged: (value) {
                      _sosMessage = value;
                    },
                  ),

                  const SizedBox(height: AppDimensions.spacingMd),

                  // Options
                  SwitchListTile(
                    title: const Text(AppStrings.includeLocation),
                    subtitle: const Text('Share your current GPS location'),
                    value: _includeLocation,
                    onChanged: (value) {
                      setState(() {
                        _includeLocation = value;
                      });
                    },
                  ),

                  const SizedBox(height: AppDimensions.spacingLg),

                  // Emergency contacts
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.emergencyContacts,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: _addContact,
                        tooltip: AppStrings.addContact,
                      ),
                    ],
                  ),

                  if (_contacts.isEmpty)
                    Card(
                      child: Padding(
                        padding: AppDimensions.cardPadding,
                        child: Column(
                          children: [
                            Icon(
                              Icons.person_add,
                              size: 48,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No emergency contacts yet',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Add up to 5 contacts who will be notified in an emergency',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...List.generate(_contacts.length, (index) {
                      final contact = _contacts[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.sos.withValues(
                              alpha: 0.15,
                            ),
                            child: Text(
                              contact.name.isNotEmpty
                                  ? contact.name[0].toUpperCase()
                                  : '?',
                              style: TextStyle(color: AppColors.sos),
                            ),
                          ),
                          title: Text(contact.name),
                          subtitle: Text(contact.phone),
                          trailing: PopupMenuButton(
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit),
                                    SizedBox(width: 8),
                                    Text(AppStrings.edit),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete, color: Colors.red),
                                    SizedBox(width: 8),
                                    Text(AppStrings.delete),
                                  ],
                                ),
                              ),
                            ],
                            onSelected: (value) {
                              if (value == 'edit') {
                                _editContact(contact);
                              } else if (value == 'delete') {
                                _deleteContact(contact);
                              }
                            },
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}

/// Dialog for adding/editing emergency contacts.
class _ContactDialog extends StatefulWidget {
  final EmergencyContact? contact;

  const _ContactDialog({this.contact});

  @override
  State<_ContactDialog> createState() => _ContactDialogState();
}

class _ContactDialogState extends State<_ContactDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _webhookController;
  bool _notifySms = true;
  bool _notifyWebhook = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.contact?.name ?? '');
    _phoneController = TextEditingController(text: widget.contact?.phone ?? '');
    _emailController = TextEditingController(text: widget.contact?.email ?? '');
    _webhookController = TextEditingController(
      text: widget.contact?.webhookUrl ?? '',
    );
    _notifySms = widget.contact?.notifySms ?? true;
    _notifyWebhook = widget.contact?.notifyWebhook ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _webhookController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.contact != null ? AppStrings.editContact : AppStrings.addContact,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) =>
                    value?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  prefixIcon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) =>
                    value?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email (optional)',
                  prefixIcon: Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Notify via Share'),
                value: _notifySms,
                onChanged: (value) {
                  setState(() {
                    _notifySms = value;
                  });
                },
                contentPadding: EdgeInsets.zero,
              ),
              SwitchListTile(
                title: const Text('Use Webhook'),
                value: _notifyWebhook,
                onChanged: (value) {
                  setState(() {
                    _notifyWebhook = value;
                  });
                },
                contentPadding: EdgeInsets.zero,
              ),
              if (_notifyWebhook) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _webhookController,
                  decoration: const InputDecoration(
                    labelText: 'Webhook URL',
                    prefixIcon: Icon(Icons.webhook),
                  ),
                  keyboardType: TextInputType.url,
                  validator: (value) {
                    if (_notifyWebhook && (value?.isEmpty == true)) {
                      return 'Webhook URL required';
                    }
                    return null;
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(AppStrings.cancel),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final contact = EmergencyContact(
                id: widget.contact?.id,
                name: _nameController.text,
                phone: _phoneController.text,
                email: _emailController.text.isEmpty
                    ? null
                    : _emailController.text,
                notifySms: _notifySms,
                notifyWebhook: _notifyWebhook,
                webhookUrl: _webhookController.text.isEmpty
                    ? null
                    : _webhookController.text,
              );
              Navigator.pop(context, contact);
            }
          },
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}
