import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hallo_leute/data/progress.dart';
import 'package:hallo_leute/data/vocabulary.dart';
import 'package:hallo_leute/features/lesson/lesson_screen.dart';
import 'package:hallo_leute/theme/app_theme.dart';

/// Lessons are vertical "reels": one word per screen, tap to reveal,
/// "Got it" / "Again" answer and move on, swipe up to skip.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Vocabulary.load);

  Future<void> settle(WidgetTester tester, [int ms = 800]) async {
    await tester.pump();
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<LearningProgress> open(
    WidgetTester tester,
    List<GermanWord> words, {
    bool review = false,
  }) async {
    tester.view.physicalSize = const Size(400 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final progress = LearningProgress();
    await tester.pumpWidget(
      ProgressScope(
        progress: progress,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: LessonScreen(words: words, review: review),
        ),
      ),
    );
    await settle(tester);
    return progress;
  }

  Future<void> swipeUp(WidgetTester tester) async {
    await tester.fling(
      find.byKey(const ValueKey('flashcard')),
      const Offset(0, -500),
      1500,
    );
    // Taps are ignored while the page is still moving: let it settle.
    await settle(tester, 2000);
  }

  /// The German word on the reel that is on screen now.
  String current(WidgetTester tester) {
    final page = tester.widget<PageView>(find.byType(PageView));
    final i = page.controller!.page!.round();
    final dynamic reel = tester.widget(find.byKey(ValueKey('reel-$i')));
    return reel.word.word as String;
  }

  testWidgets('a lesson is a vertical reel: tap to reveal, buttons answer '
      'and move to the next word', (tester) async {
    final words = vocabulary.take(2).toList();
    final progress = await open(tester, words);

    expect(find.byType(PageView), findsOneWidget);
    expect(
      tester.widget<PageView>(find.byType(PageView)).scrollDirection,
      Axis.vertical,
    );
    expect(find.text(words[0].word), findsWidgets);
    expect(find.text(words[0].meaning), findsNothing);
    expect(find.text('Swipe up for the next word'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('flashcard')));
    await settle(tester);
    expect(find.text(words[0].meaning), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await settle(tester);
    expect(progress.totalLearned, 1);
    expect(current(tester), words[1].word);
    expect(find.text('1/2'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await settle(tester);
    expect(find.text('Super gemacht!'), findsOneWidget);
    expect(progress.totalLearned, 2);
  });

  testWidgets('"Again" records a miss and brings the word back later', (
    tester,
  ) async {
    final words = vocabulary.take(3).toList();
    final progress = await open(tester, words);

    await tester.tap(find.text('Again'));
    await settle(tester);
    expect(progress.totalLearned, 0);
    expect(current(tester), words[1].word);

    await tester.tap(find.text('Got it'));
    await settle(tester);
    await tester.tap(find.text('Got it'));
    await settle(tester);
    // The missed word comes back before the lesson ends.
    expect(current(tester), words[0].word);
    expect(find.text('Super gemacht!'), findsNothing);

    await tester.tap(find.text('Got it'));
    await settle(tester);
    expect(find.text('Super gemacht!'), findsOneWidget);
    expect(progress.isLearned(words[0]), isTrue);
  });

  testWidgets('swiping up skips a word without answering; it comes back '
      'at the end', (tester) async {
    final words = vocabulary.take(2).toList();
    final progress = await open(tester, words);

    await swipeUp(tester);
    expect(current(tester), words[1].word);
    expect(progress.totalLearned, 0);
    expect(progress.isLearned(words[0]), isFalse);

    await tester.tap(find.text('Got it'));
    await settle(tester);
    expect(current(tester), words[0].word);

    await tester.tap(find.text('Got it'));
    await settle(tester);
    expect(find.text('Super gemacht!'), findsOneWidget);
  });

  testWidgets('swiping back down shows an answered reel as done', (
    tester,
  ) async {
    final words = vocabulary.take(2).toList();
    await open(tester, words);

    await tester.tap(find.text('Got it'));
    await settle(tester);
    await tester.fling(
      find.byKey(const ValueKey('flashcard')),
      const Offset(0, 500),
      1500,
    );
    await settle(tester, 2000);

    expect(current(tester), words[0].word);
    expect(find.text('Known'), findsOneWidget);
    expect(find.text('Got it'), findsNothing);
  });

  testWidgets('review keeps the swipeable card stack', (tester) async {
    final words = vocabulary.take(1).toList();
    final progress = await open(tester, words, review: true);

    expect(find.byType(PageView), findsNothing);
    await tester.drag(
      find.byKey(const ValueKey('flashcard')),
      const Offset(300, 0),
    );
    await settle(tester);
    expect(find.text('Super gemacht!'), findsOneWidget);
    expect(progress.totalLearned, 1);
  });
}
