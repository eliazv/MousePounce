import 'package:material_ui/material_ui.dart';
import 'arcade_theme.dart';
import 'game.dart';
import 'match_controller.dart';

/// Deterministic interactive exercises, isolated from match statistics and AI.
class TutorialPage extends StatefulWidget {
  const TutorialPage({super.key,required this.onDone});
  final VoidCallback onDone;
  @override State<TutorialPage> createState()=>_TutorialPageState();
}
class _TutorialPageState extends State<TutorialPage> {
  int step=0;
  int flips=0;
  bool done=false;
  String t(String it,String en)=>tr(context,it,en);
  List<Rank> get cards=>switch(step){
    0=>flips==0?[]:[Rank.four],
    1=>[Rank.seven,Rank.seven],
    2=>[Rank.six,Rank.two,Rank.six],
    3=>[Rank.queen,if(flips>=1)Rank.three,if(flips>=2)Rank.king],
    4=>[Rank.five,Rank.nine],
    _=>[Rank.ace,Rank.ace],
  };
  String get title=>switch(step){
    0=>t('Gira una carta','Play a card'),
    1=>t('Doppia!','Double!'),2=>'Sandwich!',
    3=>t('Rispondi alla figura','Answer the challenge'),
    4=>t('Attenzione agli errori','Watch out for mistakes'),
    _=>t('Conquista il mazzo','Win the deck'),
  };
  String get hint=>switch(step){
    0=>t('Quando è il tuo turno, tocca Gira carta.','On your turn, tap Play card.'),
    1=>t('Due 7 consecutivi: schiaffa il piatto!','Two consecutive sevens: slap the pile!'),
    2=>t('6–2–6: il primo e il terzo rango coincidono. Schiaffa!','6–2–6: first and third match. Slap!'),
    3=>t('La Q ti dà due tentativi. Gira finché trovi una figura.','A queen gives you two chances. Play until you find a face card.'),
    4=>t('5 e 9 non sono una doppia. Prova lo schiaffo per vedere la penalità.','5 and 9 do not match. Try a slap to see the penalty.'),
    _=>t('L’obiettivo è prendere tutte le carte. Ultimo schiaffo!','Your goal is to take every card. One last slap!'),
  };
  void _act(){
    setState((){
      if(step==3&&flips==0){flips=1;return;}
      if(step==0||step==3)flips++;
      done=true;
    });
  }
  void _next(){
    if(step==5){widget.onDone();return;}
    setState((){step++;flips=0;done=false;});
  }
  @override Widget build(BuildContext context)=>Center(child:ConstrainedBox(
    constraints:const BoxConstraints(maxWidth:480),child:Column(children:[
      Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[
        Expanded(child:LinearProgressIndicator(value:(step+1)/6,minHeight:7,borderRadius:BorderRadius.circular(10))),
        const SizedBox(width:12),Text('${step+1}/6'),
        TextButton(onPressed:widget.onDone,child:Text(t('Salta','Skip'))),
      ])),
      Expanded(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(children:[
        ArcadeCat(size:112,mood:done?(step==4?CatMood.upset:CatMood.happy):CatMood.alert,eventId:step*2+(done?1:0)),
        Text(title,style:Theme.of(context).textTheme.headlineMedium,textAlign:TextAlign.center),
        const SizedBox(height:12),Text(hint,textAlign:TextAlign.center,style:const TextStyle(fontSize:16)),
        const SizedBox(height:24),
        Container(height:180,padding:const EdgeInsets.all(16),decoration:BoxDecoration(
          color:Arcade.felt,borderRadius:BorderRadius.circular(25),
          border:Border.all(color:Arcade.gold,width:2)),
          child:Center(child:cards.isEmpty?Icon(Icons.style_outlined,size:60,color:Arcade.gold):
            Row(mainAxisAlignment:MainAxisAlignment.center,children:[
              for(int i=0;i<cards.length;i++)Flexible(child:Padding(padding:const EdgeInsets.all(4),
                child:SizedBox(width:82,child:ArcadeCard(card:PlayingCard(cards[i],Suit.values[i%4]))))),
            ]))),
        if(step==3)Padding(padding:const EdgeInsets.all(8),child:Text(t('Tentativi: ${2-flips}','Chances: ${2-flips}'))),
        const SizedBox(height:18),
        if(done)GamePanel(child:Row(children:[
          Icon(step==4?Icons.info_outline:Icons.check_circle,color:step==4?Arcade.gold:Arcade.green),
          const SizedBox(width:10),Expanded(child:Text(step==4?t('Schiaffo errato: perdi una carta.','Wrong slap: lose a card.'):
            step==3?t('Hai risposto con il re!','You answered with a king!'):t('Perfetto!','Nice!'))),
        ])),
      ]))),
      Padding(padding:const EdgeInsets.all(16),child:SizedBox(width:double.infinity,child:ArcadeButton(
        key:const ValueKey('tutorial-action'),label:done?(step==5?t('Finito!','Done!'):t('Continua','Continue')):
          step==0||step==3?t('Gira carta','Play card'):t('SCHIAFFA!','SLAP!'),
        icon:done?Icons.arrow_forward_rounded:step==0||step==3?Icons.style_rounded:Icons.pan_tool_alt_rounded,
        onPressed:done?_next:_act))),
    ])));
}
