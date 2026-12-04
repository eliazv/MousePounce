import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:slapcards/game.dart';
import 'package:slapcards/match_controller.dart';

Game fixture(List<PlayingCard> a,List<PlayingCard> b,{GameRules? rules}) {
  final g=Game(rules:rules);
  g.playerCards=[a,b];
  return g;
}
PlayingCard c(Rank r,[Suit s=Suit.clubs])=>PlayingCard(r,s);
void main(){
  testWidgets('pause freezes reveal and resumes once',(tester)async{
    final m=MatchController(local:true,initialGame:fixture(
      [c(Rank.two),c(Rank.four)],[c(Rank.three),c(Rank.five)]));
    m.start();m.play(0);
    expect(m.phase,MatchPhase.revealing);
    m.pause();
    await tester.pump(const Duration(seconds:3));
    expect(m.phase,MatchPhase.revealing);
    expect(m.game.pileCards.length,1);
    m.resume();await tester.pump(const Duration(milliseconds:200));
    expect(m.phase,MatchPhase.ready);
    expect(m.game.currentPlayerIndex,1);
    m.dispose();
  });
  testWidgets('only first valid slap collects pile',(tester)async{
    final m=MatchController(local:true,initialGame:fixture(
      [c(Rank.seven),c(Rank.four)],[c(Rank.seven,Suit.hearts),c(Rank.five)]));
    m.start();m.play(0);await tester.pump(const Duration(milliseconds:180));
    m.play(1);await tester.pump(const Duration(milliseconds:180));
    expect(m.phase,MatchPhase.reacting);
    m.slap(0);m.slap(1);
    expect(m.correct,[1,0]);
    await tester.pump(const Duration(milliseconds:260));
    expect(m.game.playerCards[0].length,3);
    expect(m.total,4);m.dispose();
  });
  testWidgets('CPU cannot slap while penalized',(tester)async{
    final rules=GameRules()..badSlapPenalty=BadSlapPenaltyType.slap_timeout;
    final g=fixture([c(Rank.seven),c(Rank.four)],[c(Rank.seven,Suit.hearts),c(Rank.five)],rules:rules);
    g.setSlapTimeoutCardsForPlayer(5,1);
    final m=MatchController(initialGame:g,difficulty:Difficulty.hard,random:Random(1));
    m.start();m.play(0);await tester.pump(const Duration(milliseconds:180));
    await tester.pump(const Duration(milliseconds:320));
    await tester.pump(const Duration(milliseconds:180));
    expect(m.phase,MatchPhase.reacting);
    await tester.pump(const Duration(milliseconds:600));
    expect(m.correct[1],0);
    m.slap(0);await tester.pump(const Duration(milliseconds:260));
    expect(m.correct[0],1);m.dispose();
  });
  testWidgets('dispose cancels pending CPU action',(tester)async{
    final m=MatchController();
    m.start();m.play(0);m.dispose();
    await tester.pump(const Duration(seconds:5));
    expect(m.game.pileCards.length,1);
  });
  test('quick deck has 26 unique cards',(){
    final m=MatchController(deckSize:26,random:Random(17));
    expect(m.total,26);
    expect(m.game.playerCards.expand((h)=>h).map((c)=>c.asciiString()).toSet().length,26);
    m.dispose();
  });
}
