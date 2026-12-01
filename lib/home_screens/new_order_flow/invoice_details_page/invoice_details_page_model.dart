import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import '/index.dart';
import 'invoice_details_page_widget.dart' show InvoiceDetailsPageWidget;
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class InvoiceDetailsPageModel
    extends FlutterFlowModel<InvoiceDetailsPageWidget> {
  ///  Local state fields for this page.

  String? dueDays = '7';

  String? errorMessage = '';

  ///  State fields for stateful widgets in this page.

  // State field(s) for CustomerNameField widget.
  FocusNode? customerNameFieldFocusNode;
  TextEditingController? customerNameFieldTextController;
  String? Function(BuildContext, String?)?
      customerNameFieldTextControllerValidator;
  // Stores action output result for [Custom Action - haatSetInvoiceDraft] action in Container widget.
  String? draftResult;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    customerNameFieldFocusNode?.dispose();
    customerNameFieldTextController?.dispose();
  }
}
