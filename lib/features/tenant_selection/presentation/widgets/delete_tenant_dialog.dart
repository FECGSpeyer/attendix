import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/tenant/tenant.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart';

/// Safety dialog for deleting a group: the admin types its full name
/// before „Löschen“ is enabled. Used on the group's details page and at the
/// bottom of the Verwaltung. Afterwards the group selection opens.
Future<void> showDeleteTenantDialog(
  BuildContext context,
  WidgetRef ref,
  Tenant tenant,
) async {
  final tenantName = tenant.name;
  final controller = TextEditingController();

  try {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final matches = controller.text.trim() == tenantName;
            return AppAlertDialog(
              title: Text(context.l10n.redesignTenantsDeleteTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n.redesignTenantsDeleteMessage(tenantName)),
                  const SizedBox(height: 8),
                  Text(
                    tenantName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: context.l10n.redesignTenantsDeleteNamePh,
                    ),
                    autofocus: true,
                    onChanged: (_) => setDialogState(() {}),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(context.l10n.commonCancel),
                ),
                ElevatedButton(
                  onPressed: matches ? () => Navigator.of(context).pop(true) : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        AppColors.danger.withValues(alpha: 0.5),
                    disabledForegroundColor: Colors.white,
                  ),
                  child: Text(context.l10n.registerDeleteConfirm),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    try {
      final id = tenant.id;
      if (id == null) return;
      await deleteTenant(ref, id);
      if (context.mounted) {
        ToastHelper.showSuccess(
          context,
          context.l10n.redesignTenantsDeleteDone,
        );
        context.go('/tenants');
      }
    } catch (e) {
      if (context.mounted) {
        ToastHelper.showError(
          context,
          context.l10n.redesignTenantsDeleteFailed,
        );
      }
    }
  } finally {
    controller.dispose();
  }
}
