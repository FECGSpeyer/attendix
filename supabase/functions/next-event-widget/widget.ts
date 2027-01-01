// Rules of the iOS widget "Nächster Termin" (next-event-widget), without
// Supabase or Deno so they can be tested with node --test (widget.test.ts).
// deno-lint-ignore-file no-explicit-any

import {
  allowedActions,
  berlinNow,
  deadlineWallClock,
  endWallClock,
  reasonsOf,
  type SelfStatus,
  STATUS_ABSENT,
  STATUS_EXCUSED,
  STATUS_LATE,
  STATUS_LATE_EXCUSED,
  STATUS_NEUTRAL,
  STATUS_PRESENT,
} from '../_shared/self-status.ts';

/** How many Termine the widget gets: it moves on to the next one by itself. */
export const MAX_EVENTS = 5;
export const DAYS_AHEAD = 90;
/** A Termin over several days can have started before today. */
export const DAYS_BACK = 31;
/** Tokens the widget has not used for this long are no longer accepted. */
export const TOKEN_IDLE_DAYS = 180;
/** Newest devices kept per account. */
export const MAX_TOKENS_PER_USER = 10;
/** last_used_at is written at most once per this time. */
export const TOUCH_MS = 6 * 3600_000;

const TOKEN = /^[0-9a-f]{64}$/;

export function newToken(): string {
  return [...crypto.getRandomValues(new Uint8Array(32))].map((b) => b.toString(16).padStart(2, '0')).join('');
}

export function isToken(value: unknown): value is string {
  return typeof value === 'string' && TOKEN.test(value);
}

export async function hashToken(token: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(token));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

export function tokenExpired(lastUsedAt: string, now = new Date()): boolean {
  const used = Date.parse(lastUsedAt);
  return !Number.isFinite(used) || now.getTime() - used > TOKEN_IDLE_DAYS * 86400_000;
}

export type WidgetStatus = 'open' | 'present' | 'late' | 'excused' | 'absent';

export interface WidgetEvent {
  attendanceId: number;
  tenantId: number;
  title: string;
  group: string;
  place: string | null;
  /** Wall clock in Europe/Berlin, "YYYY-MM-DDTHH:MM". */
  start: string;
  end: string;
  /** No start time: the widget shows the day only. */
  allDay: boolean;
  status: WidgetStatus;
  /** Zusagen possible (until `acceptUntil`, null = until the Termin ends). */
  canAccept: boolean;
  acceptUntil: string | null;
  /** No answer at all after this. */
  answerUntil: string;
  canLate: boolean;
  canDecline: boolean;
  /** Reasons of the group for "Später" and "Absagen", picked in the widget. */
  lateReasons: string[];
  absenceReasons: string[];
}

function widgetStatus(status: number): WidgetStatus {
  switch (status) {
    case STATUS_PRESENT: return 'present';
    case STATUS_LATE:
    case STATUS_LATE_EXCUSED: return 'late';
    case STATUS_EXCUSED: return 'excused';
    case STATUS_ABSENT: return 'absent';
    default: return 'open';
  }
}

/**
 * Termine that need more than yes or no are answered in the app: duties are
 * confirmed there, registration fields have to be filled in.
 */
export function answeredInApp(type: any): boolean {
  return type?.duty_mode === true || (Array.isArray(type?.registration_fields) && type.registration_fields.length > 0);
}

const hhmm = (value: unknown): string | null => /^\d{2}:\d{2}/.exec(String(value ?? ''))?.[0] ?? null;

/** One row (person_attendances with its attendance), null when the widget does not show it. */
export function toWidgetEvent(row: any, now = berlinNow()): WidgetEvent | null {
  const a = row?.attendance;
  if (!a || a.archived) { return null; }
  const type = a.type;
  // A duty Termin only concerns the people who are assigned.
  if (type?.duty_mode === true && !row.duty_state) { return null; }
  const date = String(a.date ?? '').slice(0, 10);
  if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) { return null; }

  const days = a.duration_days ?? type?.duration_days ?? 1;
  const allDay = type?.all_day === true && !a.start_time;
  const startTime = allDay ? null : hhmm(a.start_time) ?? hhmm(type?.start_time);
  const endTime = allDay ? null : hhmm(a.end_time) ?? (a.start_time ? null : hhmm(type?.end_time));
  // Without an end the Termin stays for the rest of the day.
  const end = endWallClock(date, startTime, endTime ?? '23:59', days);
  // Same rules as the answer itself (loadAttendanceRules), which reads the
  // Termin's own times.
  const answerUntil = endWallClock(date, a.start_time, a.end_time, days);
  const past = end < now || answerUntil < now;
  if (end < now) { return null; }

  const status = row.status ?? STATUS_NEUTRAL;
  const deadline = deadlineWallClock(a.deadline);
  const statuses: number[] = type?.available_statuses ?? [];
  const allowed = allowedActions({
    past,
    deadlinePassed: !!deadline && deadline < now,
    allowLate: !type || statuses.includes(STATUS_LATE),
    allowExcuse: !type || statuses.includes(STATUS_EXCUSED),
  }, status);
  const inApp = answeredInApp(type);
  const reported = status === STATUS_LATE || status === STATUS_LATE_EXCUSED;
  const reasons = reasonsOf(a);
  const info = String(a.typeInfo ?? '').trim();
  return {
    attendanceId: Number(a.id),
    tenantId: Number(a.tenantId),
    title: info || String(type?.name ?? '').trim() || 'Termin',
    group: String(a.tenant?.shortName || a.tenant?.longName || ''),
    place: String(a.place ?? '').trim() || null,
    start: `${date}T${startTime ?? '00:00'}`,
    end,
    allDay: !startTime,
    status: widgetStatus(status),
    canAccept: allowed.present && !inApp,
    acceptUntil: deadline,
    answerUntil,
    canLate: allowed.late && !reported && !inApp,
    canDecline: allowed.excused && !inApp,
    lateReasons: reasons.late,
    absenceReasons: reasons.absence,
  };
}

/** The next Termine in order; rows must already belong to the account's persons. */
export function nextEvents(rows: any[], now = berlinNow()): WidgetEvent[] {
  return rows
    .map((row) => toWidgetEvent(row, now))
    .filter((e): e is WidgetEvent => e !== null)
    .sort((x, y) => x.start.localeCompare(y.start) || x.attendanceId - y.attendanceId)
    .slice(0, MAX_EVENTS);
}

export interface PlayerRow { id: number; tenantId: number; left: string | null; pending: boolean | null }

/** One active person per group: not archived and not waiting for confirmation. */
export function activePersons(players: PlayerRow[], tenantIds: number[]): PlayerRow[] {
  const byTenant = new Map<number, PlayerRow>();
  for (const p of [...players].sort((x, y) => x.id - y.id)) {
    const tenantId = Number(p.tenantId);
    if (p.left || p.pending || !tenantIds.includes(tenantId) || byTenant.has(tenantId)) { continue; }
    byTenant.set(tenantId, { ...p, tenantId });
  }
  return [...byTenant.values()];
}

/** Rows whose Termin belongs to the same group as the person. */
export function ownRows(rows: any[], persons: PlayerRow[]): any[] {
  const tenantOf = new Map(persons.map((p) => [Number(p.id), Number(p.tenantId)]));
  return rows.filter((r) => r?.attendance && tenantOf.get(Number(r.person_id)) === Number(r.attendance.tenantId));
}

/** The reason to store, or null when it is not one the group offers (none needed for "present"). */
export function pickedReason(a: any, answer: SelfStatus, reason: unknown): string | null {
  if (answer === 'present') { return ''; }
  const list = answer === 'late' ? reasonsOf(a).late : reasonsOf(a).absence;
  return list.find((r) => r === reason) ?? null;
}
