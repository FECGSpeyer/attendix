// Paging of PostgREST reads (paging.ts): max_rows cuts a response without an
// error, so every query is read page by page by id (keyset).
// Run: node --experimental-strip-types --test supabase/functions/birthday-sync/*.test.ts
import { test } from "node:test";
import assert from "node:assert/strict";
import { fetchAllPages, MAX_PAGES, PAGE_SIZE, PagingError } from "./paging.ts";

type R = { id: number };

/// A fake PostgREST: `id > afterId order by id limit PAGE_SIZE`, never more
/// than [maxRows] rows per call.
const table = (ids: number[], maxRows = 1000) => {
  const rows: R[] = ids.map((id) => ({ id }));
  const calls: number[] = [];
  const fetchPage = async (afterId: number) => {
    calls.push(afterId);
    const page = rows.filter((r) => r.id > afterId).sort((a, b) => a.id - b.id)
      .slice(0, Math.min(PAGE_SIZE, maxRows));
    return { data: page, error: null };
  };
  return { rows, calls, fetchPage };
};
const range = (n: number) => Array.from({ length: n }, (_, i) => i + 1);

test("pages of 1000 (PostgREST max_rows)", () => {
  assert.equal(PAGE_SIZE, 1000);
});

test("reads all rows past 1000, page by page, until an empty page", async () => {
  for (const count of [0, 1, 999, 1000, 1001, 2500, 3000]) {
    const t = table(range(count));
    assert.deepEqual(await fetchAllPages(t.fetchPage), t.rows, `count ${count}`);
    assert.equal(t.calls.length, Math.ceil(count / 1000) + 1, `count ${count}`);
    assert.equal(t.calls[0], 0);
  }
});

test("each page starts after the largest id of the last one (gaps in the ids are fine)", async () => {
  const ids = range(2500).map((i) => i * 7);
  const t = table(ids);
  assert.deepEqual((await fetchAllPages(t.fetchPage)).map((r) => r.id), ids);
  assert.deepEqual(t.calls, [0, 7000, 14000, 17500]);
});

test("a max_rows below the page size loses no row", async () => {
  const t = table(range(2500), 300);
  assert.deepEqual(await fetchAllPages(t.fetchPage), t.rows);
});

test("rows deleted between two pages do not shift the next page", async () => {
  const rows: R[] = range(2500).map((id) => ({ id }));
  let call = 0;
  const result = await fetchAllPages(async (afterId) => {
    call++;
    // After the first page, rows 1..10 are deleted (an offset would now skip 10 rows).
    const live = call === 1 ? rows : rows.filter((r) => r.id > 10);
    return { data: live.filter((r) => r.id > afterId).slice(0, PAGE_SIZE), error: null };
  });
  assert.deepEqual(result, rows);
});

test("bigint ids returned as strings still advance", async () => {
  const rows = range(1500).map((i) => ({ id: String(i) }));
  const result = await fetchAllPages(async (afterId) => ({
    data: rows.filter((r) => Number(r.id) > afterId).slice(0, PAGE_SIZE),
    error: null,
  }));
  assert.equal(result.length, 1500);
});

test("a failed page fails the whole read (never a silently short list)", async () => {
  let call = 0;
  await assert.rejects(
    fetchAllPages<R>(async (afterId) => {
      call++;
      if (call === 2) return { data: null, error: { code: "57014" } };
      return { data: range(1000).map((i) => ({ id: afterId + i })), error: null };
    }),
    (e: unknown) => e instanceof PagingError && e.error?.code === "57014",
  );
  assert.equal(call, 2);
});

test("null data is an empty page", async () => {
  assert.deepEqual(await fetchAllPages<R>(async () => ({ data: null, error: null })), []);
});

test("a page that does not move past afterId (no order by id, no id) fails", async () => {
  await assert.rejects(
    fetchAllPages<R>(async () => ({ data: [{ id: 5 }], error: null })),
    (e: unknown) => e instanceof PagingError && e.error?.code === "bad_order",
  );
  await assert.rejects(
    fetchAllPages(async () => ({ data: [{ id: "x" }], error: null })),
    (e: unknown) => e instanceof PagingError && e.error?.code === "bad_order",
  );
});

test("stops after MAX_PAGES instead of looping forever", async () => {
  let calls = 0;
  await assert.rejects(
    fetchAllPages<R>(async (afterId) => {
      calls++;
      return { data: [{ id: afterId + 1 }], error: null };
    }),
    (e: unknown) => e instanceof PagingError && e.error?.code === "too_many_pages",
  );
  assert.equal(calls, MAX_PAGES);
});
