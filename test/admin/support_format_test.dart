import 'package:flutter_test/flutter_test.dart';
import 'package:forge_support/forge_support.dart';
import 'package:get_workout/admin/support/presentation/support_format.dart';

const _thread = SupportThread(
  path: 'users/u1/feedback/a',
  uid: 'u1',
  email: 'p@example.com',
  message: 'Hi',
  source: 'profile',
  appVersion: '1.0.0+12',
  platform: 'ios',
  osVersion: '18.1',
  deviceModel: 'iPhone 15',
  locale: 'en-GB',
  createdAt: null,
  status: ThreadStatus.unreplied,
  lastReplyAt: null,
);

void main() {
  group('format', () {
    final now = DateTime(2026, 11, 21, 12);

    test('a thread\'s time in its row', () {
      expect(threadTimeLabel(null, now), 'Pending');
      expect(
        threadTimeLabel(DateTime(2026, 11, 21, 11, 59, 30), now),
        'Just now',
      );
      expect(threadTimeLabel(DateTime(2026, 11, 21, 11, 15), now), '45m ago');
      expect(threadTimeLabel(DateTime(2026, 11, 21, 9, 30), now), '2h ago');
      expect(threadTimeLabel(DateTime(2026, 11, 20, 18), now), 'Yesterday');
      expect(threadTimeLabel(DateTime(2026, 11, 18), now), 'Nov 18');
      expect(threadTimeLabel(DateTime(2025, 11, 18), now), 'Nov 18, 2025');
    });

    test('what the app sent along', () {
      expect(
        threadDetailsLabel(_thread),
        'From Profile · App 1.0.0 (12) · iOS 18.1 · iPhone 15 · en-GB · user ',
      );
    });
  });
}
