import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'arcade_theme.dart';
import 'game.dart';
import 'match_controller.dart';

/// Offline, self-paced 12-round drill. Rules are identical to classic matches.
class PracticePage extends StatefulWidget {
  const PracticePage({super.key,required this.onExit});
  final VoidCallback onExit;
  @override State<PracticePage> createState()=>_PracticePageState();
}
class _PracticePageState extends State<PracticePage> with WidgetsBindingObserver {
  final rng=Random();
  final clock=Stopwatch();
  final List<int> times=[];
  List<PlayingCard> cards=[];
  int round=0,score=0;
  bool answered=false,correct=false,finished=false,valid=false,background=false;
  int? record;
  @override void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadRecord();
    _newRound();
  }
  Future<void> _loadRecord()async{
    try{
      final p=await SharedPreferences.getInstance();
      if(mounted)setState(()=>record=p.getInt('arcade.practice.bestMedian'));
    }catch(_){}
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    background=state!=AppLifecycleState.resumed;
    if(background){clock.stop();}else if(!answered&&!finished){clock.start();}
  }
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);clock.stop();super.dispose();}
  String t(String it,String en)=>tr(context,it,en);
  void _newRound(){
    final ranks=Rank.values;
    final a=ranks[rng.nextInt(ranks.length)];
    Rank different(Rank x)=>ranks.where((r)=>r!=x).elementAt(rng.nextInt(ranks.length-1));
    final b=different(a);
    final type=rng.nextInt(3);
    final values=type==0?[b,a,a]:type==1?[a,b,a]:[a,b,ranks.where((r)=>r!=a&&r!=b).elementAt(rng.nextInt(ranks.length-2))];
    final suits=[...Suit.values]..shuffle(rng);
    cards=[for(var i=0;i<values.length;i++)PlayingCard(values[i],suits[i])];
    final rules=GameRules()..setVariationEnabled(RuleVariation.slap_on_sandwich,true);
    final g=Game(rules:rules);
    g.pileCards=[for(final c in cards)PileCard(c,0,rng)];
    valid=g.canSlapPile();
    answered=false;correct=false;
    clock..stop()..reset();
    // Start measuring only after the new ranks have been painted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if(mounted&&!answered&&!finished&&!background)clock.start();
    });
  }
  void _answer(bool slap){
    if(answered||finished||!clock.isRunning)return;
    clock.stop();
    setState((){
      answered=true;
      correct=slap==valid;
      if(correct){score++;if(valid)times.add(clock.elapsedMilliseconds);}
    });
  }
  int? get median{
    if(times.isEmpty)return null;
    final sorted=[...times]..sort();
    return sorted.length.isOdd?sorted[sorted.length~/2]:
      (sorted[sorted.length~/2-1]+sorted[sorted.length~/2])~/2;
  }
  Future<void> _next()async{
    if(round<11){setState((){round++;_newRound();});return;}
    setState(()=>finished=true);
    final best=median;
    // Record only clean drills with several actual correct slaps.
    if(score==12&&times.length>=3&&best!=null&&(record==null||best<record!)){
      setState(()=>record=best);
      try{final p=await SharedPreferences.getInstance();await p.setInt('arcade.practice.bestMedian',best);}catch(_){}
    }
  }
  @override Widget build(BuildContext context)=>Center(child:ConstrainedBox(
    constraints:const BoxConstraints(maxWidth:480),
    child:Column(children:[
      Row(children:[
        IconButton(onPressed:widget.onExit,tooltip:t('Indietro','Back'),icon:const Icon(Icons.arrow_back_rounded)),
        Expanded(child:Text(t('Allenamento riflessi','Reflex practice'),style:Theme.of(context).textTheme.titleLarge)),
      ]),
      Expanded(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(children:[
        ArcadeCat(size:108,mood:finished?CatMood.happy:answered?(correct?CatMood.happy:CatMood.upset):CatMood.alert,
          eventId:round*2+(answered?1:0)),
        if(finished)...[
          Text(t('Allenamento completato!','Practice complete!'),style:Theme.of(context).textTheme.headlineMedium,textAlign:TextAlign.center),
          const SizedBox(height:12),
          GamePanel(child:Column(children:[
            Text('$score / 12',style:Theme.of(context).textTheme.headlineLarge),
            Text(t('Risposte corrette','Correct decisions')),
            const Divider(),
            Text(median==null?'—':'$median ms',style:Theme.of(context).textTheme.titleLarge),
            Text(t('Mediana schiaffi corretti','Median correct slaps')),
            if(record!=null)Text(t('Record pulito: $record ms','Clean drill record: $record ms')),
          ])),
          const SizedBox(height:16),
          ArcadeButton(label:t('Riprova','Try again'),onPressed:()=>setState((){round=0;score=0;times.clear();finished=false;_newRound();})),
          TextButton(onPressed:widget.onExit,child:Text(t('Menu','Menu'))),
        ]else...[
          LinearProgressIndicator(value:(round+1)/12),
          const SizedBox(height:10),
          Text('${round+1}/12 • $score',style:const TextStyle(color:Arcade.gold,fontWeight:FontWeight.w800)),
          Text(t('Schiaffo o passo?','Slap or pass?'),style:Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height:6),
          Text(t('Doppie e sandwich. Rispondi appena riconosci le carte.','Doubles and sandwiches. Respond as soon as you recognise the cards.'),textAlign:TextAlign.center),
          const SizedBox(height:18),
          Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(
            color:Arcade.felt,borderRadius:BorderRadius.circular(24),border:Border.all(color:Arcade.gold)),
            child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
              for(final c in cards)Flexible(child:Padding(padding:const EdgeInsets.all(3),child:SizedBox(width:88,child:ArcadeCard(card:c)))),
            ])),
          const SizedBox(height:16),
          if(answered)...[
            GamePanel(child:Text(correct?t('Corretto!','Correct!'):
              valid?t('Era una combinazione valida.','That was a valid match.'):t('Non era una combinazione valida.','That was not a valid match.'),
              textAlign:TextAlign.center,style:TextStyle(color:correct?Arcade.green:Colors.orangeAccent,fontWeight:FontWeight.w800))),
            const SizedBox(height:12),ArcadeButton(label:t('Avanti','Next'),onPressed:_next),
          ]else Row(children:[
            Expanded(child:ArcadeButton(immediate:true,label:t('PASSO','PASS'),color:Arcade.felt,onPressed:()=>_answer(false))),
            const SizedBox(width:10),
            Expanded(child:ArcadeButton(immediate:true,label:t('SCHIAFFA!','SLAP!'),onPressed:()=>_answer(true))),
          ]),
        ],
      ]))),
    ])));
}
