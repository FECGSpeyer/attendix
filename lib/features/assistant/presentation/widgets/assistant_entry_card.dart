import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/assistant_providers.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../l10n/l10n.dart';

/// Route of the chat assistant.
const assistantRoute = '/settings/assistant';

/// Coloured card at the top of "Mehr" that opens the chat assistant.
///
/// Shown only when an admin switched the assistant on for the group. It is
/// off by default; while it is off nobody sees the card (admins find the
/// switch under Rollen und Rechte › Was Mitglieder sehen).
class AssistantEntryCard extends ConsumerWidget {
  const AssistantEntryCard({super.key, this.margin = EdgeInsets.zero});

  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(assistantEnabledProvider)) return const SizedBox.shrink();
    final l10n = context.l10n;
    final rd = context.rd;
    final primary = rd.primary;
    // A second, cooler tone so the card stands out from the plain rows.
    final second = Color.lerp(primary, const Color(0xFF7C4DFF), 0.55)!;
    final radius = BorderRadius.circular(rd.cardRadius);

    void open() => context.push(assistantRoute);

    return Padding(
      padding: margin,
      child: Semantics(
        button: true,
        label: l10n.assistantEntryTitle,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primary, second],
              ),
              boxShadow: [
                BoxShadow(color: primary.withValues(alpha: 0.25), blurRadius: 14, offset: const Offset(0, 6)),
              ],
            ),
            child: InkWell(
              borderRadius: radius,
              onTap: open,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  l10n.assistantEntryTitle,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  l10n.assistantBeta,
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            l10n.assistantEntryHint,
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
