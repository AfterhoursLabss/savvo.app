import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/strings.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/home/home_screen.dart';
import 'package:savvo/features/recap/recaps_screen.dart';
import 'package:savvo/features/share/share_bridge.dart';
import 'package:savvo/features/share/share_card.dart';
import 'package:savvo/features/share/share_screen.dart';
import 'package:savvo/features/tour/progress.dart';
import 'package:savvo/widgets/flat_pen.dart';
import 'package:savvo/widgets/pressable.dart';
import 'package:savvo/widgets/savvo_button.dart';

import '../../helpers.dart';

/// A 1 × 1 picture.
final _dot = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

class _FakeBridge extends ShareBridge {
  _FakeBridge(this.apps);

  final List<String> apps;
  final sent = <(String app, String text)>[];
  final saved = <String>[];

  @override
  Future<({List<ShareTarget> targets, bool canSave})> options() async => (
    targets: [for (final a in apps) ShareTarget(id: a, label: a, icon: _dot)],
    canSave: true,
  );

  @override
  Future<bool> send(
    ShareTarget target, {
    required Uint8List png,
    required String name,
    required String text,
  }) async {
    sent.add((target.id, text));
    return true;
  }

  @override
  Future<bool> save({required Uint8List png, required String name}) async {
    saved.add(name);
    return true;
  }
}

class _Card extends ShareCard {
  const _Card();

  /// Whether each picture made had amounts on it.
  static final made = <bool>[];

  @override
  String get fileName => 'savvo-test';
  @override
  String get kind => 'week';
  @override
  bool get hasAmounts => true;
  @override
  String get message => 'My week.';
  @override
  CardFooterColors get footer =>
      (background: const Color(0xFF000000), accent: const Color(0xFFFFFFFF));
  @override
  String describe({required bool amounts}) => amounts ? 'With amounts' : 'Card';
  @override
  void paint(FlatPen pen, {required bool amounts}) {}

  @override
  Future<Uint8List> toPng({required bool amounts}) async {
    made.add(amounts);
    return _dot;
  }
}

void main() {
  Future<_FakeBridge> pump(WidgetTester tester, List<String> apps) async {
    _Card.made.clear();
    tester.view
      ..physicalSize = const Size(780, 1688)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final bridge = _FakeBridge(apps);
    final stores = await makeStores();
    await tester.pumpWidget(
      wrapApp(
        stores,
        ShareScreen(card: const _Card(), title: 'Week 51', bridge: bridge),
      ),
    );
    await tester.pumpAndSettle();
    return bridge;
  }

  testWidgets('goes straight to an app, amounts off, with the link', (
    tester,
  ) async {
    final bridge = await pump(tester, ['whatsapp', 'x']);
    await tester.tap(find.text('whatsapp'));
    await tester.pumpAndSettle();
    expect(bridge.sent.single.$1, 'whatsapp');
    expect(bridge.sent.single.$2, contains(AppStrings.playUrl));
    expect(_Card.made, [false]);
    expect(find.textContaining('copied'), findsNothing);
  });

  testWidgets('shares amounts only once they are switched on', (tester) async {
    final bridge = await pump(tester, []);
    ShareCardView shown() => tester.widget(find.byType(ShareCardView));
    expect(shown().amounts, isFalse);
    await tester.tap(find.text('Show amounts'));
    await tester.pumpAndSettle();
    expect(shown().amounts, isTrue);
    await tester.tap(find.bySemanticsLabel('Save image'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_Card.made, [true]);
    expect(bridge.saved, ['savvo-test']);
    expect(find.text('Saved to your pictures'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('the card is centred, and saving sits next to Share', (
    tester,
  ) async {
    await pump(tester, ['whatsapp']);
    final card = tester.getRect(find.byType(ShareCardView));
    expect(card.center.dx, 195);
    expect(card.width / card.height, closeTo(9 / 16, 0.001));
    final share = tester.getRect(find.byType(SavvoButton));
    final save = tester.getRect(
      find.ancestor(
        of: find.byIcon(CupertinoIcons.arrow_down_to_line),
        matching: find.byType(Pressable),
      ),
    );
    expect(save.size, const Size.square(SavvoButton.height));
    expect(save.center.dy, share.center.dy);
    expect(save.left, greaterThan(share.right));
  });

  testWidgets('the first share of a day earns XP, saving earns none', (
    tester,
  ) async {
    await pump(tester, ['whatsapp']);
    await tester.tap(find.bySemanticsLabel('Save image'));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(find.text('Share · +20 XP'), findsOneWidget);

    int xp() => Progress.of(tester.element(find.byType(ShareScreen))).xp;
    final before = xp();
    await tester.tap(find.text('whatsapp'));
    await tester.pumpAndSettle();
    expect(xp(), before + 20);
    expect(find.text('Share'), findsOneWidget);
    // Said when they're back, not behind WhatsApp.
    expect(find.text('+20 XP for sharing'), findsNothing);
    void go(AppLifecycleState s) =>
        tester.binding.handleAppLifecycleStateChanged(s);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('+20 XP for sharing'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    await tester.tap(find.text('whatsapp'));
    await tester.pumpAndSettle();
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('+20 XP for sharing'), findsNothing);
  });

  testWidgets('copies the text for apps that drop it', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    final bridge = await pump(tester, ['instagram', 'facebook']);
    expect(find.textContaining('For instagram and facebook'), findsOneWidget);
    await tester.tap(find.text('instagram'));
    await tester.pumpAndSettle();
    expect(bridge.sent.single.$1, 'instagram');
    expect(copied, const _Card().caption);
  });

  group('recaps', () {
    // Friday 20 November 2026 is "now": last week is week 46.
    final list = [
      for (var i = 0; i < 40; i++)
        Transaction(
          id: '$i',
          amountPaise: 12000 + i * 100,
          payee: 'Swiggy',
          category: Category.food,
          date: DateTime(2026, 10, 12 + i, 9),
        ),
    ];

    testWidgets('Insights lists them and opens one to share', (tester) async {
      final stores = await makeStores(transactions: list);
      await tester.pumpWidget(wrapApp(stores, const RecapsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Week 46'), findsOneWidget);
      expect(find.textContaining('comes out on Monday'), findsOneWidget);
      await tester.tap(find.text('Months'));
      await tester.pumpAndSettle();
      expect(find.text('October'), findsOneWidget);
      expect(find.text('This month’s comes out on 1 Dec.'), findsOneWidget);
      await tester.tap(find.text('October'));
      await tester.pumpAndSettle();
      expect(find.byType(ShareScreen), findsOneWidget);
      expect(stores.settings.seenRecaps, {'month-2026-10-1'});
    });

    testWidgets('Home mentions a new one until it is opened', (tester) async {
      final stores = await makeStores(
        transactions: list,
        now: DateTime(2026, 11, 17, 9),
      );
      await tester.pumpWidget(wrapApp(stores, const HomeScreen()));
      await tester.pumpAndSettle();
      final line = find.text('Your week 46 recap is ready');
      await tester.scrollUntilVisible(line, 120);
      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(find.byType(ShareScreen), findsOneWidget);
      await tester.tap(find.byType(CupertinoNavigationBarBackButton));
      await tester.pumpAndSettle();
      expect(line, findsNothing);
    });
  });
}
