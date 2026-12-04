
import 'package:material_ui/material_ui.dart';

enum AdPlacement { homeFooter, resultFooter }

/// An adapter owns consent, loading, labeling and disposal. A null adapter or
/// unloaded banner consumes no layout space. The base app has no AdMob SDK.
abstract class AdPlacementProvider {
  Widget? banner(BuildContext context,AdPlacement placement);
  Widget privacyOptions(BuildContext context)=>const SizedBox.shrink();
}

class AdsPolicy {
  static const minimumCompletedMatches=3;
  static bool allowed(AdPlacement placement,{required bool tutorialComplete,
    required int completed,required bool foreground,required bool reviewing,
    required double width,required double height}) =>
    tutorialComplete && foreground && !reviewing && width>=320 && height>=600 &&
      completed>=minimumCompletedMatches;
}

class SafeAdSlot extends StatelessWidget {
  const SafeAdSlot({super.key,required this.placement,required this.provider,
    required this.tutorialComplete,required this.completed,required this.foreground,
    required this.reviewing});
  final AdPlacement placement;
  final AdPlacementProvider? provider;
  final bool tutorialComplete,foreground,reviewing;
  final int completed;
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,constraints){
    final size=MediaQuery.sizeOf(context);
    if(provider==null||!AdsPolicy.allowed(placement,tutorialComplete:tutorialComplete,
      completed:completed,foreground:foreground,reviewing:reviewing,
      width:constraints.maxWidth,height:size.height))return const SizedBox.shrink();
    return provider!.banner(context,placement)??const SizedBox.shrink();
  });
}

/// Only mount this frame when an actual banner has loaded.
class LoadedAdFrame extends StatelessWidget {
  const LoadedAdFrame({super.key,required this.child});
  final Widget child;
  @override Widget build(BuildContext context)=>Padding(
    padding:const EdgeInsets.only(top:28,bottom:8),
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Divider(),const SizedBox(height:8),
      Text(Localizations.localeOf(context).languageCode=='it'?'Pubblicità':'Advertisement',
        style:Theme.of(context).textTheme.labelSmall),
      const SizedBox(height:6),Center(child:child),
    ]),
  );
}
