import 'package:flutter/material.dart';

enum AdPlacement { homeFooter, resultFooter }
/// An adapter can return a consented, loaded banner; null means no ad and no
/// reserved space. Default GPL/F-Droid-compatible distribution has no adapter.
abstract class AdPlacementProvider {
  Widget? banner(BuildContext context,AdPlacement placement);
}
class AdsPolicy {
  static const minimumCompletedMatches=3;
  static bool allowed(AdPlacement placement,{required bool tutorialComplete,
    required int completed,required bool foreground,required bool reviewing,
    required double width,required double height}) =>
    tutorialComplete && foreground && !reviewing && width>=320 && height>=600 &&
      (placement==AdPlacement.homeFooter||completed>=minimumCompletedMatches);
}
class SafeAdSlot extends StatelessWidget {
  const SafeAdSlot({super.key,required this.placement,required this.provider,
    required this.tutorialComplete,required this.completed,required this.foreground,
    required this.reviewing});
  final AdPlacement placement;
  final AdPlacementProvider? provider;
  final bool tutorialComplete,foreground,reviewing;
  final int completed;
  @override Widget build(BuildContext context){
    final size=MediaQuery.sizeOf(context);
    if(provider==null||!AdsPolicy.allowed(placement,tutorialComplete:tutorialComplete,
      completed:completed,foreground:foreground,reviewing:reviewing,
      width:size.width,height:size.height))return const SizedBox.shrink();
    final ad=provider!.banner(context,placement);
    if(ad==null)return const SizedBox.shrink();
    return Padding(padding:const EdgeInsets.only(top:24,bottom:8),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Divider(),const SizedBox(height:8),
        Text(Localizations.localeOf(context).languageCode=='it'?'Pubblicità':'Advertisement',
          style:Theme.of(context).textTheme.labelSmall),
        const SizedBox(height:6),Center(child:ad),
      ]));
  }
}
