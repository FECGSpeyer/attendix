import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../l10n/l10n.dart';

/// Design-system badges, pills, avatars, date tiles, and section headers.

/// Tone of a count badge.
enum RdTone { primary, present, late, excused, absent }

extension RdToneColors on RdPalette {
  Color toneColor(RdTone tone) => switch (tone) {
        RdTone.primary => softText,
        RdTone.present => present,
        RdTone.late => late,
        RdTone.excused => excused,
        RdTone.absent => absent,
      };

  Color toneSoft(RdTone tone) => switch (tone) {
        RdTone.primary => soft,
        RdTone.present => presentSoft,
        RdTone.late => lateSoft,
        RdTone.excused => excusedSoft,
        RdTone.absent => absentSoft,
      };
}

/// Square number badge in front of a hint row ("3").
class RdCountBadge extends StatelessWidget {
  const RdCountBadge(this.count, {super.key, this.tone = RdTone.primary});

  final int count;
  final RdTone tone;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: p.toneSoft(tone),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: p.toneColor(tone),
        ),
      ),
    );
  }
}

/// Small rounded label ("in 2 Std.", "Dabei", "Offen").
class RdPill extends StatelessWidget {
  const RdPill(this.label, {super.key, this.tone, this.icon});

  final String label;

  /// null = neutral grey.
  final RdTone? tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final fg = tone == null ? p.text2 : p.toneColor(tone!);
    final bg = tone == null ? p.track : p.toneSoft(tone!);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Uppercase eyebrow above a card title ("NÄCHSTER TERMIN · HEUTE").
class RdEyebrow extends StatelessWidget {
  const RdEyebrow(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: RdType.eyebrow(color ?? context.rd.softText),
    );
  }
}

/// Section heading with an optional action on the right ("Alle").
class RdSectionHeader extends StatelessWidget {
  const RdSectionHeader(
    this.title, {
    super.key,
    this.action,
    this.trailing,
    this.singleLine = false,
    this.collapsed,
    this.onToggle,
  });

  final String title;
  final Widget? action;

  /// Grey text on the right ("Geburtstag: Lea (Sa)").
  final String? trailing;

  /// Truncates instead of wrapping when [action] width changes dynamically.
  final bool singleLine;

  /// With [onToggle] the title folds the section below: a chevron after it
  /// points down while open and right while folded ([collapsed]).
  final bool? collapsed;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final text = Text(
      title,
      style: RdType.section(p),
      maxLines: singleLine ? 1 : null,
      overflow: singleLine ? TextOverflow.ellipsis : null,
    );
    final folded = collapsed ?? false;
    final heading = onToggle == null
        ? Semantics(header: true, child: text)
        : Semantics(
            header: true,
            button: true,
            expanded: !folded,
            child: InkWell(
              key: const Key('rd-section-header-toggle'),
              onTap: onToggle,
              borderRadius: BorderRadius.circular(8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    Flexible(child: text),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: folded ? -0.25 : 0,
                      duration: const Duration(milliseconds: 160),
                      child: Icon(Icons.expand_more_rounded, size: 22, color: p.text2),
                    ),
                  ],
                ),
              ),
            ),
          );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: onToggle == null
                  ? heading
                  : Align(alignment: Alignment.centerLeft, child: heading),
            ),
            // At the right edge, at most 45 % wide: a Flexible next to the
            // Expanded title took half the row and left the text in its
            // middle ("1 offen", "letzte 4 Wochen").
            if (trailing != null) ...[
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth.isFinite ? constraints.maxWidth * 0.45 : 200,
                ),
                child: Text(
                  trailing!,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: RdType.meta(p, size: 13),
                ),
              ),
            ],
            if (action != null) action!,
          ],
        ),
      ),
    );
  }
}

/// Uppercase group label above a list ("FARBWELT").
class RdGroupLabel extends StatelessWidget {
  const RdGroupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Semantics(
        header: true,
        child: Text(text.toUpperCase(), style: RdType.eyebrow(context.rd.text2)),
      ),
    );
  }
}

/// Date tile of a list row ("SA" over "1").
class RdDateTile extends StatelessWidget {
  const RdDateTile({
    super.key,
    required this.weekday,
    required this.day,
    this.highlight = false,
  });

  final String weekday;
  final String day;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Container(
      width: 44,
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: highlight ? p.soft : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            weekday.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: highlight ? p.softText : p.text2,
            ),
          ),
          Text(
            day,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: highlight ? p.softText : p.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// Round initials avatar.
class RdInitials extends StatelessWidget {
  const RdInitials(
    this.initials, {
    super.key,
    this.size = 40,
    this.square = false,
    this.filled = false,
  });

  final String initials;
  final double size;

  /// Rounded square (group logo) instead of a circle.
  final bool square;

  /// Primary background (group chip) instead of the soft tint.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? p.primary : p.soft,
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: square ? BorderRadius.circular(size * 0.28) : null,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
          color: filled ? p.onPrimary : p.softText,
        ),
      ),
    );
  }
}

/// Initials of a name ("Leon Jäger" → "LJ", "Stadtorchester" → "ST").
String rdInitialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final w = parts.first;
    return (w.length >= 2 ? w.substring(0, 2) : w).toUpperCase();
  }
  return (parts.first[0] + parts[1][0]).toUpperCase();
}

/// Consistent visual marker for everything belonging to or shared with the
/// organisation (ORG-Pläne, cross-group Termine, shared libraries, shared
/// person fields). Uses soft primary fill with a crisp border and hub icon so
/// it stands apart from normal status/type pills across all Farbwelten.
///
/// When [onTap] is provided, tapping opens context/info (e.g. the organisation
/// info sheet) and [showInfo] renders a subtle trailing info icon.
class RdOrgPill extends StatelessWidget {
  const RdOrgPill(
    this.label, {
    super.key,
    this.compact = false,
    this.icon = Icons.hub_outlined,
    this.onTap,
    this.showInfo = false,
    this.tooltip,
  });

  final String label;
  final bool compact;
  final IconData icon;
  final VoidCallback? onTap;
  final bool showInfo;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final radius = BorderRadius.circular(compact ? 7 : 999);
    final content = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: p.soft,
        borderRadius: radius,
        border: Border.all(color: p.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 14, color: p.softText),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w700,
                color: p.softText,
              ),
            ),
          ),
          if (showInfo) ...[
            const SizedBox(width: 4),
            Icon(Icons.info_outline, size: compact ? 12 : 14, color: p.softText),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    final tappable = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: content,
      ),
    );
    if (tooltip == null) return Semantics(button: true, child: tappable);
    return Tooltip(message: tooltip!, child: Semantics(button: true, label: tooltip, child: tappable));
  }
}

/// Small "Stimmführung" tag next to a name (Mitglieder, Meine Stimme).
///
/// [short] shows the abbreviation ("SF") so long names keep their room in
/// dense lists; the full word stays available as tooltip and screen-reader
/// label.
class RdLeaderTag extends StatelessWidget {
  const RdLeaderTag({super.key, this.short = false});

  final bool short;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final tag = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: p.soft, borderRadius: BorderRadius.circular(6)),
      child: Text(
        short ? l10n.redesignMembersLeaderShort : l10n.redesignMembersLeader,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.softText),
      ),
    );
    if (!short) return tag;
    return Tooltip(
      message: l10n.redesignMembersLeader,
      excludeFromSemantics: true,
      child: Semantics(
        label: l10n.redesignMembersLeader,
        excludeSemantics: true,
        child: tag,
      ),
    );
  }
}
