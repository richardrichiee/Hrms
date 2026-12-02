import '../../../notifications/data/services/inbox_service.dart';

class NotificationService {
  final _inboxService = InboxService();

  Future<int> fetchNotificationCount() async {
    try {
      final directCount = await _inboxService.fetchInboxCount();
      if (directCount != null) {
        return directCount;
      }

      // Fallback: sum counts across all Inbox categories returned by server
      final list = await _inboxService.fetchInboxSummary();
      int total = 0;
      for (final cat in list) {
        final cnt = int.tryParse(cat['Cnt']?.toString() ?? '0') ?? 0;
        total += cnt;
      }
      return total;
    } catch (e) {
      return 0;
    }
  }
}
