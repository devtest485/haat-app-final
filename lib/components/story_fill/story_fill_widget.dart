import '/flutter_flow/flutter_flow_animations.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'story_fill_model.dart';
export 'story_fill_model.dart';

/// The active segment of a story progress bar: fills over six seconds, then
/// runs onFilled.
class StoryFillWidget extends StatefulWidget {
  const StoryFillWidget({
    super.key,
    this.tone,
    required this.onFilled,
  });

  final String? tone;
  final Future Function()? onFilled;

  @override
  State<StoryFillWidget> createState() => _StoryFillWidgetState();
}

class _StoryFillWidgetState extends State<StoryFillWidget>
    with TickerProviderStateMixin {
  late StoryFillModel _model;

  final animationsMap = <String, AnimationInfo>{};

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => StoryFillModel());

    // On component load action.
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(
        Duration(
          milliseconds: 6000,
        ),
      );
      await widget.onFilled?.call();
    });

    animationsMap.addAll({
      'containerOnPageLoadAnimation': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          MoveEffect(
            curve: Curves.linear,
            delay: 0.0.ms,
            duration: 6000.0.ms,
            begin: Offset(-80.0, 0.0),
            end: Offset(0.0, 0.0),
          ),
        ],
      ),
    });
    setupAnimations(
      animationsMap.values.where((anim) =>
          anim.trigger == AnimationTrigger.onActionTrigger ||
          !anim.applyInitialState),
      this,
    );
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2.0),
      child: Container(
        width: double.infinity,
        height: 3.0,
        decoration: BoxDecoration(
          color:
              widget!.tone == 'light' ? Color(0x1F000000) : Color(0x4DFFFFFF),
          borderRadius: BorderRadius.circular(2.0),
        ),
        child: Container(
          width: double.infinity,
          height: 3.0,
          decoration: BoxDecoration(
            color: widget!.tone == 'light' ? Colors.black : Colors.white,
          ),
        ).animateOnPageLoad(animationsMap['containerOnPageLoadAnimation']!),
      ),
    );
  }
}
