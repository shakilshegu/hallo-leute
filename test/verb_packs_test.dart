import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hallo_leute/data/progress.dart';
import 'package:hallo_leute/data/vocabulary.dart';
import 'package:hallo_leute/features/lesson/widgets/flashcard.dart';
import 'package:hallo_leute/features/words/word_row.dart';
import 'package:hallo_leute/theme/app_theme.dart';

/// "Sich" verbs and verbs with prepositions: two verb packs whose words
/// carry their grammar ("sich (Akk)", "auf + Akk").
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Vocabulary.load);

  test('both verb packs load with usage, meaning and an example', () {
    expect(Topic.reflexive.wordCount, greaterThanOrEqualTo(100));
    expect(Topic.prepVerbs.wordCount, greaterThanOrEqualTo(100));
    for (final t in [Topic.reflexive, Topic.prepVerbs]) {
      for (final w in t.words) {
        expect(w.usage, isNotEmpty, reason: w.word);
        expect(w.meaning, isNotEmpty, reason: w.word);
        expect(w.hasExample, isTrue, reason: w.word);
        expect(w.pos, 'verb', reason: w.word);
      }
    }
  });

  test('every "sich" verb is in the reflexive pack; prepositions say '
      'their case', () {
    final reflexive = Topic.reflexive.words.map((w) => w.word).toSet();
    for (final w in Topic.prepVerbs.words) {
      expect(w.usage, matches(RegExp(r'\+ (Akk|Dat)$')), reason: w.word);
      if (w.word.startsWith('sich ')) {
        expect(reflexive, contains(w.word));
      }
    }
    final freuen = Topic.prepVerbs.words.firstWhere(
      (w) => w.word == 'sich freuen auf',
    );
    expect(freuen.usage, 'sich (Akk) · auf + Akk');
    expect(freuen.example, contains('freue mich auf'));
  });

  test('a verb in both packs shares one learning progress', () {
    final inReflexive = Topic.reflexive.words.firstWhere(
      (w) => w.word == 'sich kümmern um',
    );
    final inPrep = Topic.prepVerbs.words.firstWhere(
      (w) => w.word == 'sich kümmern um',
    );
    final p = LearningProgress();
    p.recordAnswer(inReflexive, knewIt: true);
    expect(p.isLearned(inPrep), isTrue);
    final all = vocabulary.where((w) => w.word == 'sich kümmern um');
    expect(all, hasLength(1));
  });

  test('verb packs are packs, not job packs, and stay out of the daily '
      'lesson', () {
    expect(Topic.jobPacks, [Topic.care, Topic.office]);
    expect(Topic.verbPacks, [Topic.reflexive, Topic.prepVerbs]);
    expect(Topic.reflexive.isPack, isTrue);
    final general = LearningProgress().nextNewWords(4000);
    expect(general.where((w) => w.usage.isNotEmpty), isEmpty);
  });

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      ProgressScope(
        progress: LearningProgress(),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: SizedBox(width: 380, height: 640, child: child)),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('the flashcard shows the usage on both sides', (tester) async {
    final w = Topic.prepVerbs.words.firstWhere((w) => w.word == 'warten auf');
    await pump(
      tester,
      Flashcard(word: w, flip: const AlwaysStoppedAnimation(0)),
    );
    expect(find.text('auf + Akk'), findsOneWidget);
    await pump(
      tester,
      Flashcard(word: w, flip: const AlwaysStoppedAnimation(1)),
    );
    expect(find.text('auf + Akk'), findsOneWidget);
    expect(find.text(w.meaning), findsOneWidget);
  });

  testWidgets('word lists show the usage under the verb', (tester) async {
    final w = Topic.reflexive.words.firstWhere((w) => w.word == 'sich beeilen');
    await pump(
      tester,
      WordRow(word: w, progress: null, open: false, onTap: () {}),
    );
    expect(find.text('sich (Akk)'), findsOneWidget);
  });
}
