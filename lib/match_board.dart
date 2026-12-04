import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'arcade_theme.dart';
import 'game.dart';
import 'match_controller.dart';

class MatchBoard extends StatelessWidget {
  const MatchBoard({super.key, required this.match, required this.onPause,
    required this.pausePanel, required this.catVariant});
  final MatchController match;
  final VoidCallback onPause;
  final Widget pausePanel;
  final int catVariant;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(bindings:{
    const SingleActivator(LogicalKeyboardKey.space):()=>match.play(0),
    const SingleActivator(LogicalKeyboardKey.keyS):()=>match.slap(0),
    const SingleActivator(LogicalKeyboardKey.keyK):(){if(match.local)match.play(1);},
    const SingleActivator(LogicalKeyboardKey.keyL):(){if(match.local)match.slap(1);},
    const SingleActivator(LogicalKeyboardKey.escape):(){if(match.paused){match.resume();}else{onPause();}},
  },child:Focus(autofocus:true,child:ListenableBuilder(
    listenable: match,
    builder: (context, _) => LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth > c.maxHeight * 1.25;
      final compact = c.maxHeight < 630 || wide;
      final p0 = _PlayerZone(match:match, player:0, compact:compact);
      final p1 = _PlayerZone(match:match, player:1, compact:compact, catVariant:catVariant);
      final table = _Table(match:match, wide:wide);
      return Stack(children: [
        Column(children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              IconButton(tooltip: tr(context,'Pausa','Pause'), onPressed: onPause,
                icon: const Icon(Icons.pause_rounded)),
              Expanded(child: Text(match.local
                ? tr(context,'Due giocatori','Two players')
                : difficultyLabel(context,match.difficulty),
                textAlign:TextAlign.center, style:const TextStyle(fontWeight:FontWeight.w700))),
              Text('${match.deckSize}',style:const TextStyle(color:Arcade.muted)),
              const Icon(Icons.layers_outlined,size:18,color:Arcade.muted),
              const SizedBox(width:12),
            ])),
          Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(12,2,12,8),
            child: TickerMode(enabled:!match.paused,
              child: wide ? Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                SizedBox(width:math.min(180.0,c.maxWidth*.24),child:Center(child:p0)),
                const SizedBox(width:8),
                Expanded(child:table), const SizedBox(width:8),
                SizedBox(width:math.min(180.0,c.maxWidth*.24),child:Center(child:p1)),
              ]) : Column(children:[
                if(match.local) RotatedBox(quarterTurns:2,child:p1) else p1,
                const SizedBox(height:8),
                Expanded(child:table),
                const SizedBox(height:8),p0,
              ]),
            ),
          )),
        ]),
        if(match.paused) Positioned.fill(child: Material(
          color: Colors.black87, child: SafeArea(child: Center(child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),child:pausePanel),
          ))))),
      ]);
    }),
  )));
}

String difficultyLabel(BuildContext c,Difficulty d) => switch(d) {
  Difficulty.easy=>tr(c,'Facile','Easy'),
  Difficulty.normal=>tr(c,'Normale','Normal'),
  Difficulty.hard=>tr(c,'Difficile','Hard'),
};

class _PlayerZone extends StatelessWidget {
  const _PlayerZone({required this.match,required this.player,required this.compact,this.catVariant=0});
  final MatchController match;
  final int player,catVariant;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final game=match.game;
    final cpu=!match.local && player==1;
    final active=game.currentPlayerIndex==player && !match.isEnded;
    final timeout=game.slapTimeoutCardsForPlayer(player);
    final name=cpu ? ['Milo','Nori','Pepe','Moka'][catVariant%4] :
      match.local ? tr(context,'Giocatore ${player+1}','Player ${player+1}') : tr(context,'Tu','You');
    final count=game.playerCards[player].length;
    return AnimatedContainer(duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:120),
      padding:EdgeInsets.all(compact?7:10),
      decoration:BoxDecoration(
        color:Arcade.surface,borderRadius:BorderRadius.circular(18),
        border:Border.all(color:active?Arcade.gold:Colors.white12,width:active?2:1)),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        Row(children:[
          if(cpu) ArcadeCat(size:compact?48:68,variant:catVariant,mood:match.mood,eventId:match.eventId)
          else Container(width:40,height:48,
            decoration:BoxDecoration(color:Arcade.bg,border:Border.all(color:Arcade.gold),
              borderRadius:BorderRadius.circular(7)),
            child:const Icon(Icons.pets,color:Arcade.gold,size:23)),
          const SizedBox(width:9),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(name,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w900),maxLines:1,overflow:TextOverflow.ellipsis),
            Text(timeout>0 ? tr(context,'Blocco: $timeout carte','Locked: $timeout cards') :
              active ? tr(context,'Di turno','Playing') : tr(context,'In attesa','Waiting'),
              style:TextStyle(fontSize:12,color:timeout>0?Colors.orangeAccent:active?Arcade.gold:Arcade.muted),
              maxLines:2),
          ])),
          const SizedBox(width:4),
          Semantics(label:tr(context,'$count carte','$count cards'),child:Column(children:[
            TweenAnimationBuilder<int>(tween:IntTween(end:count),
              duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:180),
              builder:(_,value,__)=>Text('$value',style:const TextStyle(fontSize:25,
                height:1,fontWeight:FontWeight.w900,color:Arcade.cream))),
            Text(tr(context,'carte','cards'),style:const TextStyle(fontSize:11,color:Arcade.muted)),
          ])),
        ]),
        if(!cpu) ...[
          SizedBox(height:compact?5:8),
          if(match.local)
            Row(children:[
              Expanded(child:ArcadeButton(key:ValueKey('play-$player'),compact:true,
                label:tr(context,'Gira','Play'),color:Arcade.gold,
                icon:Icons.style_rounded,onPressed:match.canPlay(player)?()=>match.play(player):null)),
              const SizedBox(width:7),
              Expanded(child:ArcadeButton(key:ValueKey('slap-$player'),compact:true,
                immediate:true,label:tr(context,'Schiaffa!','Slap!'),icon:Icons.pan_tool_alt_rounded,
                onPressed:match.canSlap(player)?()=>match.slap(player):null)),
            ])
          else ArcadeButton(key:const ValueKey('play-0'),compact:compact,
            label:count==0?tr(context,'Aspetta lo schiaffo','Wait for a slap'):
              match.canPlay(player)?tr(context,'Gira carta','Play card'):tr(context,'Attendi…','Wait…'),
            icon:Icons.style_rounded,color:Arcade.gold,
            onPressed:match.canPlay(player)?()=>match.play(player):null),
        ],
      ]),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.match,required this.wide});
  final MatchController match;
  final bool wide;
  @override
  Widget build(BuildContext context) {
    final game=match.game;
    final reduced=MediaQuery.disableAnimationsOf(context);
    final duration=Duration(milliseconds:reduced?0:220);
    final start=math.max(game.numPenaltyCardsInPile,game.pileCards.length-4);
    final visible=game.pileCards.sublist(start);
    final collecting=match.phase==MatchPhase.collecting;
    final penalty=match.phase==MatchPhase.penalty;
    final challenge=game.numChallengeChances;
    final owner=game.challengeChanceOwner;
    final response=owner==null?null:1-owner;
    final reaction=game.challengeChanceWinner!=null;
    final String status=collecting
      ? (match.event==MatchEvent.slap?reasonText(context,match.reason):tr(context,'Sfida vinta!','Challenge won!'))
      : penalty ? tr(context,'Schiaffo errato','Wrong slap')
      : reaction ? tr(context,'Ultima occasione!','Last chance!')
      : challenge!=null && response!=null
        ? (match.local ? tr(context,'Giocatore ${response+1}: $challenge tentativi','Player ${response+1}: $challenge chances')
          : response==0 ? tr(context,'Trova una figura · $challenge','Find a face card · $challenge')
            : tr(context,'CPU · $challenge tentativi','CPU · $challenge chances'))
        : tr(context,'Gira le carte, trova le combinazioni','Play cards, spot the matches');
    return Container(
      clipBehavior:Clip.antiAlias,
      decoration:BoxDecoration(
        gradient:const RadialGradient(radius:1.2,colors:[Arcade.felt,Arcade.deepFelt]),
        borderRadius:BorderRadius.circular(28),
        border:Border.all(color:Arcade.gold.withValues(alpha: .55),width:2)),
      child:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(9,8,9,3),
          child:Semantics(liveRegion:true,child:AnimatedSwitcher(duration:duration,
            child:Text(status,key:ValueKey(status),textAlign:TextAlign.center,maxLines:2,
              style:TextStyle(fontSize:13,fontWeight:FontWeight.w800,color:penalty?Colors.orangeAccent:Arcade.cream))))),
        if(challenge!=null && !collecting && !penalty && !reaction)
          Row(mainAxisAlignment:MainAxisAlignment.center,children:List.generate(4,(i)=>
            Container(width:8,height:8,margin:const EdgeInsets.symmetric(horizontal:3),
              decoration:BoxDecoration(shape:BoxShape.circle,color:i<challenge?Arcade.gold:Colors.white24)))),
        Expanded(child:LayoutBuilder(builder:(context,c) {
          final width=math.max(1.0,math.min(104.0,math.min(c.maxHeight*.65,c.maxWidth/4.55)));
          return Listener(
            behavior:HitTestBehavior.opaque,
            onPointerDown:!match.local&&match.canSlap(0)?(_)=>match.slap(0):null,
            child:Stack(alignment:Alignment.center,children:[
              if(visible.isEmpty)
                Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
                  Icon(Icons.style_outlined,size:math.min(52.0,c.maxHeight*.30),color:Colors.white24),
                  Text(tr(context,'Piatto vuoto','Empty pile'),style:const TextStyle(color:Arcade.muted,fontSize:12)),
                ]))
              else AnimatedSlide(duration:duration,curve:Curves.easeInCubic,
                offset:collecting&&!reduced
                  ? Offset(wide?(match.awardedPlayer==0?-1:1):0,wide?0:(match.awardedPlayer==0?1:-1)):Offset.zero,
                child:AnimatedOpacity(duration:duration,curve:Curves.easeInQuad,opacity:collecting&&!reduced?0:1,
                  child:TweenAnimationBuilder<double>(
                    key:ValueKey(penalty?'penalty-${match.eventId}':'pile'),
                    tween:Tween(begin:0,end:1),
                    duration:Duration(milliseconds:penalty&&!reduced?250:0),
                    builder:(_,t,child)=>Transform.translate(
                      offset:Offset(penalty&&!reduced?math.sin(t*math.pi*6)*5*(1-t):0,0),child:child),
                    child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
                      for(int i=0;i<visible.length;i++)
                        Padding(padding:EdgeInsets.symmetric(horizontal:width*.025),
                          child:SizedBox(width:width,child:
                            i==visible.length-1 && match.phase==MatchPhase.revealing
                              ? _RevealCard(key:ValueKey(match.revision),card:visible[i].card,
                                  actor:visible[i].playedBy,wide:wide,reduced:reduced)
                              : ArcadeCard(card:visible[i].card))),
                    ])),
                )),
              if(collecting && match.event==MatchEvent.slap)
                IgnorePointer(child:_Impact(key:ValueKey(match.eventId),reduced:reduced)),
            ]),
          );
        })),
        if(collecting)
          Padding(padding:const EdgeInsets.symmetric(horizontal:8),
            child:Text('+${match.awardedCards} ${tr(context,'carte','cards')}',
              style:const TextStyle(color:Arcade.gold,fontSize:23,fontWeight:FontWeight.w900)))
        else if(penalty)
          Padding(padding:const EdgeInsets.symmetric(horizontal:8),
            child:Text(_penaltyText(context),textAlign:TextAlign.center,
              style:const TextStyle(color:Arcade.cream,fontWeight:FontWeight.w700,fontSize:13)))
        else Text(tr(context,'${game.pileCards.length} nel piatto','${game.pileCards.length} in pile'),
          style:const TextStyle(color:Arcade.muted,fontSize:13,fontWeight:FontWeight.w700)),
        if(!match.local)
          Padding(padding:const EdgeInsets.fromLTRB(12,7,12,10),
            child:ArcadeButton(key:const ValueKey('slap-0'),label:tr(context,'SCHIAFFA!','SLAP!'),
              compact:true,immediate:true,icon:Icons.pan_tool_alt_rounded,onPressed:match.canSlap(0)?()=>match.slap(0):null))
        else const SizedBox(height:9),
      ]),
    );
  }
  String _penaltyText(BuildContext c) {
    if(!match.penaltyApplied)return tr(c,'Nessuna carta persa','No card lost');
    return switch(match.lastPenalty){
      BadSlapPenaltyType.penalty_card=>tr(c,'−1 carta','−1 card'),
      BadSlapPenaltyType.slap_timeout=>tr(c,'Blocco per 5 carte','Locked for 5 cards'),
      BadSlapPenaltyType.opponent_wins_pile=>tr(c,'Piatto all’avversario','Opponent takes pile'),
      _=>tr(c,'Nessuna penalità','No penalty'),
    };
  }
}

class _RevealCard extends StatelessWidget {
  const _RevealCard({super.key,required this.card,required this.actor,required this.wide,required this.reduced});
  final PlayingCard card;
  final int actor;
  final bool wide,reduced;
  @override
  Widget build(BuildContext context)=>TweenAnimationBuilder<double>(
    tween:Tween(begin:0,end:1),duration:Duration(milliseconds:reduced?0:160),curve:Curves.linear,
    builder:(_,t,__) {
      final eased=Curves.easeOutCubic.transform(t);
      final displacement=reduced?0.0:(1-eased)*64*(actor==0?1:-1);
      return Transform.translate(offset:wide?Offset(-displacement,0):Offset(0,displacement),
        child:Transform(alignment:Alignment.center,
          transform:Matrix4.identity()..setEntry(3,2,.002)..rotateY(reduced?0.0:(1-eased)*math.pi*.48),
          child:RepaintBoundary(child:ArcadeCard(card:card,back:true))));
    });
}
class _Impact extends StatelessWidget {
  const _Impact({super.key,required this.reduced});
  final bool reduced;
  @override
  Widget build(BuildContext context)=>TweenAnimationBuilder<double>(
    tween:Tween(begin:0,end:1),duration:Duration(milliseconds:reduced?0:240),
    builder:(_,t,__)=>Opacity(opacity:reduced?1:1-t*.55,
      child:Transform.scale(scale:reduced?1:.6+math.sin(t*math.pi*.7)*.65,
        child:CustomPaint(size:const Size(86,86),painter:_PawPainter(t)))));
}
class _PawPainter extends CustomPainter {
  _PawPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas,Size size) {
    final center=size.center(Offset.zero);
    final p=Paint()..color=Arcade.gold..strokeWidth=3..strokeCap=StrokeCap.round;
    for(int i=0;i<8;i++){
      final a=i*math.pi/4;
      final start=Offset(math.cos(a),math.sin(a))*(31+t*5);
      final end=Offset(math.cos(a),math.sin(a))*(38+t*5);
      canvas.drawLine(center+start,center+end,p);
    }
    p.color=Arcade.coral;
    canvas.drawOval(Rect.fromCenter(center:center+const Offset(0,11),width:42,height:32),p);
    for(final x in [-22.0,-8.0,8.0,22.0]) {
      canvas.drawOval(Rect.fromCenter(center:center+Offset(x,-15+x.abs()*.22),width:14,height:19),p);
    }
  }
  @override bool shouldRepaint(covariant _PawPainter old)=>old.t!=t;
}
