import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/instrument/instrument.dart';
import '../models/song/song.dart';
import '../models/song/song_additional_field.dart';
import '../models/tenant/tenant.dart';
import 'base_repository.dart';
import 'song_repository.dart';

/// Provider for the public (no login) song share repository
final publicSongRepositoryProvider = Provider<PublicSongRepository>((ref) {
  return PublicSongRepository(ref);
});

/// Tenant resolved from a public song sharing link.
class SharedSongTenant {
  const SharedSongTenant({
    required this.tenant,
    required this.sharingId,
    this.additionalFields = const [],
  });

  final Tenant tenant;

  /// The sharing id of the link (the public functions take it, not the id).
  final String sharingId;
  final List<SongAdditionalField> additionalFields;

  int get id => tenant.id!;
}

/// Columns the public pages show of a tenant, a Werk and a group (the same
/// lists as `supabase/sql/public_song_sharing.sql`, without the Sammlung,
/// which the database checks for these queries). Everything else (the
/// registration link, deleted files, internal group details …) stays
/// inside the group.
const publicTenantColumns = 'id, shortName, longName, type, song_sharing_id, song_additional_fields';
const publicSongColumns =
    'id, tenantId, name, number, prefix, link, files, withChoir, withSolo, withOrchestra, '
    'instrument_ids, category, category_ids, additional_fields';
const publicGroupColumns = 'id, tenantId, name, maingroup, category, sort_order';

/// Whether [e] says the public function is not installed yet (Stufe 1 of
/// `public_song_sharing.sql` not run): then the narrow direct query below
/// takes over, so the app works in both orders.
bool isMissingPublicFunction(Object e) =>
    e is PostgrestException && (e.code == 'PGRST202' || e.code == '42883');

/// Read-only access for the public song share pages
/// (`https://attendix.de/<song_sharing_id>[/<songId>]`, Ionic `:songSharingId`).
///
/// There is no logged-in tenant here, so this repository is not
/// [TenantAwareRepository]. The data comes from the `public_song_share_*`
/// functions, which resolve the tenant from the (unguessable)
/// `song_sharing_id` and return only public columns. Without them the
/// fallback queries select the same columns and filter by the tenant id
/// that was resolved from the sharing id.
class PublicSongRepository extends BaseRepository {
  PublicSongRepository(super.ref);

  Future<Object?> _call(String fn, Map<String, dynamic> params, Future<Object?> Function() fallback) async {
    try {
      return await supabase.rpc(fn, params: params);
    } catch (e) {
      if (isMissingPublicFunction(e)) return fallback();
      rethrow;
    }
  }

  /// Rows of a list answer ([Map]s only).
  static List<Map<String, dynamic>> _rows(Object? response) => [
        if (response is List)
          for (final row in response)
            if (row is Map) Map<String, dynamic>.from(row),
      ];

  /// A Werk the public page may show: Repertoire or a Sammlung of the public
  /// link (`collection_public` from the function; the fallback has no
  /// Sammlungen and leaves this to the database).
  @visibleForTesting
  static bool isPublicWerkRow(Map<String, dynamic> row) =>
      row['collection_id'] == null || row['collection_public'] != false;

  /// Resolve the tenant of a sharing id (`tenants` has no tenantId column,
  /// it is selected by its `song_sharing_id`).
  Future<SharedSongTenant?> getTenantBySongSharingId(String sharingId) async {
    if (sharingId.trim().isEmpty) return null;
    try {
      final response = await _call(
        'public_song_share_tenant',
        {'p_sharing_id': sharingId},
        () => supabase.from('tenants').select(publicTenantColumns).eq('song_sharing_id', sharingId.trim()).maybeSingle(),
      );
      if (response is! Map || response.isEmpty) return null;
      final row = Map<String, dynamic>.from(response);
      return SharedSongTenant(
        tenant: Tenant.fromJson(row),
        sharingId: sharingId,
        additionalFields: SongAdditionalField.listFromJson(row['song_additional_fields']),
      );
    } catch (e, stack) {
      handleError(e, stack, 'getTenantBySongSharingId');
      rethrow;
    }
  }

  /// All songs of the shared tenant (paginated like [SongRepository.getSongs]).
  Future<List<Song>> getSongs(SharedSongTenant shared) async {
    try {
      final response = await _call('public_song_share_songs', {'p_sharing_id': shared.sharingId}, () async {
        final tenantId = shared.id;
        const pageSize = 1000;
        final rows = <dynamic>[];
        for (var from = 0;; from += pageSize) {
          final page = await supabase
              .from('songs')
              .select(publicSongColumns)
              .eq('tenantId', tenantId)
              .order('number', ascending: true)
              .order('id', ascending: true)
              .range(from, from + pageSize - 1);
          rows.addAll(page);
          if (page.length < pageSize) break;
        }
        return rows;
      });
      return [
        for (final row in _rows(response))
          if (isPublicWerkRow(row)) Song.fromJson(row),
      ];
    } catch (e, stack) {
      handleError(e, stack, 'getSongs');
      rethrow;
    }
  }

  /// One song of the shared tenant (null when gone or not public).
  Future<Song?> getSong(int songId, SharedSongTenant shared) async {
    try {
      final response = await _call(
        'public_song_share_songs',
        {'p_sharing_id': shared.sharingId, 'p_werk_id': songId},
        () async {
          final tenantId = shared.id;
          final row = await supabase
              .from('songs')
              .select(publicSongColumns)
              .eq('id', songId)
              .eq('tenantId', tenantId)
              .maybeSingle();
          return row == null ? const <Object>[] : [row];
        },
      );
      final row = _rows(response).where((r) => r['id'] == songId).firstOrNull;
      if (row == null || !isPublicWerkRow(row)) return null;
      return sortSongFiles(Song.fromJson(row));
    } catch (e, stack) {
      handleError(e, stack, 'getSong');
      rethrow;
    }
  }

  /// Song categories of the shared tenant
  Future<List<SongCategory>> getSongCategories(SharedSongTenant shared) async {
    try {
      final response = await _call(
        'public_song_share_song_categories',
        {'p_sharing_id': shared.sharingId},
        () {
          final tenantId = shared.id;
          return supabase
              .from('song_categories')
              .select('id, tenant_id, name, index')
              .eq('tenant_id', tenantId)
              .order('index', ascending: true);
        },
      );
      return _rows(response).map(SongCategory.fromJson).toList();
    } catch (e, stack) {
      handleError(e, stack, 'getSongCategories');
      rethrow;
    }
  }

  /// Groups (instruments) of the shared tenant
  Future<List<Group>> getGroups(SharedSongTenant shared) async {
    try {
      final response = await _call(
        'public_song_share_groups',
        {'p_sharing_id': shared.sharingId},
        () {
          final tenantId = shared.id;
          return supabase
              .from('instruments')
              .select(publicGroupColumns)
              .eq('tenantId', tenantId)
              .order('category', ascending: true)
              .order('name', ascending: true);
        },
      );
      return _rows(response).map(Group.fromJson).toList();
    } catch (e, stack) {
      handleError(e, stack, 'getGroups');
      rethrow;
    }
  }

  /// Group categories of the shared tenant
  Future<List<GroupCategory>> getGroupCategories(SharedSongTenant shared) async {
    try {
      final response = await _call(
        'public_song_share_group_categories',
        {'p_sharing_id': shared.sharingId},
        () {
          final tenantId = shared.id;
          return supabase
              .from('group_categories')
              .select('id, tenant_id, name, sort_order')
              .eq('tenant_id', tenantId)
              .order('name', ascending: true);
        },
      );
      return _rows(response).map(GroupCategory.fromJson).toList();
    } catch (e, stack) {
      handleError(e, stack, 'getGroupCategories');
      rethrow;
    }
  }

  /// Current (upcoming) songs of the shared tenant
  Future<List<CurrentSongsGroup>> getCurrentSongs(SharedSongTenant shared) async {
    try {
      // The start of the visitor's day, like the app's own list
      // (loadCurrentSongsForTenant).
      final now = DateTime.now();
      final from = DateTime(now.year, now.month, now.day).toUtc().toIso8601String();
      Object? response;
      try {
        response = await supabase.rpc(
          'public_song_share_current',
          params: {'p_sharing_id': shared.sharingId, 'p_from': from},
        );
      } catch (e) {
        if (!isMissingPublicFunction(e)) rethrow;
        final tenantId = shared.id;
        return await loadCurrentSongsForTenant(supabase, tenantId, songColumns: publicSongColumns);
      }
      if (response is! Map) return const [];
      return currentSongsFromRows(
        [
          for (final row in _rows(response['history']))
            if (row['song'] is! Map || isPublicWerkRow(Map<String, dynamic>.from(row['song'] as Map))) row,
        ],
        _rows(response['types']),
      );
    } catch (e, stack) {
      handleError(e, stack, 'getCurrentSongs');
      rethrow;
    }
  }
}
