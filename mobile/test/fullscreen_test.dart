// SPDX-License-Identifier: GPL-3.0-or-later
// Screen view in full screen: the picture quality stays, and the controls can
// be hidden and shown.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pairdesk/agent_connection.dart';
import 'package:pairdesk/files/native_files.dart';
import 'package:pairdesk/files/share_inbox.dart';
import 'package:pairdesk/screens/control_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screen_test.dart' show FakeScreenConnection;

class _Conn extends FakeScreenConnection {
  @override
  ConnectionStatus get status => ConnectionStatus.connected;
  @override
  String? get agentOs => 'windows';
  @override
  String? get agentName => 'Test-PC';
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<_Conn> openScreenTab(WidgetTester tester) async {
    tester.view.physicalSize = const Size(2400, 1200); // landscape
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );
    final conn = _Conn();
    await tester.pumpWidget(
      MaterialApp(
        home: ControlScreen(
          connection: conn,
          laptopKey: 'k',
          inbox: ShareInbox(take: () async => const SharedItems()),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Screen'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 100));
    return conn;
  }

  testWidgets('full screen keeps the quality that was chosen', (tester) async {
    final conn = await openScreenTab(tester);
    await tester.tap(find.text('High'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(conn.calls.where((c) => c.startsWith('start')).last, 'start high');

    // In to full screen and back out again: no restart at another quality.
    final before = conn.calls.where((c) => c.startsWith('start')).length;
    await tester.tap(find.byIcon(Icons.fullscreen_rounded));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byIcon(Icons.fullscreen_exit_rounded));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 100));
    final starts = conn.calls.where((c) => c.startsWith('start')).toList();
    expect(starts.skip(before).where((c) => c != 'start high'), isEmpty, reason: 'only high');
    expect(starts.length, before, reason: 'the stream was not restarted');
  });

  testWidgets('full screen: the controls hide and show again', (tester) async {
    await openScreenTab(tester);
    await tester.tap(find.byIcon(Icons.fullscreen_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.fullscreen_exit_rounded), findsOneWidget);

    await tester.tap(find.byTooltip('Hide controls'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.fullscreen_exit_rounded), findsNothing);

    await tester.tap(find.byTooltip('Show controls'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.fullscreen_exit_rounded), findsOneWidget);
  });
}
