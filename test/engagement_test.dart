import 'package:flutter_test/flutter_test.dart';
import 'package:slapcards/engagement.dart';
import 'package:slapcards/ad_placements.dart';

void main(){
  final now=DateTime.utc(2026,12,5);
  bool review(int games,int age,{int? cooldown})=>ReviewPolicy.eligible(now:now,
    firstUse:now.subtract(Duration(days:age)),completed:games,
    lastAttempt:cooldown==null?null:now.subtract(Duration(days:cooldown)));
  test('review requires experience, age and cooldown',(){
    expect(review(2,7),false);expect(review(3,1),false);
    expect(review(3,2),true);expect(review(5,100,cooldown:89),false);
    expect(review(5,100,cooldown:90),true);
  });
  test('ad placement is excluded on first run, small screen and during review',(){
    bool allowed(AdPlacement p,{bool learned=true,int games=3,bool fg=true,bool review=false,double height=800})=>
      AdsPolicy.allowed(p,tutorialComplete:learned,completed:games,foreground:fg,reviewing:review,width:390,height:height);
    expect(allowed(AdPlacement.homeFooter,learned:false),false);
    expect(allowed(AdPlacement.homeFooter,height:400),false);
    expect(allowed(AdPlacement.homeFooter,review:true),false);
    expect(allowed(AdPlacement.homeFooter,fg:false),false);
    expect(allowed(AdPlacement.homeFooter,games:2),false);
    expect(allowed(AdPlacement.resultFooter,games:2),false);
    expect(allowed(AdPlacement.resultFooter),true);
  });
}
