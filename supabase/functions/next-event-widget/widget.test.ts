import { test } from 'node:test';
import assert from 'node:assert/strict';
import { activePersons, hashToken, isToken, newToken, nextEvents, ownRows, pickedReason, tokenExpired, toWidgetEvent } from './widget.ts';

const NOW = '2027-01-04T12:00';
const TYPE = { name: 'Probe', available_statuses: [0, 1, 2, 3, 4], start_time: '19:00', end_time: '21:00' };
const row = (attendance: Record<string, unknown> = {}, pa: Record<string, unknown> = {}) => ({
  person_id: 1,
  status: 0,
  ...pa,
  attendance: {
    id: 10, tenantId: 7, date: '2027-01-05T00:00:00', start_time: '19:30', end_time: '21:30', place: ' Gemeindehaus ',
    typeInfo: '', type: TYPE, tenant: { shortName: 'JC', longName: 'Jugendchor', late_reasons: ['Stau'], absence_reasons: ['Krank', 'Urlaub'] }, ...attendance,
  },
});

test('an open Termin with time, place and both answers', () => {
  assert.deepEqual(toWidgetEvent(row(), NOW), {
    attendanceId: 10, tenantId: 7, title: 'Probe', group: 'JC', place: 'Gemeindehaus',
    start: '2027-01-05T19:30', end: '2027-01-05T21:30', allDay: false, status: 'open',
    canAccept: true, acceptUntil: null, answerUntil: '2027-01-05T21:30', canLate: true, canDecline: true,
    lateReasons: ['Stau'], absenceReasons: ['Krank', 'Urlaub'],
  });
});

test('times fall back to the type; an all-day Termin has none', () => {
  const e = toWidgetEvent(row({ start_time: null, end_time: null }), NOW)!;
  assert.equal(e.start, '2027-01-05T19:00');
  assert.equal(e.end, '2027-01-05T21:00');
  const day = toWidgetEvent(row({ start_time: null, end_time: null, type: { ...TYPE, all_day: true } }), NOW)!;
  assert.equal(day.allDay, true);
  assert.equal(day.end, '2027-01-05T23:59');
});

test('answers follow status and deadline', () => {
  const closed = toWidgetEvent(row({ deadline: '2027-01-03T20:00:00+00:00' }), NOW)!;
  assert.equal(closed.canAccept, false);
  assert.equal(closed.canDecline, true);
  const open = toWidgetEvent(row({ deadline: '2027-01-04T20:00:00+00:00' }), NOW)!;
  assert.equal(open.canAccept, true);
  assert.equal(open.acceptUntil, '2027-01-04T20:00');
  const yes = toWidgetEvent(row({}, { status: 1 }), NOW)!;
  assert.deepEqual([yes.status, yes.canAccept, yes.canDecline], ['present', false, true]);
  const no = toWidgetEvent(row({}, { status: 2 }), NOW)!;
  assert.deepEqual([no.status, no.canAccept, no.canDecline], ['excused', true, false]);
  const noExcuse = toWidgetEvent(row({ type: { ...TYPE, available_statuses: [1, 4] } }), NOW)!;
  assert.equal(noExcuse.canDecline, false);
});

test('registration fields and duties are answered in the app', () => {
  const fields = toWidgetEvent(row({ type: { ...TYPE, registration_fields: [{ id: 'a' }] } }), NOW)!;
  assert.deepEqual([fields.canAccept, fields.canDecline], [false, false]);
  const duty = { ...TYPE, duty_mode: true };
  assert.equal(toWidgetEvent(row({ type: duty }), NOW), null);
  const assigned = toWidgetEvent(row({ type: duty }, { duty_state: 'assigned' }), NOW)!;
  assert.deepEqual([assigned.canAccept, assigned.canDecline], [false, false]);
});

test('past and archived Termine are left out, running ones stay, sorted', () => {
  const events = nextEvents([
    row({ id: 3, date: '2027-01-09' }),
    row({ id: 1, date: '2027-01-04', start_time: '09:00', end_time: '11:00' }),
    row({ id: 2, date: '2027-01-04', start_time: '11:00', end_time: '13:00' }),
    row({ id: 4, archived: true }),
    row({ id: 5, date: '2027-01-03', duration_days: 3 }),
  ], NOW);
  assert.deepEqual(events.map((e) => e.attendanceId), [5, 2, 3]);
});

test('only the active person per group and only its own group', () => {
  const persons = activePersons([
    { id: 2, tenantId: 7, left: null, pending: false },
    { id: 1, tenantId: 7, left: '2026-01-01', pending: false },
    { id: 3, tenantId: 8, left: null, pending: true },
    { id: 4, tenantId: 9, left: null, pending: false },
  ], [7, 8]);
  assert.deepEqual(persons.map((p) => p.id), [2]);
  const rows = [row({}, { person_id: 2 }), row({ tenantId: 8 }, { person_id: 2 }), row({}, { person_id: 9 })];
  assert.equal(ownRows(rows, persons).length, 1);
});

test('tokens are random, hashed and expire without use', async () => {
  const token = newToken();
  assert.ok(isToken(token));
  assert.notEqual(token, newToken());
  assert.match(await hashToken(token), /^[0-9a-f]{64}$/);
  assert.notEqual(await hashToken(token), token);
  assert.equal(isToken('abc'), false);
  const now = new Date('2027-07-01T00:00:00Z');
  assert.equal(tokenExpired('2027-06-01T00:00:00Z', now), false);
  assert.equal(tokenExpired('2026-12-01T00:00:00Z', now), true);
});

test('"Später" stays open after the deadline, not twice and not once excused', () => {
  assert.equal(toWidgetEvent(row({ deadline: '2027-01-03T20:00:00+00:00' }), NOW)!.canLate, true);
  assert.equal(toWidgetEvent(row({}, { status: 1 }), NOW)!.canLate, true);
  const late = toWidgetEvent(row({}, { status: 5 }), NOW)!;
  assert.deepEqual([late.status, late.canLate, late.canAccept, late.canDecline], ['late', false, true, true]);
  assert.equal(toWidgetEvent(row({}, { status: 2 }), NOW)!.canLate, false);
  assert.equal(toWidgetEvent(row({ type: { ...TYPE, available_statuses: [1, 2] } }), NOW)!.canLate, false);
});

test('only the reasons of the group are accepted', () => {
  const a = row().attendance;
  assert.equal(pickedReason(a, 'late', 'Stau'), 'Stau');
  assert.equal(pickedReason(a, 'excused', 'Stau'), null);
  assert.equal(pickedReason(a, 'excused', undefined), null);
  assert.equal(pickedReason(a, 'present', 'egal'), '');
  assert.equal(pickedReason({}, 'late', 'Arbeitsbedingt'), 'Arbeitsbedingt');
});

test('a Termin past midnight stays until its end on the next day', () => {
  const night = row({ start_time: '20:00', end_time: '00:30' });
  const e = toWidgetEvent(night, '2027-01-05T12:00')!;
  assert.deepEqual([e.end, e.answerUntil, e.canAccept], ['2027-01-06T00:30', '2027-01-06T00:30', true]);
  assert.ok(toWidgetEvent(night, '2027-01-06T00:10'));
  assert.equal(toWidgetEvent(night, '2027-01-06T00:31'), null);
});

test('without an end time it stays for the day, answers end with the start', () => {
  const e = toWidgetEvent(row({ end_time: null }), NOW)!;
  assert.deepEqual([e.end, e.answerUntil], ['2027-01-05T23:59', '2027-01-05T19:30']);
  const started = toWidgetEvent(row({ end_time: null }), '2027-01-05T20:00')!;
  assert.deepEqual([started.canAccept, started.canLate, started.canDecline], [false, false, false]);
});
