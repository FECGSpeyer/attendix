import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/pdf_branding.dart';
import '../../../../core/services/plan_export_service.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/gemeinde_app_send.dart';

/// The formats of an Ablaufplan in the Gemeinde App send sheet: PDF, PDF A5
/// and (one plan only) Bild. Built when the user taps "Senden".
List<GemeindeAppOption> planGemeindeAppOptions(
  BuildContext context,
  WidgetRef ref, {
  required List<PlanExportPage> pages,
  required String fileName,
  PdfBranding? branding,
}) {
  final l10n = context.l10n;
  final service = ref.read(planExportServiceProvider);
  GemeindeAppFileOption option(String id, String label, {bool sideBySide = false, bool asImage = false}) =>
      GemeindeAppFileOption(
        id,
        label,
        build: () async {
          final bytes =
              asImage
                  ? await service.buildImage(pages, branding: branding)
                  : await service.buildPdf(pages, sideBySide: sideBySide, branding: branding);
          return GemeindeAppFile.plan(bytes, '$fileName${sideBySide ? '_2x' : ''}', asImage: asImage);
        },
      );
  return [
    option('pdf', l10n.gemeindeAppChatPdfShort),
    option('pdf2x', l10n.gemeindeAppChatPdfA5, sideBySide: true),
    if (pages.length == 1) option('image', l10n.gemeindeAppChatImageShort, asImage: true),
  ];
}

/// Opens the Gemeinde App send sheet for these plan pages.
Future<void> sendPlanToGemeindeApp(
  BuildContext context,
  WidgetRef ref, {
  required List<PlanExportPage> pages,
  required String fileName,
  PdfBranding? branding,
}) async {
  if (pages.isEmpty) return;
  final l10n = context.l10n;
  await openGemeindeAppSend(
    context,
    GemeindeAppItem(
      title: pages.first.title,
      subtitle: pages.length > 1 ? l10n.planningAllPlans(pages.length) : pages.first.subtitle,
      icon: Icons.event_note_outlined,
      options: planGemeindeAppOptions(context, ref, pages: pages, fileName: fileName, branding: branding),
    ),
  );
}
