enum GhostRisk { low, medium, high, financial }

enum GhostFinish { phone, user }

class GhostCapability {
  final String tool;
  final String title;
  final GhostRisk risk;
  final GhostFinish finish;
  final String handover;

  const GhostCapability({
    required this.tool,
    required this.title,
    required this.risk,
    this.finish = GhostFinish.phone,
    this.handover = '',
  });
}

class GhostCapabilities {
  GhostCapabilities._();

  static const List<GhostCapability> _items = [
    GhostCapability(tool: 'open_app', title: 'Open an app', risk: GhostRisk.low),
    GhostCapability(tool: 'set_alarm', title: 'Set an alarm', risk: GhostRisk.low),
    GhostCapability(tool: 'set_timer', title: 'Start a timer', risk: GhostRisk.low),
    GhostCapability(tool: 'reminder_set', title: 'Set a reminder', risk: GhostRisk.low),
    GhostCapability(tool: 'reminders_list', title: 'List reminders', risk: GhostRisk.low),
    GhostCapability(tool: 'reminder_cancel', title: 'Cancel a reminder', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review and cancel the reminder yourself.'),
    GhostCapability(tool: 'play_video', title: 'Play a video', risk: GhostRisk.low),
    GhostCapability(tool: 'play_song', title: 'Play a song', risk: GhostRisk.low),
    GhostCapability(tool: 'media_control', title: 'Control music', risk: GhostRisk.low),
    GhostCapability(tool: 'device_control', title: 'Phone controls', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review and change the phone setting yourself.'),
    GhostCapability(tool: 'get_current_datetime', title: 'Check time', risk: GhostRisk.low),
    GhostCapability(tool: 'get_weather', title: 'Check weather', risk: GhostRisk.low),
    GhostCapability(tool: 'open_web_search', title: 'Search web', risk: GhostRisk.low),
    GhostCapability(tool: 'ui_read', title: 'Read screen', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review the screen information yourself.'),
    GhostCapability(tool: 'notifications_check', title: 'Check notifications', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review your notifications yourself.'),
    GhostCapability(tool: 'watch_messages', title: 'Watch messages', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review your messages yourself.'),
    GhostCapability(tool: 'reply_prepare', title: 'Prepare a reply', risk: GhostRisk.low),
    GhostCapability(tool: 'reply_send', title: 'Send a reply', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review and send it yourself.'),
    GhostCapability(tool: 'remember', title: 'Remember a note', risk: GhostRisk.medium),
    GhostCapability(tool: 'recall', title: 'Recall a note', risk: GhostRisk.low),
    GhostCapability(tool: 'forget', title: 'Forget a note', risk: GhostRisk.medium),
    GhostCapability(tool: 'routine_save', title: 'Save a routine', risk: GhostRisk.medium),
    GhostCapability(tool: 'routine_run', title: 'Run a routine', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review and start the routine yourself.'),
    GhostCapability(tool: 'calendar_list', title: 'Check calendar', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review your calendar yourself.'),
    GhostCapability(tool: 'calendar_add', title: 'Add calendar event', risk: GhostRisk.medium, finish: GhostFinish.user, handover: 'Review and save it yourself.'),
    GhostCapability(tool: 'calendar_change', title: 'Change calendar event', risk: GhostRisk.medium, finish: GhostFinish.user, handover: 'Review and save the change yourself.'),
    GhostCapability(tool: 'ui_click', title: 'Tap screen', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review and tap the screen yourself.'),
    GhostCapability(tool: 'ui_tap_seen', title: 'Tap visible item', risk: GhostRisk.medium),
    GhostCapability(tool: 'ui_type', title: 'Type on screen', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review and type the text yourself.'),
    GhostCapability(tool: 'ui_scroll', title: 'Scroll screen', risk: GhostRisk.low),
    GhostCapability(tool: 'ui_key', title: 'Press a key', risk: GhostRisk.low),
    GhostCapability(tool: 'hand_to_user', title: 'Hand over to user', risk: GhostRisk.low),
    GhostCapability(tool: 'call_contact', title: 'Call contact', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review the contact and tap Call yourself.'),
    GhostCapability(tool: 'whatsapp_send', title: 'Send WhatsApp message', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review and tap Send yourself.'),
    GhostCapability(tool: 'email_compose', title: 'Compose email', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review and tap Send yourself.'),
    GhostCapability(tool: 'sms_send', title: 'Send SMS', risk: GhostRisk.high, finish: GhostFinish.user, handover: 'Review and tap Send yourself.'),
    GhostCapability(tool: 'book_tickets', title: 'Book tickets', risk: GhostRisk.financial, finish: GhostFinish.user, handover: 'Review the booking and complete payment yourself.'),
  ];

  static final Map<String, GhostCapability> _byTool = {
    for (final item in _items) item.tool: item,
  };

  static GhostCapability? of(String tool) => _byTool[tool];

  static Set<String> get tools => Set.unmodifiable(_byTool.keys);

  static List<GhostCapability> get all => List.unmodifiable(_items);
}
