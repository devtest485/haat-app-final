// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/backend/api_requests/api_calls.dart';
import '/custom_code/access_ui.dart';
import '/custom_code/auth_session.dart';

/// Lists the store's branches in a bottom sheet and moves [member] to the one that is
/// picked: the member's roles are granted at the new branch first, then the ones at the
/// old branches are taken away, so they are never left without access half way.
///
/// Returns true when the member moved, so the page can redraw with the new branch.
Future<bool> haatChangeStaffBranch(BuildContext context, dynamic member) async {
  if (member is! Map) return false;
  final token = await haatAccessToken();
  final language = AuthSession.instance.languageCode;
  final fetched = await HaatAuthGroup.branchesCall
      .call(accessToken: token, language: language);
  if (!context.mounted) return false;

  final branches = activeBranches(
          HaatAuthGroup.branchesCall.branches(fetched.jsonBody)?.toList())
      .whereType<Map>()
      .toList();
  if (branches.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr(
            'No branches found. Check your connection and try again.',
            'لا توجد فروع. تحقق من الاتصال وحاول مرة أخرى.'))));
    return false;
  }

  final assignments =
      ((member['assignments'] as List?) ?? []).whereType<Map>().toList();
  final currentIds = assignments
      .map((a) => (a['branchId'] ?? '').toString())
      .where((id) => id.isNotEmpty)
      .toSet();

  final picked = await showModalBottomSheet<Map>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _BranchSheet(branches: branches, currentIds: currentIds),
  );
  if (picked == null || !context.mounted) return false;

  final newId = (picked['branchId'] ?? '').toString();
  if (newId.isEmpty || (currentIds.length == 1 && currentIds.contains(newId))) {
    return false;
  }

  final userId = (member['userId'] ?? '').toString();
  final roleIds = assignments
      .map((a) => (a['roleId'] ?? '').toString())
      .where((id) => id.isNotEmpty)
      .toSet();
  if (roleIds.isEmpty) return false;

  for (final roleId in roleIds) {
    final assigned = await HaatAuthGroup.assignRoleCall.call(
        bodyJsonJson: {'userId': userId, 'roleId': roleId, 'branchId': newId},
        accessToken: token,
        language: language);
    if (!assigned.succeeded) {
      if (!context.mounted) return false;
      final said = language == 'ar'
          ? getJsonField(assigned.jsonBody, r'''$.message_ar''')
          : null;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              (said ?? HaatAuthGroup.assignRoleCall.message(assigned.jsonBody))
                      ?.toString() ??
                  tr('The branch could not be changed. Try again.',
                      'تعذر تغيير الفرع. حاول مرة أخرى.'))));
      return false;
    }
  }

  for (final a in assignments) {
    final id = (a['assignmentId'] ?? '').toString();
    if (id.isEmpty || (a['branchId'] ?? '').toString() == newId) continue;
    await HaatAuthGroup.revokeRoleCall
        .call(assignmentId: id, userId: userId, accessToken: token);
  }

  final staff = await HaatAuthGroup.staffCall.call(accessToken: token);
  final fresh =
      staffById(HaatAuthGroup.staffCall.staff(staff.jsonBody), userId);
  if (fresh is Map) member['assignments'] = fresh['assignments'];
  if (!context.mounted) return true;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(tr('Moved to ${picked['name'] ?? 'the new branch'}',
          'تم النقل إلى ${picked['name'] ?? 'الفرع الجديد'}'))));
  return true;
}

class _BranchSheet extends StatelessWidget {
  const _BranchSheet({required this.branches, required this.currentIds});

  final List<Map> branches;
  final Set<String> currentIds;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;

    return Directionality(
      textDirection: readingDirection,
      child: Container(
        constraints: BoxConstraints(maxHeight: height * 0.7),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(tr('Branch', 'الفرع'),
                          style: inter(18, weight: FontWeight.w700)),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 22),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                    tr('Choose where this member works.',
                        'اختر الفرع الذي يعمل فيه هذا العضو.'),
                    style: inter(13, color: mutedInk)),
              ),
              const Divider(height: 1, thickness: 1, color: hairline),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: branches.length,
                  separatorBuilder: (_, __) => const Divider(
                      height: 1, thickness: 1, indent: 20, color: hairline),
                  itemBuilder: (context, i) {
                    final b = branches[i];
                    final id = (b['branchId'] ?? '').toString();
                    final selected = currentIds.contains(id);

                    return InkWell(
                      onTap: () => Navigator.of(context).pop(b),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text((b['name'] ?? '').toString(),
                                      style:
                                          inter(15, weight: FontWeight.w600)),
                                  if (b['isPrimary'] == true)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                          tr('Main branch', 'الفرع الرئيسي'),
                                          style: inter(12, color: mutedInk)),
                                    ),
                                ],
                              ),
                            ),
                            if (selected)
                              const Icon(Icons.check_circle_rounded,
                                  size: 22, color: Colors.black),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
