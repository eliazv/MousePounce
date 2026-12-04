import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'game.dart';

enum Difficulty { easy, normal, hard }
enum MatchPhase { ready, revealing, reacting, collecting, penalty, ended }
enum MatchEvent { none, card, slap, wrong, challenge, win }
enum CatMood { idle, alert, happy, upset }

/// One scheduler owns all match transitions. The view never settles a pile.
class MatchController extends ChangeNotifier {
  MatchController({Random? random, GameRules? rules, this.local = false,
    this.difficulty = Difficulty.normal, this.deckSize = 52,
    Game? initialGame})
      : random = random ?? Random(),
        game = initialGame ?? Game(rules: rules, rng: random == null ? Random() : Random(random.nextInt(1<<31))) {
    if (initialGame == null && deckSize == 26) _dealShortGame();
  }

  final Random random;
  final Game game;
  final bool local;
  final Difficulty difficulty;
  final int deckSize;
  MatchPhase phase = MatchPhase.ready;
  MatchEvent event = MatchEvent.none;
  CatMood mood = CatMood.idle;
  int eventId = 0;
  int revision = 0;
  int? awardedPlayer;
  int awardedCards = 0;
  int? lastActor;
  SlapReason? reason;
  BadSlapPenaltyType? lastPenalty;
  bool penaltyApplied = false;
  final correct = [0, 0];
  final wrong = [0, 0];
  final bestMs = <int?>[null, null];
  bool paused = false;
  bool _disposed = false;
  int _generation = 0;
  final _penaltyRevisions = [-1, -1];
  Timer? _timer;
  VoidCallback? _pending;
  Duration _remaining = Duration.zero;
  final Stopwatch _timerClock = Stopwatch();
  final Stopwatch _reactionClock = Stopwatch();
  final Stopwatch elapsed = Stopwatch();

  int? get winner => game.gameWinner();
  int get total => game.playerCards.fold<int>(game.pileCards.length,
      (sum, hand) => sum + hand.length);
  bool get isEnded => phase == MatchPhase.ended;
  bool canPlay(int player) => !paused && phase == MatchPhase.ready &&
      (local || player == 0) && game.canPlayCard(player);
  bool canSlap(int player) => !paused && !isEnded &&
      player >= 0 && player < game.numPlayers &&
      (local || player == 0) &&
      (phase == MatchPhase.ready || phase == MatchPhase.reacting) &&
      game.pileCards.length > game.numPenaltyCardsInPile &&
      game.isPlayerAllowedToSlap(player);
  void start() { if (!paused && !isEnded && !_disposed && !elapsed.isRunning) { elapsed.start(); _schedulePlay(); } }
  void _dealShortGame() {
    final deck = [...standardDeckCards]..shuffle(random);
    final short = deck.take(26).toList();
    game.playerCards = [short.sublist(0, 13), short.sublist(13)];
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
    _pending = null;
    _timerClock.stop();
    _timerClock.reset();
    _remaining = Duration.zero;
    _generation++;
  }
  void _later(Duration delay, VoidCallback action) {
    _cancel();
    _pending = action;
    _remaining = delay;
    if (!paused) _arm();
  }
  void _arm() {
    final token = _generation;
    _timerClock..reset()..start();
    _timer = Timer(_remaining, () {
      if (_disposed || paused || token != _generation) return;
      final action = _pending;
      _cancel();
      action?.call();
    });
  }
  void _emit(MatchEvent next) {
    event = next;
    eventId++;
    if (!_disposed) notifyListeners();
  }

  void pause() {
    if (paused || isEnded || _disposed) return;
    paused = true;
    if (_pending != null) {
      final left = _remaining - _timerClock.elapsed;
      _remaining = left.isNegative ? Duration.zero : left;
      _timer?.cancel();
      _timer = null;
      _generation++;
      _timerClock.stop();
    }
    _reactionClock.stop();
    elapsed.stop();
    notifyListeners();
  }
  void resume() {
    if (!paused || _disposed || isEnded) return;
    paused = false;
    elapsed.start();
    if (phase == MatchPhase.reacting || phase == MatchPhase.ready) {
      _reactionClock.start();
    }
    if (_pending != null) {
      _arm();
    } else {
      _schedulePlay();
    }
    notifyListeners();
  }

  void _schedulePlay() {
    if (_disposed || paused || phase != MatchPhase.ready) return;
    if (game.gameWinner() != null) { _end(); return; }
    if (game.challengeChanceWinner != null) {
      _collect(game.challengeChanceWinner!, MatchEvent.challenge);
      return;
    }
    if (!local && game.currentPlayerIndex == 1) {
      _later(const Duration(milliseconds: 320), () => _play(1));
    }
  }

  void play(int player) {
    if (canPlay(player)) _play(player);
  }
  void _play(int player) {
    if (_disposed || paused || phase != MatchPhase.ready ||
        !game.canPlayCard(player)) return;
    _cancel();
    game.playCard();
    revision++;
    lastActor = player;
    phase = MatchPhase.revealing;
    reason = null;
    mood = CatMood.alert;
    _reactionClock..stop()..reset();
    _emit(MatchEvent.card);
    // Fixed logical reveal boundary; reduced motion uses the same boundary.
    _later(const Duration(milliseconds: 180), _reveal);
  }

  void _reveal() {
    _reactionClock..reset()..start();
    final valid = game.canSlapPile();
    final challenge = game.challengeChanceWinner;
    if (valid || challenge != null) {
      phase = MatchPhase.reacting;
      notifyListeners();
      final cpuCanSlap = !local && valid && game.isPlayerAllowedToSlap(1);
      final chance = switch (difficulty) {
        Difficulty.easy => .70, Difficulty.normal => .90, Difficulty.hard => 1.0,
      };
      if (cpuCanSlap && random.nextDouble() < chance) {
        final delay = switch (difficulty) {
          Difficulty.easy => 700 + random.nextInt(601),
          Difficulty.normal => 400 + random.nextInt(451),
          Difficulty.hard => 250 + random.nextInt(301),
        };
        _later(Duration(milliseconds: delay), () {
          if (game.canSlapPile() && game.isPlayerAllowedToSlap(1)) {
            _acceptSlap(1);
          } else {
            _closeWindow();
          }
        });
      } else {
        _later(Duration(milliseconds: valid ? 1400 : 650), _closeWindow);
      }
    } else {
      _ready();
    }
  }
  void _closeWindow() {
    final challenge = game.challengeChanceWinner;
    if (challenge != null) {
      _collect(challenge, MatchEvent.challenge);
    } else {
      _ready();
    }
  }
  void _ready() {
    phase = MatchPhase.ready;
    if (event == MatchEvent.card) mood = CatMood.idle;
    notifyListeners();
    _schedulePlay();
  }

  void slap(int player) {
    if (!canSlap(player)) return;
    if (game.canSlapPile()) {
      _acceptSlap(player);
    } else {
      _reject(player);
    }
  }
  void _acceptSlap(int player) {
    if (paused || !game.canSlapPile() || !game.isPlayerAllowedToSlap(player)) return;
    reason = game.slapReason();
    correct[player]++;
    final ms = _reactionClock.elapsedMilliseconds;
    // Ignore implausible zero/anticipatory taps in records, not in gameplay.
    if (ms >= 80 && (bestMs[player] == null || ms < bestMs[player]!)) bestMs[player] = ms;
    _collect(player, MatchEvent.slap);
  }
  void _reject(int player) {
    _cancel();
    lastActor = player;
    reason = null;
    wrong[player]++;
    lastPenalty = game.rules.badSlapPenalty;
    penaltyApplied = false;
    switch (lastPenalty!) {
      case BadSlapPenaltyType.penalty_card:
        // At most one lost card per player and pile revision.
        if (_penaltyRevisions[player] != revision) {
          penaltyApplied = game.addPenaltyCard(player) != null;
          _penaltyRevisions[player] = revision;
        }
        break;
      case BadSlapPenaltyType.slap_timeout:
        game.setSlapTimeoutCardsForPlayer(5, player);
        penaltyApplied = true;
        break;
      case BadSlapPenaltyType.opponent_wins_pile:
        penaltyApplied = true;
        break;
      case BadSlapPenaltyType.none:
        break;
    }
    phase = MatchPhase.penalty;
    mood = player == 0 ? CatMood.happy : CatMood.upset;
    _emit(MatchEvent.wrong);
    _later(const Duration(milliseconds: 420), () {
      if (lastPenalty == BadSlapPenaltyType.opponent_wins_pile) {
        _collect(1 - player, MatchEvent.challenge);
      } else {
        _closeWindow();
      }
    });
  }
  void _collect(int player, MatchEvent why) {
    if (_disposed || paused || phase == MatchPhase.collecting || isEnded ||
        game.pileCards.isEmpty) return;
    _cancel();
    _reactionClock.stop();
    phase = MatchPhase.collecting;
    awardedPlayer = player;
    awardedCards = game.pileCards.length;
    mood = player == 1 ? CatMood.happy : CatMood.upset;
    _emit(why);
    _later(const Duration(milliseconds: 260), () {
      game.movePileToPlayer(player);
      revision++;
      if (game.gameWinner() != null) {
        _end();
      } else {
        _ready();
      }
    });
  }
  void _end() {
    _cancel();
    elapsed.stop();
    _reactionClock.stop();
    phase = MatchPhase.ended;
    mood = winner == 1 ? CatMood.happy : CatMood.upset;
    _emit(MatchEvent.win);
  }
  @override
  void dispose() {
    _disposed = true;
    _cancel();
    elapsed.stop();
    _reactionClock.stop();
    super.dispose();
  }
}
