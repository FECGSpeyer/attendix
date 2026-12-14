// Reads every row of a PostgREST query page by page (pure, no imports, so it
// can be tested with `node --test`, see paging.test.ts).
//
// PostgREST cuts every response at `max_rows` (Supabase: 1000) without an
// error, also when a larger `.range()` is asked for. So each query is read in
// pages by key (keyset): the caller applies `.gt('id', afterId)
// .order('id').limit(PAGE_SIZE)`, and the next page starts after the largest
// id of the last one. Reading stops only at an empty page, so a `max_rows`
// below PAGE_SIZE or rows deleted between two pages never lose a row (with
// offsets, a short page or a shifted offset would silently drop rows, and
// for the archived rows a missing row means a former lead gets the list).

export const PAGE_SIZE = 1000;

/// Hard stop against a query that never ends (100 000 rows at full pages).
export const MAX_PAGES = 100;

export interface PageResult<R> {
  data: R[] | null;
  error: { code?: string } | null;
}

/// Thrown when a page fails, the ids do not grow or there are more than
/// MAX_PAGES pages.
export class PagingError extends Error {
  readonly error: { code?: string } | null;
  constructor(error: { code?: string } | null) {
    super('paging failed');
    this.error = error;
  }
}

/// All rows of [fetchPage]; it gets the id after which the page starts
/// (0 for the first one, ids are positive) and must apply it with
/// `.gt('id', afterId).order('id').limit(PAGE_SIZE)`.
export async function fetchAllPages<R extends { id: number | string }>(
  fetchPage: (afterId: number) => PromiseLike<PageResult<R>>,
): Promise<R[]> {
  const rows: R[] = [];
  let afterId = 0;
  for (let page = 0; page < MAX_PAGES; page++) {
    const { data, error } = await fetchPage(afterId);
    if (error) throw new PagingError(error);
    const list = data ?? [];
    if (!list.length) return rows;
    const lastId = Math.max(...list.map((r) => Number(r.id)));
    // Not ordered by id (or no id): the next page could repeat or skip rows.
    if (!Number.isFinite(lastId) || lastId <= afterId) throw new PagingError({ code: 'bad_order' });
    rows.push(...list);
    afterId = lastId;
  }
  throw new PagingError({ code: 'too_many_pages' });
}
