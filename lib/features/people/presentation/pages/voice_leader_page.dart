import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/contact_links.dart';
import '../../../../core/utils/duty_utils.dart' show weekdayShortNames;
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/person/person.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../settings/presentation/widgets/manage/manage_list.dart' show rdLoadedValue;
import '../../../today/presentation/widgets/today_common.dart' show RdInfoCard;
import '../../data/providers/voice_leader_providers.dart';

/// Orders the voice group list for display: own account first, then other voice
/// leaders, then remaining members (preserving the alphabetical order within
/// each group).
@visibleForTesting
List<VoiceGroupMember> rdSortVoiceMembers(List<VoiceGroupMember> members, {int? selfPersonId}) {
  int rank(VoiceGroupMember m) {
    if (selfPersonId != null && m.person.id == selfPersonId) return 0;
    if (m.person.isLeader) return 1;
    return 2;
  }

  return [...members]..sort((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    if (byRank != 0) return byRank;
    return compareVoiceGroupMembers(a, b);
  });
}

/// Unique valid e-mail addresses of all other members (excluding self).
@visibleForTesting
List<String> rdOtherVoiceEmails(List<VoiceGroupMember> members, {int? selfPersonId}) {
  final seen = <String>{};
  final result = <String>[];
  for (final m in members) {
    if (selfPersonId != null && m.person.id == selfPersonId) continue;
    final email = (m.person.email ?? '').trim();
    if (mailUri(email) == null) continue;
    final key = email.toLowerCase();
    if (seen.add(key)) result.add(email);
  }
  return result;
}

/// Builds an RFC 6068 compliant `mailto:?bcc=...` URI keeping commas unencoded
/// so Apple Mail (iOS/macOS) and desktop clients split recipients reliably.
@visibleForTesting
Uri rdVoiceGroupMailUri(List<String> emails) =>
    Uri(scheme: 'mailto', query: 'bcc=${emails.map(Uri.encodeComponent).join(',')}');

Uri? _voicePhoneUri(String phone) {
  final standard = phoneCallUri(phone);
  if (standard != null) return standard;
  final cleaned = phone.replaceAll(RegExp(r'[\s()/\-]'), '').trim();
  if (cleaned.isEmpty || !RegExp(r'^[+0-9*#]+$').hasMatch(cleaned)) return null;
  return Uri(scheme: 'tel', path: cleaned);
}

({String label, RdTone tone, IconData icon}) _absenceLook(AppLocalizations l10n, int status) {
  return switch (AttendanceStatus.fromValue(status)) {
    AttendanceStatus.late || AttendanceStatus.lateExcused => (
      label: l10n.redesignStatusLate,
      tone: RdTone.late,
      icon: Icons.schedule,
    ),
    AttendanceStatus.absent => (
      label: l10n.redesignStatusAbsent,
      tone: RdTone.absent,
      icon: Icons.cancel_outlined,
    ),
    _ => (
      label: l10n.redesignStatusExcused,
      tone: RdTone.excused,
      icon: Icons.event_busy_outlined,
    ),
  };
}

String _formatAbsenceEvent(UpcomingAbsence absence) {
  final day = weekdayShortNames[absence.date.weekday - 1];
  final date = DateFormat(dateFmt(DateFmtKind.dayMonth)).format(absence.date);
  final title = absence.typeName?.trim();
  return title != null && title.isNotEmpty ? '$day $date $title' : '$day $date';
}

/// REDESIGN: "Meine Stimme" of Stimmführer: clean member list with own-account
/// highlight ("Du"), clear inline status lines for upcoming notices, compact
/// contact buttons, scrollable contact detail sheet on tap, and optional
/// "Anschreiben" action in the header.
class RdVoiceLeaderPage extends ConsumerWidget {
  const RdVoiceLeaderPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final async = ref.watch(voiceGroupMembersProvider);
    final playerAsync = ref.watch(currentPlayerProvider);
    final currentPlayer = rdLoadedValue(playerAsync);
    final groupName = rdLoadedValue(ref.watch(voiceGroupNameProvider));
    final hasEinteilung = ref.watch(
      currentTenantProvider.select((t) => t?.additionalFields?.any((f) => f.id == 'einteilung') ?? false),
    );
    final noProfile =
        playerAsync.hasValue &&
        !playerAsync.hasError &&
        !(playerAsync.isLoading && !playerAsync.isRefreshing) &&
        playerAsync.value == null;
    final rawMembers = rdLoadedValue(async);
    final selfId = currentPlayer?.id;
    final members = rawMembers == null ? null : rdSortVoiceMembers(rawMembers, selfPersonId: selfId);
    final otherEmails =
        members == null || noProfile ? const <String>[] : rdOtherVoiceEmails(members, selfPersonId: selfId);

    final children = <Widget>[
      Align(
        alignment: Alignment.centerLeft,
        child: RdBackLink(
          label: rdBackLabel(context, fallback: l10n.redesignTabMe),
          onTap: () => context.canPop() ? context.pop() : context.go(RedesignRoutes.me),
        ),
      ),
      const SizedBox(height: 4),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 10,
        runSpacing: 8,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(header: true, child: Text(l10n.voiceLeaderMyVoice, style: RdType.largeTitle(p))),
              if (members != null && !noProfile)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '${groupName ?? l10n.voiceLeaderFlutterVoiceGroup} · ${l10n.voiceLeaderFlutterMemberCount(members.length)}',
                    style: RdType.meta(p, size: 15),
                  ),
                ),
            ],
          ),
          if (otherEmails.isNotEmpty)
            Semantics(
              button: true,
              label: l10n.redesignVoiceMailAll,
              excludeSemantics: true,
              child: Material(
                color: p.soft,
                borderRadius: BorderRadius.circular(22),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const Key('rd-voice-mail-all'),
                  onTap: () => launchContactUri(rdVoiceGroupMailUri(otherEmails)),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.mail_outline, size: 16, color: p.softText),
                          const SizedBox(width: 6),
                          Text(
                            l10n.redesignVoiceMailAll,
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.softText),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 16),
    ];

    if (members == null) {
      children.add(
        async.hasError && !async.isLoading
            ? RdInfoCard(
                text: l10n.voiceLeaderLoadFailed,
                icon: Icons.cloud_off_outlined,
                action: RdOutlineButton(
                  label: l10n.redesignCommonRetry,
                  onPressed: () {
                    ref.invalidate(currentPlayerProvider);
                    ref.invalidate(voiceGroupNameProvider);
                    ref.invalidate(voiceGroupMembersProvider);
                  },
                ),
              )
            : RdInfoCard(text: l10n.redesignTodayLoading, loading: true),
      );
    } else if (noProfile) {
      children.add(RdInfoCard(text: l10n.redesignTodayNoMember, icon: Icons.person_off_outlined));
    } else if (members.isEmpty) {
      children.add(RdInfoCard(text: l10n.voiceLeaderNoMembers, icon: Icons.people_outline));
    } else {
      children.add(
        RdGroupedList(
          children: [
            for (final m in members)
              _VoiceMemberRow(
                key: ValueKey('rd-voice-${m.person.id}'),
                member: m,
                isSelf: selfId != null && m.person.id == selfId,
                showEinteilung: hasEinteilung,
                onTap: () => _showMemberContactSheet(
                  context,
                  member: m,
                  isSelf: selfId != null && m.person.id == selfId,
                  showEinteilung: hasEinteilung,
                ),
              ),
          ],
        ),
      );
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
          child: Text(l10n.redesignVoiceTapHint, style: RdType.meta(p, size: 13)),
        ),
      );
    }

    return RdPage(
      onRefresh: () async {
        ref.invalidate(currentPlayerProvider);
        ref.invalidate(voiceGroupMembersProvider);
        ref.invalidate(voiceGroupNameProvider);
        try {
          await ref.read(voiceGroupMembersProvider.future);
        } catch (_) {
          // The page shows the error with "retry".
        }
      },
      children: children,
    );
  }
}

class _VoiceMemberRow extends StatelessWidget {
  const _VoiceMemberRow({
    super.key,
    required this.member,
    required this.isSelf,
    required this.showEinteilung,
    required this.onTap,
  });

  final VoiceGroupMember member;
  final bool isSelf;
  final bool showEinteilung;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final person = member.person;
    final name = person.fullName.trim();
    final initials = rdInitialsOf(name.isEmpty ? '?' : name);
    final einteilung = showEinteilung ? (person.additionalFields?['einteilung'])?.toString().trim() : null;
    final email = (person.email ?? '').trim();
    final phone = (person.phone ?? '').trim();
    final callUri = _voicePhoneUri(phone);
    final emailUri = mailUri(email);
    final firstAbsence = member.upcomingAbsences.firstOrNull;
    final extraCount = member.upcomingAbsences.length - 1;

    Widget actionCircle({
      required Key key,
      required IconData icon,
      required String tooltip,
      required VoidCallback onPressed,
    }) {
      return Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: Semantics(
          button: true,
          label: '$tooltip: $name',
          excludeSemantics: true,
          child: InkResponse(
            key: key,
            onTap: onPressed,
            radius: 22,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: p.soft, shape: BoxShape.circle),
                  child: Icon(icon, size: 18, color: p.softText),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ExcludeSemantics(child: RdInitials(initials, filled: isSelf)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text)),
                      if (isSelf)
                        Text(
                          l10n.redesignEventsYou,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.primary),
                        ),
                    ],
                  ),
                  if (person.isLeader) ...[
                    const SizedBox(height: 3),
                    const RdLeaderTag(),
                  ],
                  if (einteilung != null && einteilung.isNotEmpty && einteilung != '-')
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(einteilung, style: RdType.meta(p, size: 13)),
                    ),
                  if (firstAbsence != null) _AbsenceStatusLine(absence: firstAbsence, extraCount: extraCount),
                ],
              ),
            ),
            if (!isSelf && callUri != null)
              actionCircle(
                key: ValueKey('rd-voice-call-${person.id}'),
                icon: Icons.call_outlined,
                tooltip: l10n.redesignVoiceCallAction,
                onPressed: () => launchContactUri(callUri),
              ),
            if (!isSelf && emailUri != null)
              actionCircle(
                key: ValueKey('rd-voice-mail-${person.id}'),
                icon: Icons.mail_outline,
                tooltip: l10n.redesignVoiceMailAction,
                onPressed: () => launchContactUri(emailUri),
              ),
            if (!isSelf && callUri == null && emailUri == null) ...[
              const SizedBox(width: 6),
              ExcludeSemantics(child: Icon(Icons.chevron_right, size: 20, color: p.text2.withValues(alpha: 0.45))),
            ],
          ],
        ),
      ),
    );
  }
}

/// Calm single-line status indicator below a member's name:
/// icon + coloured status word ("Entschuldigt", "Verspätet", "Abwesend") + date/event.
class _AbsenceStatusLine extends StatelessWidget {
  const _AbsenceStatusLine({required this.absence, this.extraCount = 0});

  final UpcomingAbsence absence;
  final int extraCount;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final look = _absenceLook(context.l10n, absence.status);
    final color = p.toneColor(look.tone);
    final eventText = _formatAbsenceEvent(absence);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          ExcludeSemantics(child: Icon(look.icon, size: 14, color: color)),
          const SizedBox(width: 5),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: look.label,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
                  ),
                  TextSpan(text: ' · $eventText', style: RdType.meta(p, size: 13)),
                  if (extraCount > 0)
                    TextSpan(
                      text: '  +$extraCount',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text2),
                    ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showMemberContactSheet(
  BuildContext context, {
  required VoiceGroupMember member,
  required bool isSelf,
  required bool showEinteilung,
}) async {
  final person = member.person;
  final name = person.fullName.trim();
  final einteilung = showEinteilung ? (person.additionalFields?['einteilung'])?.toString().trim() : null;
  final email = (person.email ?? '').trim();
  final phone = (person.phone ?? '').trim();
  final emailUri = mailUri(email);
  final callUri = _voicePhoneUri(phone);

  Future<void> copyValue(BuildContext sheetCtx, String value) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (sheetCtx.mounted) {
        ToastHelper.showSuccess(sheetCtx, sheetCtx.l10n.redesignVoiceCopied);
      }
    } catch (_) {
      // Clipboard may be unavailable in restricted PWA contexts.
    }
  }

  await showRdSheet<void>(
    context,
    Builder(
      builder: (ctx) {
        final p = ctx.rd;
        final l10n = ctx.l10n;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(header: true, child: Text(name, style: RdType.title(p))),
                  if (isSelf)
                    Text(
                      l10n.redesignEventsYou,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.primary),
                    ),
                  if (person.isLeader) const RdLeaderTag(),
                ],
              ),
              if (einteilung != null && einteilung.isNotEmpty && einteilung != '-') ...[
                const SizedBox(height: 2),
                Text(einteilung, style: RdType.meta(p, size: 14)),
              ],
              const SizedBox(height: 16),
              if (email.isEmpty && phone.isEmpty)
                RdInfoCard(icon: Icons.contact_mail_outlined, text: l10n.voiceLeaderNoContact)
              else
                RdGroupedList(
                  children: [
                    if (email.isNotEmpty)
                      RdListRow(
                        leading: const RdRowIcon(Icons.mail_outline),
                        title: email,
                        subtitle: l10n.redesignVoiceMailAction,
                        showChevron: false,
                        trailing: IconButton(
                          icon: Icon(Icons.copy_outlined, size: 18, color: p.text2),
                          tooltip: l10n.redesignInviteCopy,
                          onPressed: () => copyValue(ctx, email),
                        ),
                        onTap: emailUri == null ? null : () => launchContactUri(emailUri),
                      ),
                    if (phone.isNotEmpty)
                      RdListRow(
                        leading: const RdRowIcon(Icons.call_outlined),
                        title: phone,
                        subtitle: l10n.redesignVoiceCallAction,
                        showChevron: false,
                        trailing: IconButton(
                          icon: Icon(Icons.copy_outlined, size: 18, color: p.text2),
                          tooltip: l10n.redesignInviteCopy,
                          onPressed: () => copyValue(ctx, phone),
                        ),
                        onTap: callUri == null ? null : () => launchContactUri(callUri),
                      ),
                  ],
                ),
              if (member.upcomingAbsences.isNotEmpty) ...[
                const SizedBox(height: 16),
                RdGroupLabel(l10n.voiceLeaderUpcomingAbsences),
                RdGroupedList(
                  children: [
                    for (final a in member.upcomingAbsences)
                      _SheetAbsenceRow(absence: a),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class _SheetAbsenceRow extends StatelessWidget {
  const _SheetAbsenceRow({required this.absence});

  final UpcomingAbsence absence;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final look = _absenceLook(context.l10n, absence.status);
    final color = p.toneColor(look.tone);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: p.toneSoft(look.tone), borderRadius: BorderRadius.circular(10)),
              child: Icon(look.icon, size: 16, color: color),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(_formatAbsenceEvent(absence), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: p.text)),
          ),
          const SizedBox(width: 8),
          RdPill(look.label, tone: look.tone),
        ],
      ),
    );
  }
}
