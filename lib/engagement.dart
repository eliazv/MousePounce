import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class AppIdentity {
  static const name = 'SlapCards';
  static const storeId = '6756782906';
  static const packageId = 'com.eliazavatta.slapcards';
  static const repository = 'https://github.com/eliazv/MousePounce';
}
/// Eligibility is based on experience, not wins, losses or ratings.
class ReviewPolicy {
  static const minimumMatches = 3;
  static const minimumAge = Duration(days:2);
  static const cooldown = Duration(days:90);
  static bool eligible({required DateTime now,required DateTime firstUse,
    required int completed,DateTime? lastAttempt}) =>
    completed>=minimumMatches && now.difference(firstUse)>=minimumAge &&
    (lastAttempt==null||now.difference(lastAttempt)>=cooldown);
}

class ReviewService {
  ReviewService(this.prefs,{this.enabled=true});
  final SharedPreferences prefs;
  final bool enabled;
  bool _busy=false;
  static const firstKey='review.firstUseMs';
  static const lastKey='review.lastAttemptMs';
  bool get supported => enabled && !kIsWeb &&
    (defaultTargetPlatform==TargetPlatform.android||defaultTargetPlatform==TargetPlatform.iOS);
  Future<void> initialize()async{
    if(!prefs.containsKey(firstKey)){
      await prefs.setInt(firstKey,DateTime.now().millisecondsSinceEpoch);
    }
  }
  Future<void> maybeRequest({required int completed,required bool Function() stillSafe})async{
    if(!supported||_busy||!stillSafe())return;
    _busy=true;
    try{
      final now=DateTime.now();
      final first=prefs.getInt(firstKey);
      final last=prefs.getInt(lastKey);
      if(first==null||!ReviewPolicy.eligible(now:now,firstUse:DateTime.fromMillisecondsSinceEpoch(first),
        completed:completed,lastAttempt:last==null?null:DateTime.fromMillisecondsSinceEpoch(last)))return;
      final review=InAppReview.instance;
      if(!await review.isAvailable()||!stillSafe())return;
      // This is an attempt, not a confirmed dialog or submitted review.
      await prefs.setInt(lastKey,now.millisecondsSinceEpoch);
      if(stillSafe())await review.requestReview();
    }catch(_){/* Store integration must never block gameplay. */}
    finally{_busy=false;}
  }
  Future<bool> openListing()async{
    if(!supported)return false;
    try{
      await InAppReview.instance.openStoreListing(appStoreId:AppIdentity.storeId);
      return true;
    }catch(_){return false;}
  }
}
