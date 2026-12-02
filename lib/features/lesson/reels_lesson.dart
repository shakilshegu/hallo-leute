part of 'lesson_screen.dart';

/// One reel in the lesson. The same word can appear more than once: after
/// "Again", or when it was skipped by swiping up.
class _ReelItem {
  _ReelItem(this.word);

  final GermanWord word;

  /// Answer given on this reel; null while unanswered.
  bool? knewIt;

  /// Swiped past without answering (the word comes back at the end).
  bool skipped = false;

  bool get open => knewIt == null && !skipped;
}

/// New-word lessons as vertical reels.
class _ReelsLesson extends StatefulWidget {
  const _ReelsLesson({required this.words});

  final List<GermanWord> words;

  @override
  State<_ReelsLesson> createState() => _ReelsLessonState();
}

/// New-word lessons as vertical "reels": one word per screen, tap to see
/// the meaning, "Got it" / "Again" answer and scroll on, swipe up to skip.
/// The lesson ends when every word has had a "Got it".
class _ReelsLessonState extends State<_ReelsLesson>
    with WidgetsBindingObserver, StudyTimer {
  late final List<_ReelItem> _reels = [
    for (final w in widget.words) _ReelItem(w),
  ];
  final _known = <GermanWord>{};
  final _missed = <GermanWord>{};
  final _page = PageController();
  int _current = 0;
  bool _moving = false;

  int get _total => widget.words.length;
  bool get _done => _known.length >= _total;

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _answer(int index, bool knewIt) async {
    final item = _reels[index];
    if (!item.open || _moving) return;
    HapticFeedback.lightImpact();
    // Every answer is recorded: it schedules the word's next review.
    ProgressScope.of(context).recordAnswer(item.word, knewIt: knewIt);
    setState(() {
      item.knewIt = knewIt;
      if (knewIt) {
        _known.add(item.word);
      } else {
        _missed.add(item.word);
        // Bring it back after a couple of other words.
        _reels.insert(math.min(index + 3, _reels.length), _ReelItem(item.word));
      }
    });
    if (_done) return;
    await _goTo(index + 1);
  }

  Future<void> _goTo(int index) async {
    _moving = true;
    if (_reduceMotion) {
      _page.jumpToPage(index);
    } else {
      await _page.animateToPage(
        index,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
    _moving = false;
  }

  void _onPageChanged(int page) {
    final previous = _current;
    _current = page;
    if (page <= previous) return; // scrolling back up: just looking
    setState(() {
      // Reels swiped past without an answer come back at the end.
      for (var i = previous; i < page; i++) {
        final item = _reels[i];
        if (!item.open) continue;
        item.skipped = true;
        final comesBack = _reels
            .skip(page)
            .any((r) => r.open && r.word == item.word);
        if (!comesBack && !_known.contains(item.word)) {
          _reels.add(_ReelItem(item.word));
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: _done
                    ? _Summary(
                        key: const ValueKey('summary'),
                        learned: _known.length,
                        missed: _missed.length,
                        review: false,
                        onDone: () => Navigator.of(context).pop(),
                      )
                    : _session(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _session() {
    final progress = _total == 0 ? 0.0 : _known.length / _total;
    return Column(
      key: const ValueKey('session'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 24, 0),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Close lesson',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: AppColors.cream),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: LinearProgressIndicator(
                      value: v,
                      minHeight: 8,
                      color: AppColors.mustard,
                      backgroundColor: AppColors.cream.withValues(alpha: 0.08),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                '${_known.length}/$_total',
                style: AppText.body(
                  13,
                  weight: FontWeight.w800,
                  color: AppColors.creamMuted,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _page,
            scrollDirection: Axis.vertical,
            itemCount: _reels.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, i) {
              final item = _reels[i];
              return _Reel(
                key: ValueKey('reel-$i'),
                word: item.word,
                knewIt: item.knewIt,
                skipped: item.skipped,
                isLast: i == _reels.length - 1,
                onAnswer: (knewIt) => _answer(i, knewIt),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A full-height word reel: flashcard (tap to flip), then the answer
/// buttons or, once answered, what happened to it.
class _Reel extends StatefulWidget {
  const _Reel({
    super.key,
    required this.word,
    required this.knewIt,
    required this.skipped,
    required this.isLast,
    required this.onAnswer,
  });

  final GermanWord word;
  final bool? knewIt;
  final bool skipped;
  final bool isLast;
  final ValueChanged<bool> onAnswer;

  bool get open => knewIt == null && !skipped;

  @override
  State<_Reel> createState() => _ReelState();
}

class _ReelState extends State<_Reel> with SingleTickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    HapticFeedback.selectionClick();
    if (MediaQuery.disableAnimationsOf(context)) {
      _flip.value = _flip.value < 0.5 ? 1 : 0;
    } else if (_flip.value < 0.5) {
      _flip.forward();
    } else {
      _flip.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Very small screens (iPhone SE) keep the room for the card.
    final roomForHint = MediaQuery.sizeOf(context).height >= 640;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 10),
      child: Column(
        children: [
          Expanded(
            child: GestureDetector(
              key: const ValueKey('flashcard'),
              onTap: _toggleFlip,
              child: Semantics(
                button: true,
                label: 'Flashcard. Tap to flip.',
                child: Flashcard(word: widget.word, flip: _flip),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(height: 60, child: _bottom()),
          SizedBox(
            height: roomForHint ? 30 : 6,
            child: widget.isLast || !roomForHint
                ? null
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.keyboard_arrow_up_rounded,
                        size: 20,
                        color: AppColors.creamMuted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Swipe up for the next word',
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(13, color: AppColors.creamMuted),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _bottom() {
    if (widget.open) {
      return Row(
        children: [
          Expanded(
            child: _AnswerButton(
              label: 'Again',
              icon: Icons.replay_rounded,
              onTap: () => widget.onAnswer(false),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _AnswerButton(
              label: 'Got it',
              icon: Icons.check_rounded,
              primary: true,
              onTap: () => widget.onAnswer(true),
            ),
          ),
        ],
      );
    }
    final (icon, label, color) = switch (widget.knewIt) {
      true => (Icons.check_circle_rounded, 'Known', AppColors.mustard),
      false => (Icons.replay_rounded, 'Coming back soon', AppColors.creamMuted),
      null => (
        Icons.skip_next_rounded,
        'Skipped · comes back later',
        AppColors.creamMuted,
      ),
    };
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(15, weight: FontWeight.w800, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
