import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'game.dart';
import 'match_controller.dart';

abstract class Arcade {
  static const bg = Color(0xff192b37);
  static const surface = Color(0xff243c44);
  static const felt = Color(0xff205a46);
  static const deepFelt = Color(0xff102d29);
  static const coral = Color(0xffc33c2e);
  static const gold = Color(0xffd5b67b);
  static const cream = Color(0xfffff3db);
  static const muted = Color(0xffbbcfce);
  static const green = Color(0xff78d6a0);
  static ThemeData get theme => ThemeData(
    useMaterial3: true, brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    colorScheme: const ColorScheme.dark(primary: gold, secondary: green,
      surface: surface, onSurface: cream, error: Color(0xffff8780)),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -.8),
      headlineMedium: TextStyle(fontWeight: FontWeight.w800),
      titleLarge: TextStyle(fontWeight: FontWeight.w800),
      titleMedium: TextStyle(fontWeight: FontWeight.w700),
    ),
    dividerColor: const Color(0xff486063),
  );
}
String tr(BuildContext context, String it, String en) =>
    Localizations.localeOf(context).languageCode == 'it' ? it : en;

class ArcadeButton extends StatefulWidget {
  const ArcadeButton({super.key, required this.label, required this.onPressed,
    this.icon, this.color = Arcade.coral, this.compact = false, this.immediate = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final bool compact, immediate;
  @override
  State<ArcadeButton> createState() => _ArcadeButtonState();
}
class _ArcadeButtonState extends State<ArcadeButton> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final active = widget.onPressed != null;
    final color = active ? widget.color : Arcade.surface;
    final ink = color == Arcade.gold ? Arcade.bg : Arcade.cream;
    final duration = MediaQuery.disableAnimationsOf(context) ?
        Duration.zero : const Duration(milliseconds: 85);
    return Semantics(button:true, enabled:active,
      onTap:widget.immediate ? widget.onPressed : null,
      child: Listener(
      onPointerDown: active ? (_) {
        setState(() => pressed = true);
        if(widget.immediate) widget.onPressed?.call();
      } : null,
      onPointerUp: (_) => setState(() => pressed = false),
      onPointerCancel: (_) => setState(() => pressed = false),
      child: AnimatedContainer(
        duration: duration, curve: Curves.easeOut,
        padding: const EdgeInsets.only(bottom: 5),
        decoration: BoxDecoration(color: Color.lerp(color, Colors.black, .32),
          borderRadius: BorderRadius.circular(17)),
        child: AnimatedSlide(curve: Curves.easeOutCubic, offset: pressed && active ? const Offset(0,.065) : Offset.zero,
          duration:duration,child:AnimatedScale(scale: pressed && active ? .98 : 1,
          duration: duration,
          child: Material(color: color, borderRadius: BorderRadius.circular(16),
            child: InkWell(onTap: widget.immediate ? null : widget.onPressed,
              borderRadius: BorderRadius.circular(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: widget.compact ? 48 : 56),
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min, children: [
                      if (widget.icon != null) ...[
                        Icon(widget.icon, size: 22, color: active ? ink : Arcade.muted),
                        const SizedBox(width: 8),
                      ],
                      Flexible(child: Text(widget.label, textAlign: TextAlign.center,
                        style: TextStyle(color: active ? ink : Arcade.muted,
                          fontWeight: FontWeight.w800, fontSize: widget.compact ? 15 : 17))),
                    ])),
              ),
            ),
          ),
        ),
      )),
    ));
  }
}

class GamePanel extends StatelessWidget {
  const GamePanel({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Material(
    color: Arcade.surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.white10)),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

String rankLabel(Rank rank) => rank == Rank.ten ? '10' : rank.asciiChar;
String suitLabel(Suit suit) => switch(suit) {
  Suit.clubs => '♣', Suit.diamonds => '♦', Suit.hearts => '♥', Suit.spades => '♠',
};
String cardLabel(PlayingCard card) => '${rankLabel(card.rank)}${suitLabel(card.suit)}';

/// Fully synchronous card face: no bitmap decode, no blank first frame.
class ArcadeCard extends StatelessWidget {
  const ArcadeCard({super.key, required this.card, this.back = false});
  final PlayingCard card;
  final bool back;
  @override
  Widget build(BuildContext context) {
    final red = card.suit == Suit.hearts || card.suit == Suit.diamonds;
    final ink = red ? const Color(0xffb52c32) : Arcade.bg;
    return Semantics(label: back ? tr(context,'Carta coperta','Face-down card') : cardLabel(card),
      child: AspectRatio(aspectRatio: .70,
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth;
          return DecoratedBox(
            decoration: BoxDecoration(color: back ? Arcade.bg : Arcade.cream,
              border: Border.all(color: back ? Arcade.gold : const Color(0xffdfd0b6)),
              borderRadius: BorderRadius.circular(w * .09),
              boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 3))]),
            child: back ? Center(child: Icon(Icons.pets, color: Arcade.gold, size: w * .42)) :
              Stack(children: [
                Positioned(top: w*.055, left: w*.075,
                  child: _Corner(rank: rankLabel(card.rank), suit: suitLabel(card.suit), ink: ink, size: w*.23)),
                Center(child: Column(mainAxisSize:MainAxisSize.min,children:[
                  Text(rankLabel(card.rank), textScaler:TextScaler.noScaling,
                    style:TextStyle(fontSize:w*.42,height:.95,color:ink,fontWeight:FontWeight.w900)),
                  Text(suitLabel(card.suit),textScaler:TextScaler.noScaling,
                    style:TextStyle(fontSize:w*.37,height:1,color:ink,fontWeight:FontWeight.w700)),
                ])),
                Positioned(bottom: w*.055, right: w*.075,
                  child: RotatedBox(quarterTurns: 2,
                    child: _Corner(rank: rankLabel(card.rank), suit: suitLabel(card.suit), ink: ink, size: w*.23))),
              ]),
          );
        }),
      ),
    );
  }
}
class _Corner extends StatelessWidget {
  const _Corner({required this.rank, required this.suit, required this.ink, required this.size});
  final String rank, suit;
  final Color ink;
  final double size;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Text(rank, textScaler:TextScaler.noScaling, style: TextStyle(color: ink, fontSize: size, height: 1, fontWeight: FontWeight.w900)),
    Text(suit, textScaler:TextScaler.noScaling, style: TextStyle(color: ink, fontSize: size*.78, height: 1)),
  ]);
}

/// Original vector mascot, drawn at any resolution. Expressions are driven by
/// the match event; no animated background, image decoding or external asset.
class ArcadeCat extends StatelessWidget {
  const ArcadeCat({super.key, this.mood = CatMood.idle, this.eventId = 0,
    this.size = 94, this.variant = 0});
  final CatMood mood;
  final int eventId, variant;
  final double size;
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Semantics(label: tr(context,'Gatto avversario','Cat opponent'),
      child: TweenAnimationBuilder<double>(
        key: ValueKey('$eventId-${mood.name}'),
        tween: Tween(begin: reduced ? 1 : 0, end: 1),
        duration: Duration(milliseconds: reduced ? 0 : 360),
        builder: (_, t, __) {
          final wave = math.sin(t * math.pi);
          final lift = mood == CatMood.happy ? -7 * wave : mood == CatMood.alert ? -3 * wave : 0.0;
          final turn = mood == CatMood.upset ? math.sin(t*math.pi*4)*.06*(1-t) : 0.0;
          return Transform.translate(offset: Offset(0,lift), child:
            Transform.rotate(angle: turn, child: RepaintBoundary(child: CustomPaint(
              size: Size(size, size), painter: _CatPainter(mood, variant, wave)))));
        },
      ),
    );
  }
}
class _CatPainter extends CustomPainter {
  _CatPainter(this.mood, this.variant, this.wave);
  final CatMood mood;
  final int variant;
  final double wave;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width/100,size.height/100);
    final fur = [const Color(0xffe6a459), const Color(0xff9aaab8),
      const Color(0xffc78d7b), const Color(0xfff2d5a5)][variant % 4];
    const dark = Color(0xff26323b);
    final p = Paint()..isAntiAlias = true;
    void oval(Rect r, Color c) {p.color=c; canvas.drawOval(r,p);}
    void path(Path a, Color c) {p.color=c; canvas.drawPath(a,p);}
    oval(const Rect.fromLTWH(16,87,68,9),Colors.black26);
    oval(const Rect.fromLTWH(19,53,62,40),fur);
    path(Path()..moveTo(18,37)..lineTo(17,7)..quadraticBezierTo(19,3,23,7)..lineTo(43,23)..close(),fur);
    path(Path()..moveTo(82,37)..lineTo(83,7)..quadraticBezierTo(81,3,77,7)..lineTo(57,23)..close(),fur);
    path(Path()..moveTo(23,25)..lineTo(23,13)..lineTo(36,25)..close(),const Color(0xffdf817d));
    path(Path()..moveTo(77,25)..lineTo(77,13)..lineTo(64,25)..close(),const Color(0xffdf817d));
    oval(const Rect.fromLTWH(11,20,78,56),fur);
    if (variant == 1) {
      oval(const Rect.fromLTWH(12,31,20,30),dark.withValues(alpha: .22));
      oval(const Rect.fromLTWH(68,31,20,30),dark.withValues(alpha: .22));
    } else if (variant == 2) {
      path(Path()..moveTo(28,27)..quadraticBezierTo(49,12,65,28)..quadraticBezierTo(62,37,48,42)..close(),Arcade.cream.withValues(alpha: .8));
    }
    if (variant == 0 || variant == 3) {
      for (final x in [39.0,50.0,61.0]) {
        path(Path()..moveTo(x-3,21)..lineTo(x,32)..lineTo(x+3,21)..close(),dark.withValues(alpha: .28));
      }
    }
    oval(const Rect.fromLTWH(34,49,32,22),Arcade.cream);
    for(final x in [31.0,69.0]) {
      if(mood == CatMood.happy) {
        p..color=dark..style=PaintingStyle.stroke..strokeWidth=3..strokeCap=StrokeCap.round;
        canvas.drawArc(Rect.fromCenter(center:Offset(x,44),width:15,height:12),math.pi,math.pi,false,p);
        p.style=PaintingStyle.fill;
      } else {
        oval(Rect.fromCenter(center:Offset(x,43),width:15,height:mood==CatMood.alert?19:13),Arcade.cream);
        oval(Rect.fromCenter(center:Offset(x,43),width:7,height:11),dark);
        oval(Rect.fromCenter(center:Offset(x-1.6,40),width:3,height:3),Colors.white);
        if(mood==CatMood.upset) {
          p..color=dark..strokeWidth=3..strokeCap=StrokeCap.round;
          canvas.drawLine(Offset(x-6,34.0+(x<50?0.0:4.0)),Offset(x+6,34.0+(x<50?4.0:0.0)),p);
        }
      }
      oval(Rect.fromCenter(center:Offset(x+(x<50?-7:7),54),width:8,height:4),const Color(0xffd98679));
    }
    path(Path()..moveTo(45,52)..quadraticBezierTo(50,49,55,52)..lineTo(50,57)..close(),const Color(0xff9e4f54));
    p..color=dark..style=PaintingStyle.stroke..strokeWidth=1.8..strokeCap=StrokeCap.round;
    if(mood==CatMood.upset) {
      canvas.drawArc(const Rect.fromLTWH(44,59,12,8),math.pi,math.pi,false,p);
    } else {
      canvas.drawArc(const Rect.fromLTWH(42,53,8,10),0,math.pi*.9,false,p);
      canvas.drawArc(const Rect.fromLTWH(50,53,8,10),0,math.pi,false,p);
    }
    p.style=PaintingStyle.fill;
    for(final x in [33.0,67.0]) {
      oval(Rect.fromCenter(center:Offset(x,83-(mood==CatMood.happy?wave*3:0)),width:21,height:15),fur);
      oval(Rect.fromCenter(center:Offset(x,86),width:12,height:5),Arcade.cream);
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _CatPainter old) =>
    old.mood!=mood || old.variant!=variant || old.wave!=wave;
}

String reasonText(BuildContext c, SlapReason? reason) => switch(reason) {
  SlapReason.pair => tr(c,'Doppia!','Double!'),
  SlapReason.sandwich => 'Sandwich!',
  SlapReason.sameSuit => tr(c,'Stesso seme!','Same suit!'),
  SlapReason.run => tr(c,'Scala!','Run!'),
  SlapReason.sumTen => tr(c,'Somma 10!','Sum of ten!'),
  SlapReason.marriage => tr(c,'Matrimonio!','Marriage!'),
  SlapReason.divorce => tr(c,'Divorzio!','Divorce!'),
  null => tr(c,'Schiaffo!','Slap!'),
};
