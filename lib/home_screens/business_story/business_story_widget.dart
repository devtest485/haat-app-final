import '/components/story_fill/story_fill_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_animations.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:math';
import 'dart:ui';
import '/flutter_flow/custom_functions.dart' as functions;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'business_story_model.dart';
export 'business_story_model.dart';

class BusinessStoryWidget extends StatefulWidget {
  const BusinessStoryWidget({
    super.key,
    this.stories,
    int? initialIndex,
  }) : this.initialIndex = initialIndex ?? 0;

  final List<dynamic>? stories;
  final int initialIndex;

  @override
  State<BusinessStoryWidget> createState() => _BusinessStoryWidgetState();
}

class _BusinessStoryWidgetState extends State<BusinessStoryWidget>
    with TickerProviderStateMixin {
  late BusinessStoryModel _model;

  final animationsMap = <String, AnimationInfo>{};

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => BusinessStoryModel());

    animationsMap.addAll({
      'containerOnPageLoadAnimation1': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          RotateEffect(
            curve: Curves.linear,
            delay: 0.0.ms,
            duration: 1.0.ms,
            begin: 0.011,
            end: 0.011,
          ),
        ],
      ),
      'containerOnPageLoadAnimation2': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          RotateEffect(
            curve: Curves.linear,
            delay: 0.0.ms,
            duration: 1.0.ms,
            begin: -0.017,
            end: -0.017,
          ),
        ],
      ),
      'containerOnPageLoadAnimation3': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          RotateEffect(
            curve: Curves.linear,
            delay: 0.0.ms,
            duration: 1.0.ms,
            begin: 0.017,
            end: 0.017,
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
    context.watch<FFAppState>();

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).primaryBackground,
      ),
      child: Builder(
        builder: (context) {
          final story = widget!.stories?.toList() ?? [];

          return Container(
            width: double.infinity,
            height: double.infinity,
            child: PageView.builder(
              controller: _model.pageViewController ??= PageController(
                  initialPage: max(
                      0,
                      min(
                          valueOrDefault<int>(
                            widget!.initialIndex,
                            0,
                          ),
                          story.length - 1))),
              scrollDirection: Axis.horizontal,
              itemCount: story.length,
              itemBuilder: (context, storyIndex) {
                final storyItem = story[storyIndex];
                return Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      decoration: BoxDecoration(
                        color: functions.notificationText(storyItem, 'tone',
                                    FFAppState().languageCode) ==
                                'light'
                            ? Colors.white
                            : Colors.black,
                      ),
                    ),
                    if (getJsonField(
                          storyItem,
                          r'''$.imagePath''',
                        ) !=
                        null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(0.0),
                        child: Image.network(
                          functions.bannerImageUrl(
                              getJsonField(
                                storyItem,
                                r'''$.imagePath''',
                              ).toString(),
                              FFDevEnvironmentValues().baseURL),
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Image.asset(
                            'assets/images/error_image.png',
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    Padding(
                      padding:
                          EdgeInsetsDirectional.fromSTEB(20.0, 0.0, 20.0, 0.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            decoration: BoxDecoration(),
                            child: Column(
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                      0.0, 67.0, 0.0, 0.0),
                                  child: Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(),
                                    child: Builder(
                                      builder: (context) {
                                        final bar =
                                            widget!.stories?.toList() ?? [];

                                        return Row(
                                          mainAxisSize: MainAxisSize.max,
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: List.generate(bar.length,
                                              (barIndex) {
                                            final barItem = bar[barIndex];
                                            return Expanded(
                                              child: Stack(
                                                children: [
                                                  if (barIndex != storyIndex)
                                                    Container(
                                                      width: double.infinity,
                                                      height: 3.0,
                                                      decoration: BoxDecoration(
                                                        color: () {
                                                          if ((barIndex <
                                                                  storyIndex) &&
                                                              (functions.notificationText(
                                                                      storyItem,
                                                                      'tone',
                                                                      FFAppState()
                                                                          .languageCode) ==
                                                                  'light')) {
                                                            return Colors.black;
                                                          } else if (barIndex <
                                                              storyIndex) {
                                                            return Colors.white;
                                                          } else if (functions
                                                                  .notificationText(
                                                                      storyItem,
                                                                      'tone',
                                                                      FFAppState()
                                                                          .languageCode) ==
                                                              'light') {
                                                            return Color(
                                                                0x1F000000);
                                                          } else {
                                                            return Color(
                                                                0x4DFFFFFF);
                                                          }
                                                        }(),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(2.0),
                                                      ),
                                                    ),
                                                  if (barIndex == storyIndex)
                                                    StoryFillWidget(
                                                      key: Key(
                                                          'Keyxei_${barIndex}_of_${bar.length}'),
                                                      tone: functions
                                                          .notificationText(
                                                              storyItem,
                                                              'tone',
                                                              FFAppState()
                                                                  .languageCode),
                                                      onFilled: () async {
                                                        if (_model
                                                                .pageViewCurrentIndex ==
                                                            storyIndex) {
                                                          if (functions
                                                              .isNotLastItem(
                                                                  storyIndex,
                                                                  widget!
                                                                      .stories!
                                                                      .length)!) {
                                                            await _model
                                                                .pageViewController
                                                                ?.nextPage(
                                                              duration: Duration(
                                                                  milliseconds:
                                                                      300),
                                                              curve:
                                                                  Curves.ease,
                                                            );
                                                          } else {
                                                            context.safePop();
                                                          }
                                                        }
                                                      },
                                                    ),
                                                ],
                                              ),
                                            );
                                          }).divide(SizedBox(width: 6.0)),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                      0.0, 30.0, 0.0, 0.0),
                                  child: Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.max,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          decoration: BoxDecoration(),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.max,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisSize: MainAxisSize.max,
                                                mainAxisAlignment:
                                                    (FFMainAxisAlignment
                                                            .spaceBetween)
                                                        .flutterValue,
                                                children: [
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    children: [
                                                      if (functions
                                                              .notificationText(
                                                                  storyItem,
                                                                  'tone',
                                                                  FFAppState()
                                                                      .languageCode) !=
                                                          'light')
                                                        ClipRRect(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                                      0.0),
                                                          child:
                                                              SvgPicture.asset(
                                                            'assets/images/hattLogo.svg',
                                                            width: 52.0,
                                                            height: 18.0,
                                                            fit: BoxFit.contain,
                                                          ),
                                                        ),
                                                      if (functions
                                                              .notificationText(
                                                                  storyItem,
                                                                  'tone',
                                                                  FFAppState()
                                                                      .languageCode) ==
                                                          'light')
                                                        ClipRRect(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                                      0.0),
                                                          child:
                                                              SvgPicture.asset(
                                                            'assets/images/hattLogoDark.svg',
                                                            width: 52.0,
                                                            height: 18.0,
                                                            fit: BoxFit.contain,
                                                          ),
                                                        ),
                                                      Text(
                                                        FFAppState().languageCode ==
                                                                'ar'
                                                            ? 'كيف كان أسبوعك'
                                                            : 'How was your week',
                                                        style: FlutterFlowTheme
                                                                .of(context)
                                                            .bodyMedium
                                                            .override(
                                                              font: GoogleFonts
                                                                  .montserrat(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                fontStyle: FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .fontStyle,
                                                              ),
                                                              color: functions.notificationText(
                                                                          storyItem,
                                                                          'tone',
                                                                          FFAppState()
                                                                              .languageCode) ==
                                                                      'light'
                                                                  ? Colors.black
                                                                  : Colors
                                                                      .white,
                                                              fontSize: 16.0,
                                                              letterSpacing:
                                                                  0.0,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              fontStyle:
                                                                  FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .fontStyle,
                                                            ),
                                                      ),
                                                    ].divide(
                                                        SizedBox(width: 8.0)),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      context.safePop();
                                                    },
                                                    child: Icon(
                                                      Icons.close_rounded,
                                                      color: functions.notificationText(
                                                                  storyItem,
                                                                  'tone',
                                                                  FFAppState()
                                                                      .languageCode) ==
                                                              'light'
                                                          ? Colors.black
                                                          : Colors.white,
                                                      size: 22.0,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ].divide(SizedBox(height: 9.0)),
                                          ),
                                        ),
                                      ].divide(SizedBox(height: 24.0)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              child: Stack(
                                alignment: AlignmentDirectional(0.0, 0.0),
                                children: [
                                  if ((getJsonField(
                                            storyItem,
                                            r'''$.photos[0]''',
                                          ) !=
                                          null) &&
                                      (getJsonField(
                                            storyItem,
                                            r'''$.photos[1]''',
                                          ) ==
                                          null))
                                    Align(
                                      alignment: AlignmentDirectional(0.0, 0.0),
                                      child: ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(22.0),
                                        child: Container(
                                          width: 148.0,
                                          height: 188.0,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            boxShadow: [
                                              BoxShadow(
                                                blurRadius: 28.0,
                                                color: Color(0x24000000),
                                                offset: Offset(
                                                  0.0,
                                                  10.0,
                                                ),
                                              )
                                            ],
                                            borderRadius:
                                                BorderRadius.circular(22.0),
                                            border: Border.all(
                                              color: Color(0x14000000),
                                              width: 1.0,
                                            ),
                                          ),
                                          child: Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    8.0, 8.0, 8.0, 8.0),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(16.0),
                                              child: Image.network(
                                                functions.bannerImageUrl(
                                                    getJsonField(
                                                      storyItem,
                                                      r'''$.photos[0]''',
                                                    ).toString(),
                                                    FFDevEnvironmentValues()
                                                        .baseURL),
                                                width: double.infinity,
                                                height: double.infinity,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ).animateOnPageLoad(animationsMap[
                                          'containerOnPageLoadAnimation1']!),
                                    ),
                                  if (getJsonField(
                                        storyItem,
                                        r'''$.photos[1]''',
                                      ) !=
                                      null)
                                    Align(
                                      alignment:
                                          AlignmentDirectional(-0.55, 0.1),
                                      child: ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(22.0),
                                        child: Container(
                                          width: 148.0,
                                          height: 188.0,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            boxShadow: [
                                              BoxShadow(
                                                blurRadius: 28.0,
                                                color: Color(0x24000000),
                                                offset: Offset(
                                                  0.0,
                                                  10.0,
                                                ),
                                              )
                                            ],
                                            borderRadius:
                                                BorderRadius.circular(22.0),
                                            border: Border.all(
                                              color: Color(0x14000000),
                                              width: 1.0,
                                            ),
                                          ),
                                          child: Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    8.0, 8.0, 8.0, 8.0),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(16.0),
                                              child: Image.network(
                                                functions.bannerImageUrl(
                                                    getJsonField(
                                                      storyItem,
                                                      r'''$.photos[0]''',
                                                    ).toString(),
                                                    FFDevEnvironmentValues()
                                                        .baseURL),
                                                width: double.infinity,
                                                height: double.infinity,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ).animateOnPageLoad(animationsMap[
                                          'containerOnPageLoadAnimation2']!),
                                    ),
                                  if (getJsonField(
                                        storyItem,
                                        r'''$.photos[1]''',
                                      ) !=
                                      null)
                                    Align(
                                      alignment:
                                          AlignmentDirectional(0.55, -0.1),
                                      child: ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(22.0),
                                        child: Container(
                                          width: 148.0,
                                          height: 188.0,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            boxShadow: [
                                              BoxShadow(
                                                blurRadius: 28.0,
                                                color: Color(0x24000000),
                                                offset: Offset(
                                                  0.0,
                                                  10.0,
                                                ),
                                              )
                                            ],
                                            borderRadius:
                                                BorderRadius.circular(22.0),
                                            border: Border.all(
                                              color: Color(0x14000000),
                                              width: 1.0,
                                            ),
                                          ),
                                          child: Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    8.0, 8.0, 8.0, 8.0),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(16.0),
                                              child: Image.network(
                                                functions.bannerImageUrl(
                                                    getJsonField(
                                                      storyItem,
                                                      r'''$.photos[1]''',
                                                    ).toString(),
                                                    FFDevEnvironmentValues()
                                                        .baseURL),
                                                width: double.infinity,
                                                height: double.infinity,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ).animateOnPageLoad(animationsMap[
                                          'containerOnPageLoadAnimation3']!),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsetsDirectional.fromSTEB(
                                0.0, 0.0, 0.0, 28.0),
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(),
                              child: Column(
                                mainAxisSize: MainAxisSize.max,
                                crossAxisAlignment:
                                    (FFCrossAxisAlignment.start).flutterValue,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.max,
                                    crossAxisAlignment:
                                        (FFCrossAxisAlignment.end).flutterValue,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          valueOrDefault<String>(
                                            functions.notificationText(
                                                storyItem,
                                                'value',
                                                FFAppState().languageCode),
                                            '0',
                                          ),
                                          style: FlutterFlowTheme.of(context)
                                              .bodyMedium
                                              .override(
                                                font: GoogleFonts.montserrat(
                                                  fontWeight: FontWeight.bold,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                                color: functions.notificationText(
                                                            storyItem,
                                                            'tone',
                                                            FFAppState()
                                                                .languageCode) ==
                                                        'light'
                                                    ? Colors.black
                                                    : Colors.white,
                                                fontSize: 56.0,
                                                letterSpacing: -1.5,
                                                fontWeight: FontWeight.bold,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                                lineHeight: 1.05,
                                              ),
                                        ),
                                      ),
                                      Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            8.0, 0.0, 0.0, 6.0),
                                        child: Text(
                                          functions.notificationText(
                                              storyItem,
                                              'unit',
                                              FFAppState().languageCode)!,
                                          style: FlutterFlowTheme.of(context)
                                              .bodyMedium
                                              .override(
                                                font: GoogleFonts.montserrat(
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                                color: functions.notificationText(
                                                            storyItem,
                                                            'tone',
                                                            FFAppState()
                                                                .languageCode) ==
                                                        'light'
                                                    ? Colors.black
                                                    : Colors.white,
                                                fontSize: 22.0,
                                                letterSpacing: 0.0,
                                                fontWeight: FontWeight.w600,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    functions.notificationText(storyItem,
                                        'title', FFAppState().languageCode)!,
                                    style: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .override(
                                          font: GoogleFonts.montserrat(
                                            fontWeight: FontWeight.w600,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .bodyMedium
                                                    .fontStyle,
                                          ),
                                          color: functions.notificationText(
                                                      storyItem,
                                                      'tone',
                                                      FFAppState()
                                                          .languageCode) ==
                                                  'light'
                                              ? Colors.black
                                              : Colors.white,
                                          fontSize: 28.0,
                                          letterSpacing: -0.4,
                                          fontWeight: FontWeight.w600,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .bodyMedium
                                                  .fontStyle,
                                          lineHeight: 1.2,
                                        ),
                                  ),
                                  Padding(
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                        0.0, 14.0, 0.0, 0.0),
                                    child: Text(
                                      functions.notificationText(storyItem,
                                          'detail', FFAppState().languageCode)!,
                                      style: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .override(
                                            font: GoogleFonts.montserrat(
                                              fontWeight: FontWeight.normal,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontStyle,
                                            ),
                                            color: functions.notificationText(
                                                        storyItem,
                                                        'tone',
                                                        FFAppState()
                                                            .languageCode) ==
                                                    'light'
                                                ? Color(0x99000000)
                                                : Color(0xB3FFFFFF),
                                            fontSize: 16.0,
                                            letterSpacing: 0.0,
                                            fontWeight: FontWeight.normal,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .bodyMedium
                                                    .fontStyle,
                                            lineHeight: 1.4,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsetsDirectional.fromSTEB(
                                0.0, 0.0, 0.0, 32.0),
                            child: Row(
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                if (storyIndex > 0)
                                  InkWell(
                                    splashColor: Colors.transparent,
                                    focusColor: Colors.transparent,
                                    hoverColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    onTap: () async {
                                      await _model.pageViewController
                                          ?.previousPage(
                                        duration: Duration(milliseconds: 300),
                                        curve: Curves.ease,
                                      );
                                    },
                                    child: Container(
                                      width: 112.0,
                                      height: 52.0,
                                      decoration: BoxDecoration(
                                        color: functions.notificationText(
                                                    storyItem,
                                                    'tone',
                                                    FFAppState()
                                                        .languageCode) ==
                                                'light'
                                            ? Color(0xFFEFEFF2)
                                            : Color(0x33FFFFFF),
                                        borderRadius:
                                            BorderRadius.circular(26.0),
                                      ),
                                      alignment: AlignmentDirectional(0.0, 0.0),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            (FFMainAxisAlignment.center)
                                                .flutterValue,
                                        crossAxisAlignment:
                                            (FFCrossAxisAlignment.center)
                                                .flutterValue,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Icon(
                                            Icons.arrow_back_rounded,
                                            color: functions.notificationText(
                                                        storyItem,
                                                        'tone',
                                                        FFAppState()
                                                            .languageCode) ==
                                                    'light'
                                                ? Colors.black
                                                : Colors.white,
                                            size: 20.0,
                                          ),
                                          Text(
                                            FFAppState().languageCode == 'ar'
                                                ? 'رجوع'
                                                : 'Back',
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.montserrat(
                                                    fontWeight: FontWeight.w600,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  color: functions.notificationText(
                                                              storyItem,
                                                              'tone',
                                                              FFAppState()
                                                                  .languageCode) ==
                                                          'light'
                                                      ? Colors.black
                                                      : Colors.white,
                                                  fontSize: 16.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ].divide(SizedBox(width: 6.0)),
                                      ),
                                    ),
                                  ),
                                Expanded(
                                  child: InkWell(
                                    splashColor: Colors.transparent,
                                    focusColor: Colors.transparent,
                                    hoverColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    onTap: () async {
                                      if (functions.isNotLastItem(storyIndex,
                                          widget!.stories!.length)!) {
                                        await _model.pageViewController
                                            ?.nextPage(
                                          duration: Duration(milliseconds: 300),
                                          curve: Curves.ease,
                                        );
                                      } else {
                                        context.safePop();
                                      }
                                    },
                                    child: Container(
                                      width: 100.0,
                                      height: 52.0,
                                      decoration: BoxDecoration(
                                        color: functions.notificationText(
                                                    storyItem,
                                                    'tone',
                                                    FFAppState()
                                                        .languageCode) ==
                                                'light'
                                            ? Colors.black
                                            : Colors.white,
                                        borderRadius:
                                            BorderRadius.circular(26.0),
                                      ),
                                      alignment: AlignmentDirectional(0.0, 0.0),
                                      child: Text(
                                        () {
                                          if (functions.isNotLastItem(
                                                  storyIndex,
                                                  widget!.stories!.length)! &&
                                              (FFAppState().languageCode ==
                                                  'ar')) {
                                            return 'التالي';
                                          } else if (functions.isNotLastItem(
                                              storyIndex,
                                              valueOrDefault<int>(
                                                widget!.stories?.length,
                                                0,
                                              ))!) {
                                            return 'Next';
                                          } else if (FFAppState()
                                                  .languageCode ==
                                              'ar') {
                                            return 'تم';
                                          } else {
                                            return 'Done';
                                          }
                                        }(),
                                        style: FlutterFlowTheme.of(context)
                                            .bodyMedium
                                            .override(
                                              font: GoogleFonts.montserrat(
                                                fontWeight: FontWeight.w600,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                              color: functions.notificationText(
                                                          storyItem,
                                                          'tone',
                                                          FFAppState()
                                                              .languageCode) ==
                                                      'light'
                                                  ? Colors.white
                                                  : Colors.black,
                                              fontSize: 17.0,
                                              letterSpacing: 0.0,
                                              fontWeight: FontWeight.w600,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontStyle,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              ].divide(SizedBox(width: 12.0)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
