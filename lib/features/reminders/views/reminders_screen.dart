import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/reminder.dart';
import '../viewmodels/reminder_viewmodel.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/constants/currency_helpers.dart';
import '../../../core/constants/currencies.dart';
import '../../../features/auth/viewmodels/auth_viewmodel.dart';
import '../../../core/viewmodels/currency_viewmodel.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  Reminder? _editingReminder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _AnimatedAddReminderButton(
              onTap: () => _showAddEditSheet(context),
            ),
          ),
        ],
      ),
      body: Consumer<ReminderViewModel>(
        builder: (context, viewModel, _) {
          if (viewModel.isLoading && viewModel.reminders.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (viewModel.reminders.isEmpty) {
            return _buildEmptyState(context);
          }

          return RefreshIndicator(
            onRefresh: () async {
              viewModel.sync(
                userId: context.read<AuthViewModel>().currentUser?.uid ?? '',
              );
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: viewModel.reminders.length,
              itemBuilder: (context, index) {
                final reminder = viewModel.reminders[index];
                return ReminderCard(
                  reminder: reminder,
                  onTap: () =>
                      _showAddEditSheet(context, reminder: reminder),
                  onToggleActive: (active) {
                    final updated = reminder.copyWith(isActive: active);
                    viewModel.updateReminder(updated);
                  },
                  onDelete: () {
                    showDialog(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Cancel Reminder'),
                        content: Text(
                          'Stop reminders for ${reminder.serviceName}? '
                          'This cannot be undone.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              Navigator.pop(dialogContext);
                              viewModel.deleteReminder(reminder.id);
                            },
                            child: const Text('Yes, Delete'),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '⏰',
              style: TextStyle(fontSize: 64, height: 1),
            ),
            const SizedBox(height: 16),
            const Text(
              'No reminders yet',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add subscription reminders and get notified 4 days before they\'re due.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => _showAddEditSheet(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 24),
              label: const Text(
                'Add Reminder',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddEditSheet(BuildContext context, {Reminder? reminder}) {
    _editingReminder = reminder;
    final isEdit = reminder != null;

    final serviceNameController =
        TextEditingController(text: reminder?.serviceName);
    final serviceNameFocus = FocusNode();
    final amountController =
        TextEditingController(text: reminder?.amount.toString());
    String selectedCurrency = reminder?.currency ?? _getUserCurrency(context);
    // Default a new reminder's due date to today (not a month ahead).
    DateTime selectedDate = reminder?.dueDate ?? DateTime.now();
    // Tracks which quick-select card is highlighted.
    String? selectedService = reminder?.serviceName;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEdit ? 'Edit Reminder' : 'Add Reminder',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Service quick-select grid
              const Text(
                'Select a service',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 200,
                child: Scrollbar(
                  thumbVisibility: true,
                  child: GridView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(right: 4),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 1.1,
                    ),
                    itemCount: reminderServicePresets.length,
                    itemBuilder: (context, index) {
                      final service = reminderServicePresets[index];
                      return _AnimatedServiceCard(
                        emoji: service.icon,
                        name: service.name,
                        isSelected: selectedService == service.name,
                        onTap: () {
                          setState(() {
                            selectedService = service.name;
                            if (service.name == 'Custom') {
                              // Let the user type their own service: clear the
                              // field and focus it. Unknown names default to 🔔.
                              serviceNameController.clear();
                              serviceNameFocus.requestFocus();
                            } else {
                              serviceNameController.text = service.name;
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Service name field
              TextField(
                controller: serviceNameController,
                focusNode: serviceNameFocus,
                decoration: const InputDecoration(
                  labelText: 'Service name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Amount field
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: '${CurrencyHelpers.symbolFor(selectedCurrency)} ',
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Currency field
              DropdownButtonFormField<String>(
                value: selectedCurrency,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
                items: supportedCurrencies.map((c) {
                  return DropdownMenuItem(
                    value: c.code,
                    child: Row(
                      children: [
                        Text(c.flag.isNotEmpty ? '${c.flag} ' : ''),
                        Text(c.code),
                        const SizedBox(width: 4),
                        Text(c.symbol),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedCurrency = value);
                  }
                },
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                borderRadius: BorderRadius.circular(12),
              ),
              const SizedBox(height: 16),

              // Date picker
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: Text(
                    'Due date: ${AppFormatters.formatDate(selectedDate)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (date != null) {
                    setState(() => selectedDate = date);
                  }
                },
              ),
              const SizedBox(height: 24),

              // Save button
              SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6C47FF), Color(0xFF00D4AA)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: ElevatedButton(
                    onPressed: () async {
                      final serviceName =
                          serviceNameController.text.trim();
                      final amount =
                          double.tryParse(amountController.text);

                      if (serviceName.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter a service name'),
                          ),
                        );
                        return;
                      }

                      if (amount == null || amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter a valid amount'),
                          ),
                        );
                        return;
                      }

                      final userId = context
                          .read<AuthViewModel>()
                          .currentUser
                          ?.uid;
                      if (userId == null || userId.isEmpty) {
                        AppLogger.error(
                            'Cannot save reminder: userId is null or empty');
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'You must be signed in to save a reminder'),
                          ),
                        );
                        return;
                      }

                      final reminder = Reminder(
                        id: const Uuid().v4(),
                        userId: userId,
                        serviceName: serviceName,
                        serviceIcon: _getServiceIconForName(serviceName),
                        amount: amount,
                        currency: selectedCurrency,
                        dueDate: selectedDate,
                        isActive: true,
                        createdAt: DateTime.now(),
                      );

                      if (isEdit && _editingReminder != null) {
                        final updated = reminder.copyWith(
                            id: _editingReminder!.id);
                        await context
                            .read<ReminderViewModel>()
                            .updateReminder(updated);
                      } else {
                        await context
                            .read<ReminderViewModel>()
                            .addReminder(reminder);
                      }

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isEdit ? 'Reminder updated' : 'Reminder added'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Text(
                      isEdit ? 'Update Reminder' : 'Add Reminder',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
          ),
        ),
      ),
    );
  }

  String _getServiceIconForName(String serviceName) {
    final lower = serviceName.toLowerCase();
    if (lower.contains('netflix')) return '🎬';
    if (lower.contains('amazon')) return '📦';
    if (lower.contains('spotify')) return '🎵';
    if (lower.contains('youtube')) return '▶️';
    if (lower.contains('apple') || lower.contains('music')) return '🎵';
    if (lower.contains('dstv')) return '📺';
    if (lower.contains('gotv') || lower.contains('go tv')) return '📺';
    if (lower.contains('showmax')) return '🎥';
    if (lower.contains('startimes')) return '📡';
    if (lower.contains('canal')) return '📺';
    if (lower.contains('mtn')) return '📱';
    if (lower.contains('airtel')) return '📱';
    if (lower.contains('glo')) return '📱';
    if (lower.contains('9mobile')) return '📱';
    if (lower.contains('electric') || lower.contains('power')) return '⚡';
    if (lower.contains('microsoft') || lower.contains('365')) return '💼';
    if (lower.contains('adobe')) return '🎨';
    if (lower.contains('canva')) return '🎨';
    if (lower.contains('icloud')) return '☁️';
    if (lower.contains('google')) return '☁️';
    if (lower.contains('dropbox')) return '☁️';
    if (lower.contains('chatgpt') || lower.contains('plus')) return '🤖';
    if (lower.contains('linkedin')) return '💼';
    if (lower.contains('whatsapp') || lower.contains('business')) return '📲';
    return '🔔';
  }

  /// The user's profile currency, used as the default for a new reminder.
  ///
  /// Falls back to USD when the provider is not available (e.g. in a widget
  /// test that pumps this screen without the full provider tree).
  String _getUserCurrency(BuildContext context) {
    try {
      return context.read<CurrencyViewModel>().selectedCurrency;
    } on ProviderNotFoundException {
      return 'USD';
    }
  }
}

class ReminderCard extends StatelessWidget {
  final Reminder reminder;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onDelete;

  const ReminderCard({
    super.key,
    required this.reminder,
    required this.onTap,
    required this.onToggleActive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final color = _getServiceColor(reminder.serviceName);
    final days = reminder.daysUntilDue;
    final chipData = _getChipData(days);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Service icon in circle
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    reminder.serviceIcon,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Service info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.serviceName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppFormatters.formatCurrency(
                        reminder.amount,
                        symbol:
                            CurrencyHelpers.symbolFor(reminder.currency),
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      reminder.isActive ? '🔁 Renews monthly' : '⏸ Paused',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              // Right side: date and chip
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppFormatters.formatDate(reminder.dueDate),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: chipData.$1,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      chipData.$2,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: chipData.$3,
                      ),
                    ),
                  ),
                ],
              ),

              // Menu
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert,
                  color: AppColors.textSecondary,
                ),
                onSelected: (value) {
                  if (value == 'toggle') {
                    onToggleActive(!reminder.isActive);
                  } else if (value == 'edit') {
                    onTap();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'toggle',
                    child: Row(
                      children: [
                        Icon(
                          reminder.isActive
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(reminder.isActive ? 'Pause' : 'Resume'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 20),
                        SizedBox(width: 10),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(Icons.delete,
                            size: 20, color: AppColors.error),
                        const SizedBox(width: 10),
                        const Text(
                          'Delete',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  (Color, String, Color) _getChipData(int days) {
    if (days < 0) {
      return (Colors.red.shade100, 'Overdue', Colors.red.shade700);
    }
    if (days == 0) {
      return (Colors.red.shade100, 'Due today', Colors.red.shade700);
    }
    if (days == 1) {
      return (Colors.red.shade100, 'Due tomorrow', Colors.red.shade700);
    }
    if (days <= Reminder.notificationWindowDays) {
      return (Colors.amber.shade100, 'Due in $days days', Colors.amber.shade800);
    }
    return (
      Colors.grey.shade100,
      AppFormatters.formatDate(reminder.dueDate),
      AppColors.textSecondary
    );
  }

  Color _getServiceColor(String serviceName) {
    final lower = serviceName.toLowerCase();
    if (lower.contains('netflix') ||
        lower.contains('youtube') ||
        lower.contains('showmax')) {
      return const Color(0xFFE50914);
    }
    if (lower.contains('spotify')) return const Color(0xFF1DB954);
    if (lower.contains('amazon') || lower.contains('prime')) {
      return const Color(0xFF232F3E);
    }
    if (lower.contains('apple')) return const Color(0xFFFA2C27);
    if (lower.contains('mtn') ||
        lower.contains('airtel') ||
        lower.contains('glo') ||
        lower.contains('9mobile')) {
      return const Color(0xFFFFD700);
    }
    if (lower.contains('electric') || lower.contains('power')) {
      return const Color(0xFFFFD700);
    }
    if (lower.contains('microsoft') || lower.contains('365')) {
      return const Color(0xFF0078D4);
    }
    if (lower.contains('adobe') || lower.contains('canva')) {
      return const Color(0xFFFF0000);
    }
    if (lower.contains('icloud') ||
        lower.contains('dropbox') ||
        lower.contains('google')) {
      return const Color(0xFF0062E5);
    }
    if (lower.contains('chatgpt')) return const Color(0xFF46C3D0);
    if (lower.contains('linkedin')) return const Color(0xFF0077B5);
    if (lower.contains('whatsapp') || lower.contains('business')) {
      return const Color(0xFF25D366);
    }
    return AppColors.primary;
  }
}

/// Brand presentation for a quick-select service: either a Font Awesome brand
/// glyph or a short emoji/monogram badge, plus the brand's colour.
class _ServiceBrand {
  final String emoji;
  final Color brandColor;
  final Color textColor;
  const _ServiceBrand({
    required this.emoji,
    required this.brandColor,
    this.textColor = Colors.white,
  });
}

const Map<String, _ServiceBrand> _serviceBrands = {
  'Netflix': _ServiceBrand(emoji: 'N', brandColor: Color(0xFFE50914)),
  'Amazon Prime': _ServiceBrand(emoji: '📦', brandColor: Color(0xFF00A8E0)),
  'Spotify': _ServiceBrand(emoji: '♪', brandColor: Color(0xFF1DB954)),
  'YouTube Premium': _ServiceBrand(emoji: '▶', brandColor: Color(0xFFFF0000)),
  'Apple Music': _ServiceBrand(emoji: '♫', brandColor: Color(0xFFFC3C44)),
  'Apple TV+': _ServiceBrand(emoji: '🍎', brandColor: Color(0xFF000000)),
  'iCloud': _ServiceBrand(emoji: '☁', brandColor: Color(0xFF3478F6)),
  'Disney+': _ServiceBrand(emoji: '🏰', brandColor: Color(0xFF113CCF)),
  'HBO Max': _ServiceBrand(emoji: 'H', brandColor: Color(0xFF5822B4)),
  'Hulu': _ServiceBrand(emoji: '▶', brandColor: Color(0xFF1CE783)),
  'Paramount+': _ServiceBrand(emoji: '⭐', brandColor: Color(0xFF0064FF)),
  'Crunchyroll': _ServiceBrand(emoji: '🍊', brandColor: Color(0xFFF47521)),
  'Showmax': _ServiceBrand(emoji: 'S', brandColor: Color(0xFFE4001B)),
  'DSTV': _ServiceBrand(emoji: '📡', brandColor: Color(0xFF003087)),
  'GOtv': _ServiceBrand(emoji: 'G', brandColor: Color(0xFF00529B)),
  'StarTimes': _ServiceBrand(emoji: '⭐', brandColor: Color(0xFFE31837)),
  'Canal+': _ServiceBrand(emoji: 'C+', brandColor: Color(0xFF000000)),
  'Twitch': _ServiceBrand(emoji: 'T', brandColor: Color(0xFF9146FF)),
  'MTN': _ServiceBrand(emoji: 'M', brandColor: Color(0xFFFFCC00), textColor: Color(0xFF000000)),
  'Airtel': _ServiceBrand(emoji: 'A', brandColor: Color(0xFFE40000)),
  'Glo': _ServiceBrand(emoji: 'G', brandColor: Color(0xFF008000)),
  '9mobile': _ServiceBrand(emoji: '9', brandColor: Color(0xFF006600)),
  'Electricity': _ServiceBrand(emoji: '⚡', brandColor: Color(0xFFF59E0B)),
  'Microsoft 365': _ServiceBrand(emoji: 'M', brandColor: Color(0xFF0078D4)),
  'Adobe': _ServiceBrand(emoji: 'Ai', brandColor: Color(0xFFFF0000)),
  'Canva': _ServiceBrand(emoji: 'C', brandColor: Color(0xFF00C4CC)),
  'Google One': _ServiceBrand(emoji: 'G', brandColor: Color(0xFF4285F4)),
  'Dropbox': _ServiceBrand(emoji: '📥', brandColor: Color(0xFF0061FF)),
  'Slack': _ServiceBrand(emoji: 'S', brandColor: Color(0xFF4A154B)),
  'Zoom': _ServiceBrand(emoji: 'Z', brandColor: Color(0xFF2D8CFF)),
  'Notion': _ServiceBrand(emoji: 'N', brandColor: Color(0xFF000000)),
  'Grammarly': _ServiceBrand(emoji: 'G', brandColor: Color(0xFF15C39A)),
  'NordVPN': _ServiceBrand(emoji: '🔐', brandColor: Color(0xFF4687FF)),
  'LastPass': _ServiceBrand(emoji: '🔑', brandColor: Color(0xFFD32D27)),
  'ExpressVPN': _ServiceBrand(emoji: '🔒', brandColor: Color(0xFFDA3940)),
  // ── AI services ──
  'ChatGPT': _ServiceBrand(emoji: '🤖', brandColor: Color(0xFF10A37F)),
  'Claude': _ServiceBrand(emoji: '🧠', brandColor: Color(0xFFD97706)),
  'Gemini': _ServiceBrand(emoji: '♊', brandColor: Color(0xFF4285F4)),
  'Copilot': _ServiceBrand(emoji: '🪟', brandColor: Color(0xFF0078D4)),
  'Grok': _ServiceBrand(emoji: 'X', brandColor: Color(0xFF000000)),
  'Perplexity': _ServiceBrand(emoji: '🔍', brandColor: Color(0xFF20808D)),
  'Kimi': _ServiceBrand(emoji: '🌙', brandColor: Color(0xFF6366F1)),
  'DeepSeek': _ServiceBrand(emoji: '🐋', brandColor: Color(0xFF0EA5E9)),
  'Mistral': _ServiceBrand(emoji: '💫', brandColor: Color(0xFF7C3AED)),
  'Poe': _ServiceBrand(emoji: '💬', brandColor: Color(0xFF6C47FF)),
  'Meta AI': _ServiceBrand(emoji: '🔵', brandColor: Color(0xFF0866FF)),
  'Midjourney': _ServiceBrand(emoji: '🎨', brandColor: Color(0xFF000000)),
  'Adobe Firefly': _ServiceBrand(emoji: '🔥', brandColor: Color(0xFFFF0000)),
  'Runway': _ServiceBrand(emoji: '🎬', brandColor: Color(0xFF000000)),
  'DALL-E': _ServiceBrand(emoji: '🖼️', brandColor: Color(0xFF10A37F)),
  'ElevenLabs': _ServiceBrand(emoji: '🎙️', brandColor: Color(0xFF1A1A2E)),
  'Suno': _ServiceBrand(emoji: '🎵', brandColor: Color(0xFF6366F1)),
  'Jasper': _ServiceBrand(emoji: '✍️', brandColor: Color(0xFF6C47FF)),
  'Writesonic': _ServiceBrand(emoji: '✏️', brandColor: Color(0xFF7C3AED)),
  'Copy.ai': _ServiceBrand(emoji: '📝', brandColor: Color(0xFF6C47FF)),
  'GitHub Copilot': _ServiceBrand(emoji: '👾', brandColor: Color(0xFF24292E)),
  'Cursor': _ServiceBrand(emoji: '💻', brandColor: Color(0xFF000000)),
  'Tabnine': _ServiceBrand(emoji: '⌨️', brandColor: Color(0xFF6C47FF)),
  'LinkedIn Premium': _ServiceBrand(emoji: 'in', brandColor: Color(0xFF0A66C2)),
  'WhatsApp Business': _ServiceBrand(emoji: 'W', brandColor: Color(0xFF25D366)),
  'Xbox Game Pass': _ServiceBrand(emoji: 'X', brandColor: Color(0xFF107C10)),
  'PlayStation Plus': _ServiceBrand(emoji: 'P', brandColor: Color(0xFF003087)),
  'Nintendo Switch Online': _ServiceBrand(emoji: '🎮', brandColor: Color(0xFFE4000F)),
  'Steam': _ServiceBrand(emoji: 'S', brandColor: Color(0xFF1B2838)),
  'Paystack': _ServiceBrand(emoji: 'P', brandColor: Color(0xFF00C3F7)),
  'Flutterwave': _ServiceBrand(emoji: 'F', brandColor: Color(0xFFFF5B2D)),
  'QuickBooks': _ServiceBrand(emoji: 'QB', brandColor: Color(0xFF2CA01C)),
  'Xero': _ServiceBrand(emoji: 'X', brandColor: Color(0xFF13B5EA)),
  'Calm': _ServiceBrand(emoji: '🧘', brandColor: Color(0xFF0078A8)),
  'Headspace': _ServiceBrand(emoji: '🧠', brandColor: Color(0xFFFF6B35)),
  'MyFitnessPal': _ServiceBrand(emoji: '💪', brandColor: Color(0xFF0077C8)),
  'Duolingo': _ServiceBrand(emoji: '🦜', brandColor: Color(0xFF58CC02)),
  'Tidal': _ServiceBrand(emoji: '🎵', brandColor: Color(0xFF000000)),
  'Deezer': _ServiceBrand(emoji: '🎵', brandColor: Color(0xFFAC34BF)),
  'Boomplay': _ServiceBrand(emoji: '🎵', brandColor: Color(0xFFFF3F34)),
  'Custom': _ServiceBrand(emoji: '➕', brandColor: Color(0xFF6C47FF)),
};

/// Animated, brand-styled service card used in the quick-select grid.
class _AnimatedServiceCard extends StatefulWidget {
  final String emoji;
  final String name;
  final bool isSelected;
  final VoidCallback onTap;
  const _AnimatedServiceCard({
    required this.emoji,
    required this.name,
    required this.isSelected,
    required this.onTap,
  });
  @override
  State<_AnimatedServiceCard> createState() => _AnimatedServiceCardState();
}

class _AnimatedServiceCardState extends State<_AnimatedServiceCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _float;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: 1800 + (widget.name.hashCode.abs() % 600),
      ),
    )..repeat(reverse: true);
    _float = Tween<double>(begin: -2.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildServiceIcon(_ServiceBrand brand, bool isSelected) {
    if (brand.emoji.length <= 2) {
      return Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected
              ? Colors.white.withValues(alpha: 0.2)
              : brand.brandColor,
        ),
        child: Center(
          child: Text(
            brand.emoji,
            style: TextStyle(
              fontSize: brand.emoji.length == 1 ? 18 : 13,
              fontWeight: FontWeight.w900,
              color: isSelected ? Colors.white : brand.textColor,
            ),
          ),
        ),
      );
    } else {
      return Text(
        brand.emoji,
        style: const TextStyle(fontSize: 26),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFF6C47FF);
    const teal = Color(0xFF00D4AA);
    final brand = _serviceBrands[widget.name] ??
        _ServiceBrand(
          emoji: widget.emoji,
          brandColor: const Color(0xFF6C47FF),
        );

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedBuilder(
        animation: _float,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, _float.value),
          child: Transform.scale(
            scale: _pressed ? 0.92 : 1.0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: widget.isSelected
                    ? const LinearGradient(
                        colors: [purple, teal],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.08),
                          Colors.white.withValues(alpha: 0.02),
                        ],
                      ),
                border: Border.all(
                  color: widget.isSelected
                      ? Colors.transparent
                      : Colors.white.withValues(alpha: 0.1),
                  width: 1.5,
                ),
                boxShadow: widget.isSelected
                    ? [
                        BoxShadow(
                          color: purple.withValues(alpha: 0.5),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                        BoxShadow(
                          color: teal.withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                        BoxShadow(
                          color: brand.brandColor.withValues(alpha: 0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildServiceIcon(brand, widget.isSelected),
                  const SizedBox(height: 5),
                  Text(
                    widget.name,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: widget.isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.75),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated gradient "+" button shown in the Reminders app bar.
class _AnimatedAddReminderButton extends StatefulWidget {
  final VoidCallback onTap;
  const _AnimatedAddReminderButton({required this.onTap});
  @override
  State<_AnimatedAddReminderButton> createState() =>
      _AnimatedAddReminderButtonState();
}

class _AnimatedAddReminderButtonState
    extends State<_AnimatedAddReminderButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _glow;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _glow = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFF6C47FF);
    const teal = Color(0xFF00D4AA);
    return Tooltip(
      message: 'Add Reminder',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => Transform.scale(
            scale: _pressed ? 0.9 : _scale.value,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [purple, teal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: purple.withValues(alpha: _glow.value),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: teal.withValues(alpha: _glow.value * 0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
