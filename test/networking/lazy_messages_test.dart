import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/chat_message.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/conversation_bloc.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/conversation_messages.dart';

class _Network implements NetworkingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('chat builds the latest viewport lazily and keeps new messages at the bottom', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final messages = List.generate(
      200,
      (i) => ChatMessage(
        messageId: '$i',
        senderAccountId: 'owner',
        senderCompanyId: 'company',
        content: 'Message $i',
        sentAt: DateTime(2026, 11, 19),
      ),
    );
    Widget view() => BlocProvider(
      create: (_) => ConversationBloc(_Network(), 'company', 'connection'),
      child: MaterialApp(
        home: Scaffold(
          body: ConversationMessages(
            state: ConversationState(messages: List.of(messages), loading: false),
            live: false,
            ownCompanyId: 'company',
            scroll: scroll,
            onLoadOlder: () async {},
            onImageLoaded: () {},
          ),
        ),
      ),
    );
    await tester.pumpWidget(view());
    expect(find.text('Message 199'), findsOneWidget);
    expect(find.text('Message 0'), findsNothing);
    expect(scroll.offset, 0);
    messages.add(
      ChatMessage(
        messageId: '200',
        senderAccountId: 'owner',
        senderCompanyId: 'company',
        content: 'Message 200',
        sentAt: DateTime(2026, 11, 19),
      ),
    );
    await tester.pumpWidget(view());
    await tester.pump();
    expect(find.text('Message 200'), findsOneWidget);
    expect(scroll.offset, 0);
  });
}
