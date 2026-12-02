// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/widgets/role_editor_screen.dart';

/// Opens the screen that makes a custom role: its name, how far it reaches and a switch
/// for each permission. What the editor says when it closes (the role was made) is shown
/// as a message on the screen underneath.
Future haatOpenRoleEditor(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final done = await Navigator.of(context).push<String>(
    MaterialPageRoute(builder: (_) => const RoleEditorScreen()),
  );
  if (done == null) return;

  messenger.showSnackBar(SnackBar(content: Text(done)));
}
