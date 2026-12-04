import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'engagement.dart';
import 'ad_placements.dart';
import 'arcade_audio.dart';
import 'arcade_theme.dart';
import 'game.dart';
import 'match_board.dart';
import 'match_controller.dart';
import 'tutorial_page.dart';
import 'practice_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}
class MyApp extends StatelessWidget {
  const MyApp({super.key, this.enableAudio=true,this.enableReviews=true,this.adProvider});
  final bool enableAudio,enableReviews;
  final AdPlacementProvider? adProvider;
  @override
  Widget build(BuildContext context)=>MaterialApp(
    title:AppIdentity.name,debugShowCheckedModeBanner:false,
    theme:Arcade.theme,
    builder:(context,child)=>MaterialUiCompatibilityBridge(child:child??const SizedBox.shrink()),
    localizationsDelegates:GlobalMaterialLocalizations.delegates,
    supportedLocales:const [Locale('it'),Locale('en')],
    home:SlapCardsHome(enableAudio:enableAudio,enableReviews:enableReviews,adProvider:adProvider),
  );
}
enum _Screen { home, setup, settings, rules, tutorial, game, result, stats, practice }
enum _Preset { classic, doubles, custom }
class SlapCardsHome extends StatefulWidget {
  const SlapCardsHome({super.key,required this.enableAudio,required this.enableReviews,this.adProvider});
  final bool enableAudio,enableReviews;
  final AdPlacementProvider? adProvider;
  @override State<SlapCardsHome> createState()=>_SlapCardsHomeState();
}
class _SlapCardsHomeState extends State<SlapCardsHome> with WidgetsBindingObserver {
  final rng=Random();
  late final ArcadeAudio audio;
  SharedPreferences? prefs;
  ReviewService? reviews;
  bool foreground=true,reviewing=false;
  String versionLabel='';
  Future<void> _saveQueue=Future.value();
  MatchController? match;
  _Screen screen=_Screen.home;
  _Screen settingsReturn=_Screen.home;
  _Screen tutorialReturn=_Screen.home;
  Difficulty difficulty=Difficulty.normal;
  _Preset preset=_Preset.classic;
  BadSlapPenaltyType penalty=BadSlapPenaltyType.penalty_card;
  final customRules=<RuleVariation>{RuleVariation.slap_on_sandwich};
  bool sound=true,music=true,haptics=true,loading=true,local=false,quick=false,learned=false;
  int variant=0,seenEvent=-1,wins=0,completed=0,localCompleted=0;
  int? record;
  @override void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    audio=ArcadeAudio(available:widget.enableAudio);
    unawaited(_load());
    unawaited(_readVersion());
  }
  Future<void> _readVersion()async{
    try{final info=await PackageInfo.fromPlatform();if(mounted)setState(()=>versionLabel='${info.version} (${info.buildNumber})');}catch(_){}
  }
  Future<void> _load() async {
    try {
      final p=await SharedPreferences.getInstance();
      if(!mounted)return;
      prefs=p;
      reviews=ReviewService(p,enabled:widget.enableReviews);
      try{await reviews!.initialize();}catch(_){}
      if(!mounted)return;
      sound=p.getBool('sound_enabled')??true;
      music=p.getBool('music_enabled')??true;
      haptics=p.getBool('arcade.haptics')??true;
      learned=p.getBool('arcade.tutorial')??false;
      final savedDifficulty=p.getString('arcade.difficulty');
      difficulty=Difficulty.values.firstWhere((d)=>savedDifficulty!=null?d.name==savedDifficulty:
        p.getString('ai_slap_speed')==(d==Difficulty.easy?'AISlapSpeed.slow':
          d==Difficulty.hard?'AISlapSpeed.fast':'AISlapSpeed.medium'),orElse:()=>Difficulty.normal);
      final saved=p.getString('arcade.preset');
      if(saved!=null){
        preset=_Preset.values.firstWhere((x)=>x.name==saved,orElse:()=>_Preset.classic);
      }else if(RuleVariation.values.any((r)=>p.containsKey('rule.$r'))||p.containsKey('bad_slap_penalty')){
        preset=_Preset.custom;
      }
      if(preset==_Preset.custom||p.containsKey('arcade.custom')){
        final savedRules=p.getStringList('arcade.custom');
        customRules..clear()..addAll(RuleVariation.values.where((r)=>
          savedRules?.contains(r.name)??(p.getBool('rule.$r')??false)));
      }
      final savedPenalty=p.getString('arcade.penalty')??p.getString('bad_slap_penalty');
      penalty=BadSlapPenaltyType.values.firstWhere((r)=>r.name==savedPenalty||r.toString()==savedPenalty,
        orElse:()=>BadSlapPenaltyType.penalty_card);
      completed=max(0,p.getInt('arcade.completed')??0);
      wins=(p.getInt('arcade.wins')??0).clamp(0,completed).toInt();
      localCompleted=max(0,p.getInt('arcade.localCompleted')??0);
      record=p.getInt('arcade.bestMs');
      variant=(p.getInt('arcade.cat')??0).clamp(0,3).toInt();
      quick=p.getBool('arcade.quick')??false;
    } catch (_) { /* Play with defaults if storage is unavailable. */ }
    if(!mounted)return;
    audio.sound=sound;audio.music=music;
    unawaited(audio.init());
    setState(()=>loading=false);
  }
  void _save(){
    final p=prefs;if(p==null)return;
    final values=<String,Object>{
      'sound_enabled':sound,'music_enabled':music,'arcade.haptics':haptics,
      'arcade.tutorial':learned,'arcade.difficulty':difficulty.name,
      'arcade.preset':preset.name,'arcade.penalty':penalty.name,
      'arcade.custom':customRules.map((r)=>r.name).toList(),
      'arcade.cat':variant,'arcade.quick':quick,'arcade.wins':wins,
      'arcade.completed':completed,'arcade.localCompleted':localCompleted,
      if(record!=null)'arcade.bestMs':record!,
    };
    _saveQueue=_saveQueue.then((_)async{
      for(final entry in values.entries){
        final value=entry.value;
        try{
          if(value is bool){await p.setBool(entry.key,value);}
          else if(value is int){await p.setInt(entry.key,value);}
          else if(value is String){await p.setString(entry.key,value);}
          else if(value is List<String>){await p.setStringList(entry.key,value);}
        }catch(_){/* Storage failure cannot interrupt a match. */}
      }
    });
  }
  GameRules _rules(){
    final r=GameRules();
    r.badSlapPenalty=preset==_Preset.custom?penalty:BadSlapPenaltyType.penalty_card;
    final enabled=preset==_Preset.classic?{RuleVariation.slap_on_sandwich}:
      preset==_Preset.doubles?<RuleVariation>{}:customRules;
    for(final v in enabled){r.setVariationEnabled(v,true);}
    return r;
  }
  void _navigate(_Screen next)=>setState(()=>screen=next);
  void _choose(bool two){
    setState((){
      local=two;
      tutorialReturn=_Screen.setup;
      screen=learned?_Screen.setup:_Screen.tutorial;
    });
  }
  void _finishTutorial(){
    learned=true;_save();_navigate(tutorialReturn);
  }
  void _start(){
    match?.removeListener(_onMatch);
    match?.dispose();
    final next=MatchController(random:Random(rng.nextInt(1<<31)),rules:_rules(),local:local,
      difficulty:difficulty,deckSize:quick?26:52);
    match=next;seenEvent=-1;
    next.addListener(_onMatch);
    _navigate(_Screen.game);
    _save();next.start();
  }
  void _onMatch(){
    final m=match;
    if(!mounted||m==null||m.eventId==seenEvent)return;
    seenEvent=m.eventId;
    switch(m.event){
      case MatchEvent.card:
        audio.play('place');
        if(haptics&&(m.local||m.lastActor==0))unawaited(HapticFeedback.selectionClick());
        break;
      case MatchEvent.slap:
        audio.play('tap');audio.play('deck_redraw');
        if(haptics)unawaited(HapticFeedback.mediumImpact());
        break;
      case MatchEvent.challenge:
        audio.play('deck_redraw');
        if(haptics)unawaited(HapticFeedback.lightImpact());
        break;
      case MatchEvent.wrong:
        audio.play('tap');
        if(haptics)unawaited(HapticFeedback.heavyImpact());
        break;
      case MatchEvent.win:
        if(m.local||m.winner==0)audio.play('win');
        if(m.local){
          localCompleted++;
        }else{
          completed++;
          if(m.winner==0)wins++;
          final best=m.bestMs[0];
          if(best!=null&&(record==null||best<record!))record=best;
        }
        _save();
        _navigate(_Screen.result);
        break;
      case MatchEvent.none:break;
    }
  }
  void _exitMatch(){
    final completedMatch=match?.isEnded==true && screen==_Screen.result;
    match?.removeListener(_onMatch);match?.dispose();match=null;
    _navigate(_Screen.home);
    if(completedMatch)unawaited(_reviewAfterMatch());
  }
  bool get _safeForReview=>mounted&&foreground&&screen==_Screen.home&&match==null;
  Future<void> _reviewAfterMatch()async{
    if(reviews?.supported!=true)return;
    await Future<void>.delayed(const Duration(milliseconds:600));
    if(!_safeForReview||reviewing)return;
    setState(()=>reviewing=true);
    try{await reviews!.maybeRequest(completed:completed+localCompleted,stillSafe:()=>_safeForReview);}
    finally{if(mounted)setState(()=>reviewing=false);}
  }
  Future<void> _rateApp()async{
    if(await reviews?.openListing()==true)return;
    final url=!kIsWeb&&defaultTargetPlatform==TargetPlatform.android
      ? 'https://play.google.com/store/apps/details?id=${AppIdentity.packageId}'
      : 'https://apps.apple.com/app/id${AppIdentity.storeId}?action=write-review';
    try{await launchUrl(Uri.parse(url),mode:LaunchMode.externalApplication);}catch(_){}
  }
  Widget _adSlot(AdPlacement placement)=>SafeAdSlot(placement:placement,provider:widget.adProvider,
    tutorialComplete:learned,completed:completed+localCompleted,foreground:foreground,reviewing:reviewing);
  Future<void> _confirmExit({bool restart=false})async{
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title:Text(restart?tr(c,'Ricominciare?','Restart?'):tr(c,'Uscire dalla partita?','Leave match?')),
      content:Text(tr(c,'I progressi di questa partita andranno persi.','This match progress will be lost.')),
      actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr(c,'Annulla','Cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr(c,'Conferma','Confirm')))],
    ));
    if(!mounted||yes!=true)return;
    if(restart){_start();}else{_exitMatch();}
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    final active=state==AppLifecycleState.resumed;
    if(mounted)setState(()=>foreground=active);
    audio.setForeground(foreground);
    if(!foreground&&screen==_Screen.game)match?.pause();
  }
  @override void dispose(){
    WidgetsBinding.instance.removeObserver(this);
    match?.removeListener(_onMatch);match?.dispose();audio.dispose();super.dispose();
  }
  String t(String it,String en)=>tr(context,it,en);
  void _back(){
    switch(screen){
      case _Screen.game:
        if(match?.paused==true){match?.resume();}else{match?.pause();}break;
      case _Screen.tutorial:_finishTutorial();break;
      case _Screen.settings:
      case _Screen.rules:_navigate(settingsReturn);break;
      case _Screen.result:_exitMatch();break;
      default:_navigate(_Screen.home);
    }
  }
  @override Widget build(BuildContext context){
    final Widget body=loading?const Center(child:CircularProgressIndicator()):
      switch(screen){
        _Screen.home=>_home(),_Screen.setup=>_setup(),_Screen.settings=>_settings(),
        _Screen.rules=>_rulesPage(),_Screen.tutorial=>TutorialPage(onDone:_finishTutorial),
        _Screen.practice=>PracticePage(onExit:()=>_navigate(_Screen.home)),
        _Screen.game=>MatchBoard(match:match!,catVariant:variant,onPause:()=>match?.pause(),
          pausePanel:_pause()),_Screen.result=>_result(),_Screen.stats=>_stats(),
      };
    return PopScope(canPop:screen==_Screen.home,onPopInvokedWithResult:(didPop,result){
      if(!didPop)_back();
    },child:Scaffold(body:SafeArea(child:body)));
  }
  Widget _page(String title,List<Widget> children,{bool back=true})=>Center(
    child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:560),
      child:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(12,6,12,4),child:Row(children:[
          if(back)IconButton(tooltip:t('Indietro','Back'),onPressed:_back,icon:const Icon(Icons.arrow_back_rounded)),
          Expanded(child:Text(title,style:Theme.of(context).textTheme.headlineSmall)),
        ])),
        Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(20,12,20,24),children:[
          for(final child in children) Padding(padding:const EdgeInsets.only(bottom:12),child:child),
        ])),
      ]),
    ));
  Widget _home()=>Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:480),
    child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(children:[
      Row(mainAxisAlignment:MainAxisAlignment.end,children:[
        IconButton(tooltip:t('Statistiche','Stats'),onPressed:()=>_navigate(_Screen.stats),icon:const Icon(Icons.emoji_events_outlined)),
        IconButton(tooltip:t('Impostazioni','Settings'),onPressed:(){settingsReturn=_Screen.home;_navigate(_Screen.settings);},
          icon:const Icon(Icons.settings_rounded)),
      ]),
      const SizedBox(height:12),
      SizedBox(height:148,child:Stack(alignment:Alignment.center,children:[
        Transform.translate(offset:const Offset(-70,22),child:Transform.rotate(angle:-.22,
          child:SizedBox(width:72,child:ArcadeCard(card:PlayingCardPlaceholder.sevenHeart)))),
        Transform.translate(offset:const Offset(70,22),child:Transform.rotate(angle:.22,
          child:SizedBox(width:72,child:ArcadeCard(card:PlayingCardPlaceholder.sevenSpade)))),
        ArcadeCat(size:142,variant:variant,mood:CatMood.happy),
      ])),
      const Text('SLAPCARDS',textAlign:TextAlign.center,
        style:TextStyle(fontSize:38,fontWeight:FontWeight.w900,letterSpacing:-1.6,color:Arcade.cream)),
      Text(t('STRACCIA CAMICIA','EGYPTIAN RAT SCREW'),
        style:const TextStyle(letterSpacing:2,color:Arcade.gold,fontWeight:FontWeight.w800,fontSize:13)),
      const SizedBox(height:10),
      Text(t('Gira. Schiaffa. Conquista.','Flip. Slap. Win.'),style:const TextStyle(color:Arcade.muted,fontSize:16)),
      const SizedBox(height:26),
      SizedBox(width:double.infinity,child:ArcadeButton(key:const ValueKey('home-play'),
        label:t('Gioca contro il gatto','Play against the cat'),icon:Icons.play_arrow_rounded,onPressed:()=>_choose(false))),
      const SizedBox(height:12),
      SizedBox(width:double.infinity,child:ArcadeButton(label:t('Due giocatori','Two players'),
        color:Arcade.felt,icon:Icons.people_alt_rounded,onPressed:()=>_choose(true))),
      const SizedBox(height:6),
      TextButton.icon(onPressed:(){tutorialReturn=_Screen.home;_navigate(_Screen.tutorial);},
        icon:const Icon(Icons.school_outlined),label:Text(t('Come si gioca','How to play'))),
      TextButton.icon(onPressed:()=>_navigate(_Screen.practice),icon:const Icon(Icons.bolt_rounded),
        label:Text(t('Allenamento riflessi','Reflex practice'))),
      TextButton(onPressed:(){settingsReturn=_Screen.home;_navigate(_Screen.rules);},
        child:Text(t('Regole e varianti','Rules & variants'))),
      _adSlot(AdPlacement.homeFooter),
    ]))));
  Widget _setup()=>_page(local?t('Due giocatori','Two players'):t('Scegli difficoltà','Choose difficulty'),[
    if(!local) ...[
      for(final d in Difficulty.values) InkWell(borderRadius:BorderRadius.circular(20),
        onTap:()=>setState(()=>difficulty=d),child:GamePanel(child:Row(children:[
          Icon(d==Difficulty.easy?Icons.sentiment_satisfied_alt:d==Difficulty.normal?Icons.bolt:Icons.local_fire_department,
            color:d==Difficulty.easy?Arcade.green:d==Difficulty.normal?Arcade.gold:Colors.deepOrangeAccent,size:28),
          const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(difficultyLabel(context,d),style:const TextStyle(fontWeight:FontWeight.w900,fontSize:18)),
            Text(switch(d){Difficulty.easy=>t('Allenati con calma','Practice at your pace'),
              Difficulty.normal=>t('Metti alla prova i riflessi','Test your reflexes'),
              Difficulty.hard=>t('Ogni istante conta','Every moment counts')},
              style:const TextStyle(color:Arcade.muted)),
          ])),Icon(difficulty==d?Icons.radio_button_checked:Icons.radio_button_off,color:Arcade.gold),
        ]))),
      GamePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(t('Avversario','Opponent'),style:const TextStyle(fontWeight:FontWeight.w800)),
        Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
          for(var i=0;i<4;i++) Flexible(child:InkWell(onTap:()=>setState(()=>variant=i),
            borderRadius:BorderRadius.circular(14),child:Container(
              padding:const EdgeInsets.all(3),decoration:BoxDecoration(
                borderRadius:BorderRadius.circular(14),border:Border.all(color:variant==i?Arcade.gold:Colors.transparent)),
              child:FittedBox(child:ArcadeCat(size:62,variant:i,mood:variant==i?CatMood.happy:CatMood.idle))))),
        ]),
      ])),
    ],
    GamePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(t('Durata','Length'),style:const TextStyle(fontWeight:FontWeight.w800)),
      const SizedBox(height:10),
      Wrap(spacing:8,children:[
        ChoiceChip(label:Text(t('Classica · 52 carte','Classic · 52 cards')),selected:!quick,onSelected:(_)=>setState(()=>quick=false)),
        ChoiceChip(label:Text(t('Rapida · 26 carte','Quick · 26 cards')),selected:quick,onSelected:(_)=>setState(()=>quick=true)),
      ]),
      if(quick)Text(t('Metà mazzo casuale, stesse regole.','Random half-deck, same rules.'),
        style:const TextStyle(color:Arcade.muted,fontSize:13)),
    ])),
    GamePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(t('Regole','Rules'),style:const TextStyle(fontWeight:FontWeight.w800)),
      const SizedBox(height:8),
      Wrap(spacing:8,children:[
        for(final p in _Preset.values) ChoiceChip(label:Text(_presetText(p)),selected:preset==p,
          onSelected:(_)=>setState(()=>preset=p)),
      ]),
      Text(preset==_Preset.classic?t('Doppie + sandwich, penalità di una carta.','Doubles + sandwiches, one-card penalty.'):
        preset==_Preset.doubles?t('Solo doppie, penalità di una carta.','Doubles only, one-card penalty.'):
          t('Varianti e penalità personalizzate.','Custom variations and penalty.'),
        style:const TextStyle(color:Arcade.muted,fontSize:13)),
      if(preset==_Preset.custom) ..._customControls(),
    ])),
    if(local)Text(t('Siediti di fronte all’altro giocatore. Ognuno usa i suoi pulsanti.','Sit opposite the other player. Each uses their own buttons.'),
      style:const TextStyle(color:Arcade.muted)),
    ArcadeButton(label:t('Inizia partita','Start match'),icon:Icons.play_arrow_rounded,onPressed:_start),
  ]);
  String _presetText(_Preset p)=>switch(p){_Preset.classic=>t('Classiche','Classic'),
    _Preset.doubles=>t('Solo doppie','Doubles only'),_Preset.custom=>t('Personalizzate','Custom')};
  String _ruleText(RuleVariation r)=>switch(r){
    RuleVariation.ten_is_stopper=>t('Il 10 interrompe la sfida','Ten stops challenge'),
    RuleVariation.slap_on_sandwich=>'Sandwich · 7–3–7',
    RuleVariation.slap_on_run_of_3=>t('Scala di 3 · 4–5–6','Run of 3 · 4–5–6'),
    RuleVariation.slap_on_same_suit_of_4=>t('4 carte dello stesso seme','4 of same suit'),
    RuleVariation.slap_on_add_to_10=>t('Somma 10 · 3–7','Sum of ten · 3–7'),
    RuleVariation.slap_on_marriage=>t('Matrimonio · K–Q','Marriage · K–Q'),
    RuleVariation.slap_on_divorce=>t('Divorzio · K–3–Q','Divorce · K–3–Q'),
  };
  String _penaltyText(BadSlapPenaltyType p)=>switch(p){
    BadSlapPenaltyType.none=>t('Nessuna','None'),
    BadSlapPenaltyType.penalty_card=>t('Perdi una carta','Lose one card'),
    BadSlapPenaltyType.slap_timeout=>t('Blocco per 5 carte','Locked for 5 cards'),
    BadSlapPenaltyType.opponent_wins_pile=>t('Piatto all’avversario','Opponent takes pile'),
  };
  List<Widget> _customControls()=>[
    const Divider(),
    for(final r in RuleVariation.values) CheckboxListTile(
      contentPadding:EdgeInsets.zero,value:customRules.contains(r),title:Text(_ruleText(r)),
      onChanged:(v){setState(()=>v==true?customRules.add(r):customRules.remove(r));_save();}),
    Text(t('Penalità','Penalty'),style:const TextStyle(fontWeight:FontWeight.w800)),
    DropdownButton<BadSlapPenaltyType>(isExpanded:true,value:penalty,
      items:[for(final p in BadSlapPenaltyType.values)DropdownMenuItem(value:p,child:Text(_penaltyText(p)))],
      onChanged:(p){if(p!=null){setState(()=>penalty=p);_save();}}),
  ];
  Widget _audioControls()=>GamePanel(child:Column(children:[
    SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.volume_up_rounded),
      title:Text(t('Suoni','Sound effects')),value:sound,
      onChanged:(v){setState(()=>sound=v);audio.setSound(v);_save();}),
    SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.music_note_rounded),
      title:Text(t('Musica','Music')),value:music,
      onChanged:(v){setState(()=>music=v);audio.setMusic(v);_save();}),
    SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.vibration_rounded),
      title:Text(t('Vibrazione','Haptics')),value:haptics,onChanged:(v){setState(()=>haptics=v);_save();}),
  ]));
  Widget _settings()=>_page(t('Impostazioni','Settings'),[
    _audioControls(),
    GamePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(t('Regole prossima partita','Next match rules'),style:const TextStyle(fontWeight:FontWeight.w800)),
      Wrap(spacing:8,children:[for(final p in _Preset.values)
        ChoiceChip(label:Text(_presetText(p)),selected:preset==p,onSelected:(_){setState(()=>preset=p);_save();})]),
      if(preset==_Preset.custom)..._customControls(),
    ])),
    Text(t('SlapCards deriva da Egyptian Mouse Pounce (GPLv3). Carte e gatti del nuovo tavolo sono disegnati in Flutter. Crediti e codice sorgente nel repository.',
      'SlapCards derives from Egyptian Mouse Pounce (GPLv3). The new table cards and cats are drawn in Flutter. Credits and source are in the repository.'),
      style:const TextStyle(color:Arcade.muted)),
    TextButton.icon(icon:const Icon(Icons.code),label:Text(t('Codice sorgente e crediti','Source code and credits')),
      onPressed:()async{try{await launchUrl(Uri.parse(AppIdentity.repository));}catch(_){}}),
    if(widget.adProvider!=null)widget.adProvider!.privacyOptions(context),
    TextButton.icon(icon:const Icon(Icons.star_outline_rounded),label:Text(t('Valuta SlapCards','Rate SlapCards')),onPressed:_rateApp),
    if(versionLabel.isNotEmpty)Text('${t('Versione','Version')} $versionLabel',textAlign:TextAlign.center,style:const TextStyle(color:Arcade.muted)),
    TextButton(onPressed:()=>showLicensePage(context:context,applicationName:AppIdentity.name),
      child:Text(t('Licenze software','Software licenses'))),
  ]);
  Widget _pause()=>GamePanel(child:Column(mainAxisSize:MainAxisSize.min,children:[
    const Icon(Icons.pause_circle_outline_rounded,color:Arcade.gold,size:46),
    Text(t('Partita in pausa','Match paused'),style:Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height:14),
    SizedBox(width:double.infinity,child:ArcadeButton(label:t('Riprendi','Resume'),icon:Icons.play_arrow_rounded,
      onPressed:()=>match?.resume())),
    const SizedBox(height:8),
    _audioControls(),
    const SizedBox(height:8),
    TextButton(onPressed:()=>_confirmExit(restart:true),child:Text(t('Ricomincia','Restart'))),
    TextButton(onPressed:()=>_confirmExit(),child:Text(t('Esci dalla partita','Leave match'))),
  ]));
  Widget _rulesPage()=>_page(t('Regole','Rules'),[
    GamePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(t('Conquista tutte le carte','Win all the cards'),style:Theme.of(context).textTheme.titleLarge),
      const SizedBox(height:8),
      Text(t('Gira una carta quando è il tuo turno. Tocca SCHIAFFA quando le ultime carte formano una combinazione valida. Il primo schiaffo corretto prende il piatto.',
        'Play one card on your turn. Tap SLAP when the latest cards form a valid combination. The first valid slap wins the pile.')),
    ])),
    _example(t('Doppia','Double'),t('Due ranghi uguali consecutivi.','Two consecutive matching ranks.'),[Rank.seven,Rank.seven]),
    _example('Sandwich',t('Due ranghi uguali con una carta in mezzo. Attivo nelle regole classiche.','Matching ranks with one card between. Enabled in classic rules.'),[Rank.six,Rank.two,Rank.six]),
    _example(t('Sfida delle figure','Face-card challenge'),t('A: 4, K: 3, Q: 2, J: 1 tentativi. Rispondi con una figura o un asso, altrimenti il piatto va all’avversario.','A: 4, K: 3, Q: 2, J: 1 chances. Respond with a face card or ace or the opponent wins the pile.'),[Rank.ace,Rank.king,Rank.queen,Rank.jack]),
    GamePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(t('Schiaffo errato','Wrong slap'),style:Theme.of(context).textTheme.titleLarge),
      Text(t('Nelle regole classiche perdi una carta. Se non hai carte puoi ancora rientrare con uno schiaffo corretto.','Classic rules cost one card. If you have no cards you can still slap back in.')),
    ])),
    GamePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(t('Varianti personalizzate','Custom variants'),style:Theme.of(context).textTheme.titleLarge),
      for(final r in RuleVariation.values)Padding(padding:const EdgeInsets.only(top:10),child:Text(_ruleText(r))),
    ])),
    ArcadeButton(label:t('Prova il tutorial','Try tutorial'),icon:Icons.school_outlined,onPressed:(){
      tutorialReturn=_Screen.rules;_navigate(_Screen.tutorial);
    }),
  ]);
  Widget _example(String title,String description,List<Rank> ranks)=>GamePanel(child:Column(
    crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:Theme.of(context).textTheme.titleLarge),
      const SizedBox(height:8),Text(description),const SizedBox(height:12),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:[
        for(var i=0;i<ranks.length;i++)Flexible(child:Padding(padding:const EdgeInsets.all(4),
          child:SizedBox(width:62,child:ArcadeCard(card:PlayingCard(ranks[i],Suit.values[i%4]))))),
      ]),
    ]));
  Widget _result(){
    final m=match!;
    final won=m.local||m.winner==0;
    final best=m.bestMs[m.local?m.winner!:0];
    final p=m.local?m.winner!:0;
    return _page('',[
      Center(child:ArcadeCat(size:130,variant:variant,mood:m.local?CatMood.happy:won?CatMood.upset:CatMood.happy,eventId:m.eventId)),
      Center(child:Text(m.local?t('Vince il giocatore ${m.winner!+1}!','Player ${m.winner!+1} wins!'):
        won?t('Hai vinto!','You won!'):t('Hai perso!','You lost!'),
        style:Theme.of(context).textTheme.headlineLarge)),
      Center(child:Text(m.local||m.winner==0?t('${m.deckSize} carte conquistate','${m.deckSize} cards won'):
        t('Il gatto ha conquistato ${m.deckSize} carte','The cat won all ${m.deckSize} cards'),style:const TextStyle(color:Arcade.gold))),
      GamePanel(child:Column(children:[
        _stat(t('Schiaffi corretti','Correct slaps'),'${m.correct[p]}'),
        const Divider(),_stat(t('Errori','Mistakes'),'${m.wrong[p]}'),
        const Divider(),_stat(t('Miglior tempo','Best reaction'),best==null?'—':'$best ms'),
        const Divider(),_stat(t('Durata','Duration'),'${m.elapsed.elapsed.inMinutes}:${(m.elapsed.elapsed.inSeconds%60).toString().padLeft(2,'0')}'),
      ])),
      ArcadeButton(label:t('Rigioca','Rematch'),icon:Icons.replay_rounded,onPressed:_start),
      ArcadeButton(label:t('Cambia opzioni','Change options'),color:Arcade.felt,onPressed:()=>_navigate(_Screen.setup)),
      TextButton(onPressed:_exitMatch,child:Text(t('Torna al menu','Main menu'))),
      if(!m.local)_adSlot(AdPlacement.resultFooter),
    ],back:false);
  }
  Widget _stat(String name,String value)=>Row(children:[Expanded(child:Text(name)),
    Text(value,style:const TextStyle(fontWeight:FontWeight.w900,color:Arcade.gold))]);
  Widget _stats()=>_page(t('Statistiche','Stats'),[
    GamePanel(child:Column(children:[
      _stat(t('Partite contro CPU','CPU matches'),'$completed'),const Divider(),
      _stat(t('Vittorie','Wins'),'$wins'),const Divider(),
      _stat(t('Partite locali','Local matches'),'$localCompleted'),const Divider(),
      _stat(t('Record di reazione','Reaction record'),record==null?'—':'$record ms'),
    ])),
  ]);
}
abstract class PlayingCardPlaceholder {
  static final sevenHeart=PlayingCard(Rank.seven,Suit.hearts);
  static final sevenSpade=PlayingCard(Rank.seven,Suit.spades);
}
