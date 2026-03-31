import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:az_rest_guide/src/data/support_ticket_store.dart';
import 'package:az_rest_guide/src/models/support_ticket.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('support tickets are persisted and loaded back', () async {
    final store = SupportTicketStore.instance;
    final ticket = SupportTicket(
      id: 'ticket_1',
      orderId: 'order_1',
      restaurantId: 'restaurant_1',
      orderTitle: 'Food order',
      type: 'help',
      message: 'Need support',
      status: 'open',
      createdAt: DateTime.parse('2026-03-25T10:00:00Z'),
    );

    await store.add(ticket);
    final loaded = await store.load();

    expect(loaded, hasLength(1));
    expect(loaded.first.id, 'ticket_1');
    expect(loaded.first.orderId, 'order_1');
    expect(loaded.first.restaurantId, 'restaurant_1');
    expect(loaded.first.message, 'Need support');
  });
}
