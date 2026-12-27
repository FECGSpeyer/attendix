// node --experimental-strip-types --test supabase/functions/_shared/plan-edit.test.ts
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { movedPlanRow, type EditPlan } from './plan-edit.ts';

test('movedPlanRow keeps points, uids and Beamer files on the new day', () => {
  const plan: EditPlan = {
    title: 'Gottesdienst',
    time: '10:00',
    fields: [
      { id: 'a', uid: 'u1', name: 'Begrüßung', time: '5' },
      { id: 'b', uid: 'u2', name: 'Lied', time: '10', beamerFile: { name: 'x.sng', path: '/x.sng' } },
    ],
  };
  const row = movedPlanRow(plan, '2027-01-03');
  assert.equal(row.date, '2027-01-03');
  assert.equal(row.time, '10:00');
  assert.equal(row.end_time, '10:15');
  assert.equal(row.plan_title, 'Gottesdienst');
  assert.deepEqual(row.fields.map(f => f.uid), ['u1', 'u2']);
  assert.deepEqual(row.fields[1].beamerFile, { name: 'x.sng', path: '/x.sng' });
  assert.equal(row.unpublished, false);
});

test('movedPlanRow takes the start of the Termin and its name when the plan has none', () => {
  const row = movedPlanRow({ fields: [], unpublished: true }, '2027-01-03', {
    fallbackTitle: 'Jugendstunde',
    eventStart: '2026-12-27T18:30:00',
  });
  assert.equal(row.time, '18:30');
  assert.equal(row.plan_title, 'Jugendstunde');
  assert.equal(row.unpublished, true);
});

test('movedPlanRow starts at 10:00 without any time and gives rows uids', () => {
  const row = movedPlanRow({ fields: [{ id: 'a', name: 'Gebet', time: '3' }] }, '2027-01-03');
  assert.equal(row.time, '10:00');
  assert.equal(row.end_time, '10:03');
  assert.equal(row.plan_title, null);
  assert.ok(row.fields[0].uid);
});
