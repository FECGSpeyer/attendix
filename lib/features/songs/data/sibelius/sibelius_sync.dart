import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/providers/song_providers.dart';
import '../../../../core/services/native/document_opener.dart';
import '../../../../core/services/song_file_removed.dart';
import '../../../../core/services/song_file_service.dart';
import '../../../../data/models/song/song.dart';
import '../../../../l10n/l10n.dart';
import '../removed_files.dart';
import 'sibelius_logic.dart';

part 'sibelius_models.dart';
part 'sibelius_hint.dart';

/// REDESIGN (Mac and Windows app): keeps the scores opened with "In Sibelius bearbeiten"
/// in step with Attendix (see rd_sibelius_logic.dart).
///
/// While any copy is open the copies are compared every
/// [rdSibeliusPollInterval]; a save is uploaded once its file stayed the
/// same for one interval (Sibelius writes it in several steps). New part
/// PDFs of a work folder wait in [RdSibeliusState.parts] until the Werk page
/// is shown, which offers them as the new Stimmen.
class RdSibeliusSync extends Notifier<RdSibeliusState> {
  /// Test seams.
  @visibleForTesting
  static Future<Directory?> Function() downloadsDirectory = getDownloadsDirectory;
  @visibleForTesting
  static Future<bool> Function(Uri uri) openFile = openDocumentInApp;
  @visibleForTesting
  static Future<void> Function() bringToFront = _bringAppToFront;
  @visibleForTesting
  static Future<Uint8List> Function(File file) readFile = _readFile;

  static Future<Uint8List> _readFile(File file) => file.readAsBytes();

  final StreamController<RdSibeliusEvent> _events = StreamController.broadcast();

  /// Saves to show (the Werk page or the app shows them as toasts).
  Stream<RdSibeliusEvent> get events => _events.stream;

  List<RdSibeliusCheckout> _checkouts = [];
  Map<String, int> _partsSince = {};

  /// Files asked about ([RdSibeliusOpen.newerInAttendix]): path → the
  /// account, the Attendix file, the content of the file there and the
  /// version of Attendix (loaded once) when the question was asked.
  final Map<String, ({String? userId, String url, String localHash, String serverHash, Uint8List bytes})> _asked = {};

  /// Files in the work folders not kept in step (any more): path → what
  /// they were (see [RdKnownCopy]), so they are opened again instead of a
  /// new copy next to them.
  Map<String, RdKnownCopy> _known = {};
  Future<void>? _loading;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  /// When the app came to the front last (ms).
  int? _resumedAt;

  /// Parts folders a Werk page is showing right now (see [takeParts]).
  final Set<String> _offered = {};
  Future<void> _scanning = Future<void>.value();
  bool _busy = false;

  /// Saves not yet settled: path → (modified, size, first seen).
  final Map<String, (int, int, int)> _pending = {};

  /// Saves that cannot be read yet: path → (modified, size). Word on
  /// Windows keeps an open document locked until it is closed; the save is
  /// read again every poll, without "Lädt hoch …" in between.
  final Map<String, (int, int)> _locked = {};

  /// Copies being uploaded right now.
  final Set<String> _uploading = {};

  /// Saves that went up as a copy, of every account (the state shows only
  /// those of the signed-in one).
  List<RdSibeliusConflict> _conflicts = const [];

  /// Copies not found: path → since when (ms).
  final Map<String, int> _missingSince = {};

  /// Parts folders not yet settled: folder → (count, newest, first seen).
  final Map<String, (int, int, int)> _pendingParts = {};

  /// Parts folder → end mark ([rdSibeliusExportDone], ms) already handled.
  final Map<String, int> _exportDone = {};

  @override
  RdSibeliusState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _lifecycle?.dispose();
      _events.close();
    });
    if (rdSibeliusSupported) {
      // Another account signed in: only its own copies, notices and parts
      // show (its parts folders are looked at again right away).
      ref.listen(authStateProvider, (_, _) {
        _publish();
        if (_checkouts.isNotEmpty) unawaited(_scan());
      });
      // Back online: saves that are only on the Mac go up right away.
      ref.listen<AsyncValue<bool>>(connectivityProvider, (previous, next) {
        if (next.valueOrNull == true && previous?.valueOrNull != true) _retryNow();
      });
    }
    return const RdSibeliusState();
  }

  /// Picks up copies of an earlier start (called once the app is up).
  Future<void> start() async {
    if (!rdSibeliusSupported) return;
    await _load();
    _publish();
    if (_lifecycle == null) {
      // Back in the app: failed uploads get another try right away. The
      // start counts as coming to the front (the plug-in may start the app).
      _lifecycle = AppLifecycleListener(onResume: _onResume);
      _onResume();
      return;
    }
    _schedule();
  }

  void _onResume() {
    _resumedAt = DateTime.now().millisecondsSinceEpoch;
    _retryNow();
  }

  /// "Erneut hochladen": tries failed uploads again now.
  void retry() => _retryNow();

  /// Tries failed uploads again now instead of after their pause.
  /// Waits for a comparison that runs (its failed try would set the pause
  /// again afterwards).
  void _retryNow() {
    unawaited(
      _exclusive(() async {
        _checkouts = [for (final c in _checkouts) c.failedModified == null ? c : c.copyWith(failedAt: 0)];
        _schedule();
      }),
    );
    unawaited(_scan());
  }

  /// Reads the stored copies once (every caller waits for the same read).
  Future<void> _load() => _loading ??= _read();

  Future<void> _read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = rdSibeliusStateFromJson(prefs.getString(_prefsKey));
      _checkouts = [...stored.checkouts, ..._checkouts];
      _partsSince = {...stored.partsSince, ..._partsSince};
      _known = {...rdKnownCopiesFromJson(prefs.getString(_knownKey)), ..._known};
    } catch (e) {
      debugPrint('[RdSibeliusSync] load failed: $e');
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, rdSibeliusStateJson(_checkouts, _partsSince));
      await prefs.setString(_knownKey, rdKnownCopiesJson(_known));
    } catch (e) {
      debugPrint('[RdSibeliusSync] save failed: $e');
    }
  }

  void _schedule() {
    if (_checkouts.isEmpty) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    // A tick is skipped while a comparison (e.g. a slow upload) still runs.
    _timer ??= Timer.periodic(rdSibeliusPollInterval, (_) {
      if (!_busy) unawaited(_scan());
    });
  }

  /// Real path of Downloads › Attendix Noten (the sandbox reaches
  /// Downloads through its container; Sibelius gets the real path). Another
  /// file of that name in Downloads is left alone: " (2)" … then.
  Future<Directory?> _root() async {
    final downloads = await downloadsDirectory();
    if (downloads == null) return null;
    var path = downloads.path;
    // Windows: the path as Windows names "Downloads" (also when it was moved
    // to another drive), as "Im Ordner zeigen" checks it.
    if (defaultTargetPlatform != TargetPlatform.windows) {
      try {
        path = await Directory(path).resolveSymbolicLinks();
      } catch (_) {
        // Keep the path as it is.
      }
    }
    // Still inside the container (no link there): the real Downloads.
    final container = path.indexOf('/Library/Containers/');
    // Without a trailing "\" or "/" (Downloads at a drive root is "D:\"):
    // else the copy paths get an empty segment Explorer is not handed.
    final base = container > 0 ? '${path.substring(0, container)}/Downloads' : rdWithoutTrailingSeparator(path);
    var root = '$base/$rdSibeliusRootFolder';
    for (var n = 2; n < 100; n++) {
      final type = FileSystemEntity.typeSync(root);
      if (type == FileSystemEntityType.notFound || type == FileSystemEntityType.directory) break;
      root = '$base/$rdSibeliusRootFolder ($n)';
    }
    return Directory(root);
  }

  /// Home folder of the user (for the Sibelius plug-ins folder).
  Future<String?> home() async {
    final root = await _root();
    return root == null ? null : rdRealHome(root.path);
  }

  /// Copies [file] of the Werk into its work folder (unless a copy with
  /// changes not yet in Attendix is there) and opens it in Sibelius.
  ///
  /// The copy has one place per Werk and file (Downloads › Attendix Noten ›
  /// Gruppe › Werk › Name): a file left there by an earlier opening is
  /// opened again ([_place]), so no "Partitur (2).sib" piles up.
  Future<RdSibeliusOpen> edit({
    required SongFileService service,
    required int songId,
    required String songName,
    int? songNumber,
    required String groupName,
    int? mainGroupId,
    required SongFile file,
    RdNewerChoice? newer,
  }) async {
    await start();
    final tenantId = service.tenantId;
    final userId = ref.read(supabaseClientProvider).auth.currentUser?.id;
    if (tenantId == null || userId == null) return RdSibeliusOpen.notOpened;

    final root = await _root();
    if (root == null) return RdSibeliusOpen.noFolder;

    // Changes to the copies wait for a comparison that runs (its upload
    // would write back the copy as it was before).
    final prepared = await _exclusive<Object>(() async {
      // Only an own copy is reused: saves of a copy of another account (switched
      // accounts) are uploaded only when that account is back.
      var checkout = _checkouts.where((c) => c.userId == userId && c.matches(tenantId, songId, file)).firstOrNull;
      // Replaced in Attendix meanwhile (new address): the own copy of the
      // same file of the Werk is still that file (no "Partitur (2).sib").
      final copyName = _copyName(file);
      checkout ??=
          _checkouts
              .where(
                (c) =>
                    c.userId == userId &&
                    c.tenantId == tenantId &&
                    c.songId == songId &&
                    copyName != null &&
                    rdSamePath(_plainCopyName(c.fileName, c.storageName, c.url), copyName),
              )
              .firstOrNull;
      // Whether this opening starts a new copy (taken back when the file
      // does not open), and whether its file was written new.
      var created = false;
      var newFile = false;
      // What was known of a file left there before, and whether it was
      // written now (both for taking the copy back).
      RdKnownCopy? previous;
      var written = false;
      final local = checkout == null ? null : File(checkout.path);
      var localChanged = false;
      if (checkout != null && local != null && await local.exists()) {
        // Only compared when it matters (a newer file in Attendix or a
        // failed upload): the same copy is brought to the front either way.
        if (checkout.url != file.url || checkout.failedModified != null) {
          try {
            localChanged = sha256.convert(await readFile(local)).toString() != checkout.hash;
          } on FileSystemException catch (e) {
            // Locked (open in Word on Windows): it may hold changes, so it
            // is never overwritten; Word is brought to the front.
            debugPrint('[RdSibeliusSync] ${checkout.path} not readable: $e');
            localChanged = true;
          }
        }
        // A save whose upload failed gets another try now.
        if (localChanged && checkout.failedModified != null) _replace(checkout = checkout.copyWith(failedAt: 0));
      } else {
        // Its file was deleted in the Finder: a fresh copy takes its place.
        final stale = checkout?.path;
        if (stale != null) {
          _checkouts = [
            for (final c in _checkouts)
              if (c.path != stale) c,
          ];
          _pending.remove(stale);
          _locked.remove(stale);
          _missingSince.remove(stale);
          await _save();
          _publish();
        }
        checkout = null;
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      if (checkout == null) {
        // New copy: at the place of the file, or the file left there before.
        final name = _copyName(file);
        if (name == null) return RdSibeliusOpen.notOpened;
        final dir = await _workDir(root, tenantId, songId, groupName, songNumber, songName);
        if (dir == null) return RdSibeliusOpen.noFolder;
        final place = await _place(
          service,
          dir,
          name,
          file,
          tenantId: tenantId,
          songId: songId,
          userId: userId,
          forEditing: true,
          newer: newer,
        );
        if (place == null) return RdSibeliusOpen.notOpened;
        if (place.ask) return RdSibeliusOpen.newerInAttendix;
        if (place.busy) return RdSibeliusOpen.busy;
        previous = _knownAt(place.path);
        if (place.bytes != null && !await _write(place.path, place.bytes!)) return RdSibeliusOpen.noFolder;
        written = place.bytes != null;
        created = true;
        newFile = place.fresh;
        final stat = await File(place.path).stat();
        checkout = RdSibeliusCheckout(
          path: place.path,
          tenantId: tenantId,
          songId: songId,
          userId: userId,
          url: file.url,
          storageName: file.storageName,
          fileName: file.fileName,
          instrumentId: file.instrumentId,
          note: file.note,
          mainGroupId: mainGroupId,
          hash: place.hash,
          modified: stat.modified.millisecondsSinceEpoch,
          openedAt: now,
        );
        _adopt(checkout);
        await _save();
      } else if (!localChanged && checkout.url != file.url) {
        // The copy is unchanged and Attendix has a newer one.
        final bytes = await service.downloadFileBytes(file.url);
        if (bytes == null) return RdSibeliusOpen.notOpened;
        // Saved in Sibelius meanwhile: never overwritten.
        var savedMeanwhile = true;
        try {
          savedMeanwhile = sha256.convert(await readFile(File(checkout.path))).toString() != checkout.hash;
        } on FileSystemException catch (e) {
          debugPrint('[RdSibeliusSync] ${checkout.path} not readable: $e');
        }
        if (savedMeanwhile) {
          _replace(checkout = checkout.copyWith(openedAt: now));
          await _save();
          _publish();
          _schedule();
          return (path: checkout.path, created: false, newFile: false, previous: null, written: false);
        }
        if (!await _write(checkout.path, bytes)) return RdSibeliusOpen.noFolder;
        final stat = await File(checkout.path).stat();
        checkout = RdSibeliusCheckout(
          path: checkout.path,
          tenantId: tenantId,
          songId: songId,
          userId: userId,
          url: file.url,
          storageName: file.storageName,
          fileName: file.fileName,
          instrumentId: file.instrumentId,
          note: file.note,
          mainGroupId: mainGroupId,
          hash: sha256.convert(bytes).toString(),
          modified: stat.modified.millisecondsSinceEpoch,
          openedAt: now,
        );
        _adopt(checkout);
        await _save();
      } else {
        _replace(checkout = checkout.copyWith(openedAt: now));
        await _save();
      }
      _publish();
      _schedule();
      return (path: checkout.path, created: created, newFile: newFile, previous: previous, written: written);
    });
    if (prepared is RdSibeliusOpen) return prepared;
    final (:path, :created, :newFile, :previous, :written) =
        prepared as ({String path, bool created, bool newFile, RdKnownCopy? previous, bool written});

    final opened = await openFile(Uri.file(path));
    if (!opened && created) await _takeBack(path, delete: newFile, previous: previous, written: written);
    return opened ? RdSibeliusOpen.opened : RdSibeliusOpen.notOpened;
  }

  /// Opens [file] of the Werk in Sibelius without keeping it in step (no
  /// right to edit the Werk): from the same place as [edit], so opening it
  /// again opens the same file (with the changes made there) instead of a
  /// new download "Partitur (1).sib" each time. A copy the signed-in
  /// account keeps in step opens as it is.
  Future<RdSibeliusOpen> view({
    required SongFileService service,
    required int songId,
    required String songName,
    int? songNumber,
    required String groupName,
    required SongFile file,
    RdNewerChoice? newer,
  }) async {
    await start();
    final tenantId = service.tenantId;
    if (tenantId == null) return RdSibeliusOpen.notOpened;
    final userId = ref.read(supabaseClientProvider).auth.currentUser?.id;
    final root = await _root();
    if (root == null) return RdSibeliusOpen.noFolder;

    final prepared = await _exclusive<Object>(() async {
      final own = _checkouts.where((c) => c.userId == userId && c.matches(tenantId, songId, file)).firstOrNull;
      if (own != null && await File(own.path).exists()) return own.path;
      final name = _copyName(file);
      if (name == null) return RdSibeliusOpen.notOpened;
      final dir = await _workDir(root, tenantId, songId, groupName, songNumber, songName);
      if (dir == null) return RdSibeliusOpen.noFolder;
      final place = await _place(
        service,
        dir,
        name,
        file,
        tenantId: tenantId,
        songId: songId,
        userId: userId,
        newer: newer,
      );
      if (place != null && place.ask) return RdSibeliusOpen.newerInAttendix;
      if (place != null && place.busy) return RdSibeliusOpen.busy;
      // An answer that cannot be carried out (offline): never the old file
      // in place of the one chosen.
      if (place == null && newer != null) return RdSibeliusOpen.notOpened;
      if (place == null) {
        // Not loaded (offline?): the newest file of this account opens as it is.
        for (final e in _known.entries.toList().reversed) {
          final known = rdKnownCopyOf(e.value, tenantId, songId);
          if (known == null || known.url.isEmpty || known.userId != userId || !rdSamePath(known.name, name)) continue;
          if (!rdIsCopyOf(e.key, dir.path, name) || _checkouts.any((c) => rdSamePath(c.path, e.key))) continue;
          if (await File(e.key).exists()) return e.key;
        }
        return RdSibeliusOpen.notOpened;
      }
      if (place.bytes != null && !await _write(place.path, place.bytes!)) return RdSibeliusOpen.noFolder;
      final previous = _knownAt(place.path);
      _remember(place.path, (
        url: file.url,
        hash: place.hash,
        tenantId: tenantId,
        songId: songId,
        userId: userId,
        edited: false,
        name: name,
      ));
      await _save();
      return (path: place.path, fresh: place.bytes != null && place.fresh, hash: place.hash, previous: previous);
    });
    if (prepared is RdSibeliusOpen) return prepared;
    if (prepared is String) return await openFile(Uri.file(prepared)) ? RdSibeliusOpen.opened : RdSibeliusOpen.notOpened;
    final (:path, :fresh, :hash, :previous) = prepared as ({String path, bool fresh, String hash, RdKnownCopy? previous});
    if (await openFile(Uri.file(path))) return RdSibeliusOpen.opened;
    // Sibelius missing: a file written new goes again (the caller opens the
    // file as before); one left there before stays as it was known.
    await _exclusive(() async {
      try {
        final copy = File(path);
        if (fresh) {
          if (await copy.exists() && sha256.convert(await readFile(copy)).toString() == hash) await copy.delete();
          _forget(path);
        } else if (previous != null) {
          _remember(path, previous);
        } else {
          _forget(path);
        }
        await _save();
      } catch (e) {
        debugPrint('[RdSibeliusSync] $path: $e');
      }
    });
    return RdSibeliusOpen.notOpened;
  }

  /// File name of the copy of [file], with the stored extension (the app
  /// that opens it is picked by it); null for anything but a score or a
  /// Word document (on Windows a stored ".exe" or ".bat" would run).
  String? _copyName(SongFile file) {
    final name = _plainCopyName(file.fileName, file.storageName, file.url);
    return rdIsSibeliusName(name) || rdIsWordName(name) ? name : null;
  }

  static String _plainCopyName(String fileName, String? storageName, String url) => rdSafePathSegment(
    SongFileService.withStoredExtension(fileName, storageName ?? Uri.tryParse(url)?.path ?? ''),
    fallback: 'Partitur.sib',
  );

  /// The work folder of the Werk (created when missing), null when it
  /// cannot be created. Another Werk with the same name and number (a copy
  /// kept in step or a file left there) has its own folder: its files and
  /// Stimmen folder must not be taken for this one.
  Future<Directory?> _workDir(
    Directory root,
    int tenantId,
    int songId,
    String groupName,
    int? songNumber,
    String songName,
  ) async {
    var folder =
        '${root.path}/${rdSafePathSegment(groupName, fallback: 'Gruppe')}/'
        '${rdSibeliusWorkFolder(number: songNumber, name: songName)}';
    bool inFolder(String path) => rdSamePath(File(path).parent.path, folder);
    final foreign =
        _checkouts.any((c) => inFolder(c.path) && (c.tenantId != tenantId || c.songId != songId)) ||
        _known.entries.any((e) => inFolder(e.key) && (e.value.tenantId != tenantId || e.value.songId != songId));
    if (foreign) folder = '$folder ($songId)';
    final dir = Directory(folder);
    try {
      await dir.create(recursive: true);
    } catch (e) {
      debugPrint('[RdSibeliusSync] no work folder: $e');
      return null;
    }
    return dir;
  }

  /// What Attendix knows of the file at [path] (on Windows in any case).
  RdKnownCopy? _knownAt(String path) {
    final exact = _known[path];
    if (exact != null) return exact;
    for (final e in _known.entries) {
      if (rdSamePath(e.key, path)) return e.value;
    }
    return null;
  }

  /// Where a copy of [file] named [name] goes in [dir], and what to write
  /// there ([_Place.bytes], null: the file there is opened as it is). The
  /// place is `dir/name`, or a numbered copy of it Attendix wrote before
  /// ("Partitur (2).sib"); one a copy kept in step uses is skipped. A file
  /// already there ([RdExistingCopy]) is opened again when it is still that
  /// file of Attendix for [userId] ([rdKnownCopyCurrent], [forEditing]: only
  /// one that account kept in step) or has its content, replaced when it is
  /// unchanged but Attendix has a newer version. When it holds changes
  /// Attendix does not have and Attendix has another version, the person
  /// decides ([newer]; null: [_Place.ask], nothing is written): their file
  /// opens as it is, or the version of Attendix replaces it. So there is
  /// always one file, no "Partitur (2).sib" (only when another account keeps
  /// the place in step). Null when the file cannot be loaded.
  Future<_Place?> _place(
    SongFileService service,
    Directory dir,
    String name,
    SongFile file, {
    required int tenantId,
    required int songId,
    required String? userId,
    bool forEditing = false,
    RdNewerChoice? newer,
  }) async {
    final base = '${dir.path}/$name';
    bool inUse(String path) => _checkouts.any((c) => rdSamePath(c.path, path));
    if (newer != null) {
      // The answer holds only for the file as it was asked about (not saved
      // again meanwhile, same account and Attendix file); else asked again.
      final asked = _asked.remove(base);
      if (asked != null && asked.userId == userId && asked.url == file.url && !inUse(base)) {
        if (await _hashOf(base) == asked.localHash) {
          return switch (newer) {
            // Their file as it is: for editing, the next save replaces the
            // version in Attendix (which stays restorable).
            RdNewerChoice.mine => (path: base, bytes: null, hash: asked.serverHash, fresh: false, ask: false, busy: false),
            RdNewerChoice.load => (path: base, bytes: asked.bytes, hash: asked.serverHash, fresh: false, ask: false, busy: false),
          };
        }
      }
    }
    // The place itself first, then numbered copies Attendix wrote before.
    final candidates = <String>[
      if (!inUse(base) && await File(base).exists()) base,
      for (final e in _known.entries)
        if (!rdSamePath(e.key, base) &&
            rdIsCopyOf(e.key, dir.path, name) &&
            rdSamePath(e.value.name, name) &&
            !inUse(e.key) &&
            await File(e.key).exists())
          e.key,
    ];
    for (final path in candidates) {
      final known = rdKnownCopyOf(_knownAt(path), tenantId, songId);
      if (rdKnownCopyCurrent(known, file.url, userId: userId, forEditing: forEditing)) {
        return (path: path, bytes: null, hash: known!.hash, fresh: false, ask: false, busy: false);
      }
    }
    final bytes = await service.downloadFileBytes(file.url);
    if (bytes == null) return null;
    final serverHash = sha256.convert(bytes).toString();
    String? askAbout;
    for (final path in candidates) {
      // A file left there by another Werk or before Attendix knew it is
      // only taken with the same content.
      final known = rdKnownCopyOf(_knownAt(path), tenantId, songId);
      final localHash = await _hashOf(path);
      // Not readable (open in Word on Windows): it may hold changes and is
      // neither asked about nor replaced.
      if (localHash == null && rdSamePath(path, base)) {
        return (path: base, bytes: null, hash: serverHash, fresh: false, ask: false, busy: true);
      }
      switch (rdExistingCopyChoice(localHash: localHash, serverHash: serverHash, known: known)) {
        case RdExistingCopy.reuse:
          return (path: path, bytes: null, hash: serverHash, fresh: false, ask: false, busy: false);
        case RdExistingCopy.overwrite:
          return (path: path, bytes: bytes, hash: serverHash, fresh: false, ask: false, busy: false);
        case RdExistingCopy.besides:
          // Changes of another account here are never offered as "Deine
          // Datei": its file stays, this one goes next to it.
          if (rdSamePath(path, base) && (known == null || known.userId == userId)) askAbout = localHash;
      }
    }
    if (askAbout != null) {
      _asked[base] = (userId: userId, url: file.url, localHash: askAbout, serverHash: serverHash, bytes: bytes);
      return (path: base, bytes: null, hash: serverHash, fresh: false, ask: true, busy: false);
    }
    return (path: _freePath(dir.path, name), bytes: bytes, hash: serverHash, fresh: true, ask: false, busy: false);
  }

  /// SHA-256 of the file at [path]; null when it is missing or cannot be
  /// read (locked).
  Future<String?> _hashOf(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      return sha256.convert(await readFile(file)).toString();
    } on FileSystemException catch (e) {
      debugPrint('[RdSibeliusSync] $path not readable: $e');
      return null;
    }
  }

  /// Writes [bytes] to [path]; false when that fails.
  Future<bool> _write(String path, Uint8List bytes) async {
    try {
      await File(path).writeAsBytes(bytes, flush: true);
      return true;
    } catch (e) {
      debugPrint('[RdSibeliusSync] write failed: $e');
      return false;
    }
  }

  /// [checkout] is kept in step from now on (in place of any copy of its path).
  void _adopt(RdSibeliusCheckout checkout) {
    final path = checkout.path;
    _forget(path);
    _checkouts = [
      for (final c in _checkouts)
        if (!rdSamePath(c.path, path)) c,
      checkout,
    ];
    final parts = '${File(path).parent.path}/$rdSibeliusPartsFolder';
    // Parts exported before (an earlier copy) are not offered again.
    _partsSince.putIfAbsent(parts, () => DateTime.now().millisecondsSinceEpoch);
  }

  /// [checkout] is not kept in step any more; its file stays, and what it
  /// is is remembered (opened again next time, see [_place]).
  void _release(RdSibeliusCheckout checkout) {
    if (!File(checkout.path).existsSync()) return;
    _remember(checkout.path, (
      url: checkout.url,
      hash: checkout.hash,
      tenantId: checkout.tenantId,
      songId: checkout.songId,
      userId: checkout.userId,
      edited: true,
      name: _plainCopyName(checkout.fileName, checkout.storageName, checkout.url),
    ));
  }

  /// The file of [checkout] holds changes that were given up: it stays and
  /// keeps its place (and its Werk folder), but is never opened as it is or
  /// replaced (see [RdKnownCopy]).
  void _block(RdSibeliusCheckout checkout) {
    if (!File(checkout.path).existsSync()) {
      _forget(checkout.path);
      return;
    }
    _remember(checkout.path, (
      url: '',
      hash: '',
      tenantId: checkout.tenantId,
      songId: checkout.songId,
      userId: checkout.userId,
      edited: false,
      name: _plainCopyName(checkout.fileName, checkout.storageName, checkout.url),
    ));
  }

  /// Remembers the file at [path] as [known] (as the newest, see
  /// [rdKnownCopiesMax]).
  void _remember(String path, RdKnownCopy known) {
    _forget(path);
    _known[path] = known;
    while (_known.length > rdKnownCopiesMax) {
      _known.remove(_known.keys.first);
    }
  }

  /// Forgets the file at [path] (on Windows in any case).
  void _forget(String path) => _known.removeWhere((key, _) => rdSamePath(key, path));

  /// The new copy at [path] did not open (Sibelius or Word missing): it is
  /// not kept in step, and its file goes again while it is unchanged and
  /// was written new ([delete]). A file left there before stays as it was
  /// known ([previous]; when the version of Attendix replaced it, [written],
  /// as only opened).
  Future<void> _takeBack(String path, {required bool delete, RdKnownCopy? previous, bool written = false}) async {
    await _exclusive(() async {
      final checkout = _checkouts.where((c) => c.path == path).firstOrNull;
      if (checkout == null) return;
      _checkouts = [
        for (final c in _checkouts)
          if (c.path != path) c,
      ];
      _pending.remove(path);
      _locked.remove(path);
      _missingSince.remove(path);
      try {
        final file = File(path);
        if (delete && await file.exists() && sha256.convert(await readFile(file)).toString() == checkout.hash) {
          await file.delete();
        } else if (await file.exists()) {
          if (written && !delete) {
            _remember(path, (
              url: checkout.url,
              hash: checkout.hash,
              tenantId: checkout.tenantId,
              songId: checkout.songId,
              userId: checkout.userId,
              edited: false,
              name: _plainCopyName(checkout.fileName, checkout.storageName, checkout.url),
            ));
          } else if (previous != null) {
            _remember(path, previous);
          } else if (!delete) {
            _forget(path);
          }
        }
      } catch (e) {
        debugPrint('[RdSibeliusSync] $path: $e');
      }
      await _save();
      _publish();
      _schedule();
    });
  }

  /// [name] in [dir], with " (2)" … when another copy or file has that path.
  String _freePath(String dir, String name) {
    bool used(String path) => _checkouts.any((c) => rdSamePath(c.path, path)) || File(path).existsSync();
    var path = '$dir/$name';
    final dot = name.lastIndexOf('.');
    for (var n = 2; used(path); n++) {
      path = dot > 0 ? '$dir/${name.substring(0, dot)} ($n)${name.substring(dot)}' : '$dir/$name ($n)';
    }
    return path;
  }

  /// Runs [task] after the comparison that runs (and before the next one).
  Future<T> _exclusive<T>(Future<T> Function() task) {
    // The timer skips its ticks meanwhile.
    final result = _scanning.then((_) async {
      _busy = true;
      try {
        return await task();
      } finally {
        _busy = false;
      }
    });
    _scanning = result.then<void>(
      (_) {},
      onError: (Object e) {
        debugPrint('[RdSibeliusSync] $e');
      },
    );
    return result;
  }

  /// One comparison at a time.
  Future<void> _scan() =>
      _scanning = _scanning
          .then((_) async {
            _busy = true;
            try {
              await _scanOnce();
            } finally {
              _busy = false;
            }
          })
          .catchError((Object e) {
            debugPrint('[RdSibeliusSync] scan failed: $e');
          });

  @visibleForTesting
  Future<void> scanNow() => _scan();

  Future<void> _scanOnce() async {
    final userId = ref.read(supabaseClientProvider).auth.currentUser?.id;
    final now = DateTime.now().millisecondsSinceEpoch;
    var changed = false;
    final gone = <String>{};
    for (final checkout in List.of(_checkouts)) {
      try {
        final result = await _scanCheckout(checkout, userId, now);
        if (result == null) {
          gone.add(checkout.path);
        } else if (result) {
          changed = true;
        }
      } catch (e) {
        // One unreadable copy does not stop the others.
        debugPrint('[RdSibeliusSync] ${checkout.path}: $e');
      }
    }
    if (gone.isNotEmpty) {
      // Idle for two weeks: its file is opened again next time (a file
      // that is gone is not remembered).
      for (final c in _checkouts) {
        if (gone.contains(c.path)) _release(c);
      }
      _checkouts = [
        for (final c in _checkouts)
          if (!gone.contains(c.path)) c,
      ];
      for (final path in gone) {
        _pending.remove(path);
        _locked.remove(path);
        _missingSince.remove(path);
      }
      changed = true;
    }
    await _scanParts(now);
    if (changed) await _save();
    _publish();
    _schedule();
  }

  /// Compares one copy: whether its record changed, null when it is not
  /// kept in step any more.
  Future<bool?> _scanCheckout(RdSibeliusCheckout checkout, String? userId, int now) async {
    final file = File(checkout.path);
    if (!await file.exists()) {
      // Moved or deleted: nothing to keep in step any more. Sibelius replaces
      // the file while saving, so it is let go only after a while.
      if (!await file.parent.exists()) return null;
      final since = _missingSince.putIfAbsent(checkout.path, () => now);
      return rdSibeliusCheckoutStale(checkout, now, missingSince: since) ? null : false;
    }
    _missingSince.remove(checkout.path);
    final stat = await file.stat();
    final modified = stat.modified.millisecondsSinceEpoch;
    if (modified == checkout.modified) {
      _pending.remove(checkout.path);
      _locked.remove(checkout.path);
      // Neither opened nor saved for long (and nothing new in the copy):
      // not kept in step any more.
      return rdSibeliusCheckoutStale(checkout, now) ? null : false;
    }
    final locked = _locked[checkout.path];
    if (modified == checkout.failedModified) {
      // Its upload failed (offline?): tried again after a pause.
      _pending.remove(checkout.path);
      final due = (checkout.failedAt ?? 0) + rdSibeliusRetryDelay(checkout.failCount).inMilliseconds;
      if (now < due) return false;
    } else if (locked != null) {
      // Not readable at the last poll: read again (a further save first
      // settles for one poll).
      if (locked != (modified, stat.size)) {
        _locked[checkout.path] = (modified, stat.size);
        return false;
      }
    } else {
      // Wait until the save is complete: unchanged for a while.
      final seen = _pending[checkout.path];
      if (seen == null || seen.$1 != modified || seen.$2 != stat.size) {
        _pending[checkout.path] = (modified, stat.size, now);
        // "Lädt hoch …" from the moment the save is seen.
        if (seen == null) _publish();
        return false;
      }
      if (now - seen.$3 < rdSibeliusSaveSettle.inMilliseconds) return false;
    }
    if (checkout.userId != userId) {
      _pending.remove(checkout.path);
      return false;
    }
    final Uint8List bytes;
    try {
      bytes = await readFile(file);
    } on FileSystemException catch (e) {
      // Locked (Word on Windows until the document is closed): waits,
      // shown as such, and is read again at the next poll.
      if (locked == null) debugPrint('[RdSibeliusSync] ${checkout.path} locked: $e');
      _pending.remove(checkout.path);
      _locked[checkout.path] = (modified, stat.size);
      return false;
    }
    _pending.remove(checkout.path);
    _locked.remove(checkout.path);
    final hash = sha256.convert(bytes).toString();
    if (hash == checkout.hash) {
      _replace(checkout.copyWith(modified: modified, clearFailed: true));
      return true;
    }
    return await _upload(checkout, bytes, hash, modified) ? true : null;
  }

  /// Shows the copies of the signed-in user in [state] (open, waiting and
  /// being uploaded) with its conflict notices and parts; nothing of
  /// another account on this device.
  void _publish() {
    final userId = ref.read(supabaseClientProvider).auth.currentUser?.id;
    final open = [
      for (final c in _checkouts)
        if (userId != null && c.userId == userId) c,
    ];
    final waiting = [
      for (final c in open)
        if (rdSibeliusUploadPending(c)) c,
    ];
    final conflicts = [
      for (final c in _conflicts)
        if (userId != null && c.userId == userId) c,
    ];
    final parts = {
      for (final e in state.parts.entries)
        if (userId != null && e.value.userId == userId) e.key: e.value,
    };
    final uploading = {
      for (final c in open)
        if (_uploading.contains(c.path) || _pending.containsKey(c.path)) c.path,
    };
    final locked = {
      for (final c in open)
        if (_locked.containsKey(c.path) && !uploading.contains(c.path)) c.path,
    };
    String key(List<RdSibeliusCheckout> list) => [
      for (final c in list) '${c.path}|${c.url}|${c.fileName}|${c.failedModified}|${c.openedAt}',
    ].join('\n');
    if (key(waiting) != key(state.waiting) ||
        key(open) != key(state.open) ||
        !setEquals(uploading, state.uploading) ||
        !setEquals(locked, state.locked) ||
        !listEquals(conflicts, state.conflicts) ||
        parts.length != state.parts.length) {
      state = state.copyWith(
        waiting: waiting,
        open: open,
        uploading: uploading,
        locked: locked,
        conflicts: conflicts,
        parts: parts,
      );
    }
  }

  /// "Bearbeitung abschließen": the copy at [path] is not kept in step any
  /// more (it stays in its folder).
  Future<void> finish(String path) async {
    await _load();
    final userId = ref.read(supabaseClientProvider).auth.currentUser?.id;
    await _exclusive(() async {
      for (final c in List.of(_checkouts)) {
        if (c.path != path || c.userId != userId) continue;
        // Finished with changes not uploaded ("Trotzdem abschließen"): they
        // are never uploaded later; the file stays, a new opening puts the
        // version of Attendix next to it.
        if (await _changesNotUploaded(c)) {
          _block(c);
        } else {
          _release(c);
        }
      }
      _checkouts = [
        for (final c in _checkouts)
          if (c.path != path || c.userId != userId) c,
      ];
      if (_checkouts.any((c) => c.path == path)) return;
      _pending.remove(path);
      _locked.remove(path);
      _missingSince.remove(path);
      await _save();
      _publish();
      _schedule();
    });
  }

  /// Whether the copy at [path] has changes that are not in Attendix yet
  /// (a failed upload, a save being uploaded or not uploaded so far). When
  /// that cannot be told (the copy is missing for a moment while Sibelius
  /// saves, or it cannot be read) it counts as changed: better asked once
  /// too often than a save lost.
  Future<bool> hasChangesNotUploaded(String path) async {
    final checkout = _checkouts.where((c) => c.path == path).firstOrNull;
    if (checkout == null) return false;
    return _changesNotUploaded(checkout);
  }

  Future<bool> _changesNotUploaded(RdSibeliusCheckout checkout) async {
    final path = checkout.path;
    if (rdSibeliusUploadPending(checkout) ||
        _uploading.contains(path) ||
        _pending.containsKey(path) ||
        _locked.containsKey(path)) {
      return true;
    }
    try {
      final file = File(path);
      // Its whole folder is gone: nothing left to upload.
      if (!await file.exists()) return await file.parent.exists();
      return sha256.convert(await file.readAsBytes()).toString() != checkout.hash;
    } catch (e) {
      debugPrint('[RdSibeliusSync] $path: $e');
      return true;
    }
  }

  /// A save of another account that went up as a copy (tests).
  @visibleForTesting
  void addConflictForTest(RdSibeliusConflict conflict) {
    _conflicts = [..._conflicts, conflict];
    _publish();
  }

  /// The conflict notice [conflict] was closed.
  void dismissConflict(RdSibeliusConflict conflict) {
    _conflicts = [
      for (final c in _conflicts)
        if (!identical(c, conflict)) c,
    ];
    _publish();
  }

  void _replace(RdSibeliusCheckout next) {
    _checkouts = [for (final c in _checkouts) c.path == next.path ? next : c];
  }

  /// Uploads a save; false when the Werk is gone (the copy is let go).
  Future<bool> _upload(RdSibeliusCheckout checkout, Uint8List bytes, String hash, int modified) async {
    final service = SongFileService(ref.read(supabaseClientProvider), checkout.tenantId);
    // The name of this try is kept before it starts: if the connection drops
    // after Attendix took it but before the answer came, the next try finds
    // the file under it (instead of thinking it was deleted).
    final attempt = rdSibeliusAttemptName(
      checkout.storageName ?? checkout.fileName,
      DateTime.now().millisecondsSinceEpoch,
    );
    final attempts = [...checkout.attempts, attempt];
    _replace(checkout = checkout.copyWith(attempts: attempts.sublist(attempts.length > 20 ? attempts.length - 20 : 0)));
    await _save();
    _uploading.add(checkout.path);
    _publish();
    try {
      final replaced = await service.replaceFileContent(
        songId: checkout.songId,
        url: checkout.url,
        storageName: checkout.storageName,
        earlierNames: checkout.attempts.toSet(),
        newStorageName: attempt,
        bytes: bytes,
        reason: RemovedFileReason.sibelius,
      );
      if (replaced != null) {
        _replace(
          checkout.copyWith(
            url: replaced.url,
            storageName: replaced.storageName,
            hash: hash,
            modified: modified,
            attempts: const [],
            clearFailed: true,
          ),
        );
        _events.add(RdSibeliusSaved(checkout.fileName, afterRetry: checkout.failCount > 0));
      } else {
        // Replaced or deleted in Attendix meanwhile: keep both versions.
        final copyName = rdSibeliusCopyName(
          checkout.fileName,
          rdIsWordName(checkout.path)
              ? l10nWithoutContext.redesignFilesWordCopySuffix
              : l10nWithoutContext.redesignFilesSibeliusCopySuffix,
        );
        final url = await service.uploadFile(
          songId: checkout.songId,
          file: PlatformFile(name: copyName, size: bytes.length, bytes: bytes),
          instrumentId: checkout.instrumentId,
          note: checkout.note,
          mainGroupId: checkout.mainGroupId,
        );
        final segments = Uri.tryParse(url)?.pathSegments ?? const <String>[];
        _replace(
          checkout.copyWith(
            url: url,
            storageName: segments.isEmpty ? null : Uri.decodeComponent(segments.last),
            fileName: copyName,
            hash: hash,
            modified: modified,
            attempts: const [],
            clearFailed: true,
          ),
        );
        _events.add(RdSibeliusSavedAsCopy(checkout.fileName, copyName));
        _conflicts = [
          ..._conflicts,
          RdSibeliusConflict(
            tenantId: checkout.tenantId,
            songId: checkout.songId,
            userId: checkout.userId,
            fileName: checkout.fileName,
            copyName: copyName,
          ),
        ];
      }
      _refresh(checkout.songId);
    } on SongNotFoundException {
      _events.add(RdSibeliusWorkGone(checkout.fileName));
      return false;
    } catch (e) {
      debugPrint('[RdSibeliusSync] upload failed: $e');
      // The save stays on the Mac and goes up by itself later; the hint is
      // shown once, not for every further try.
      _replace(
        checkout.copyWith(
          failedModified: modified,
          failedAt: DateTime.now().millisecondsSinceEpoch,
          failCount: checkout.failCount + 1,
        ),
      );
      if (checkout.failCount == 0) _events.add(RdSibeliusSaveFailed(checkout.fileName, e));
    } finally {
      _uploading.remove(checkout.path);
      _publish();
    }
    return true;
  }

  void _refresh(int songId) {
    ref.invalidate(songDetailDataProvider);
    if (ref.exists(rdRemovedFilesProvider(songId))) ref.invalidate(rdRemovedFilesProvider(songId));
    if (ref.exists(songByIdProvider(songId))) ref.invalidate(songByIdProvider(songId));
    if (ref.exists(songsProvider)) ref.invalidate(songsProvider);
  }

  /// New PDFs in the parts folders (kept in [state] until taken).
  /// Only the folders of the signed-in user's copies count.
  Future<void> _scanParts(int now) async {
    final userId = ref.read(supabaseClientProvider).auth.currentUser?.id;
    final next = <String, RdSibeliusParts>{};
    final ready = <RdSibeliusParts>[];
    var front = false;
    final folders = <String, RdSibeliusCheckout>{
      for (final c in _checkouts)
        if (userId != null && c.userId == userId) '${File(c.path).parent.path}/$rdSibeliusPartsFolder': c,
    };
    for (final entry in folders.entries) {
      final dir = Directory(entry.key);
      final pdfs = <String, int>{};
      int? done;
      try {
        if (!await dir.exists()) continue;
        // Also below: a "/" in a part name may become a subfolder.
        await for (final f in dir.list(recursive: true, followLinks: false)) {
          if (f is! File) continue;
          final modified = (await f.stat()).modified.millisecondsSinceEpoch;
          if (rdSamePath(f.path, '${entry.key}/$rdSibeliusExportDone')) {
            done = modified;
          } else {
            pdfs[f.path] = modified;
          }
        }
      } catch (e) {
        debugPrint('[RdSibeliusSync] parts folder: $e');
        continue;
      }
      final since = _partsSince[entry.key] ?? 0;
      final paths = rdNewPartPdfs(pdfs, since);
      if (paths.isEmpty) {
        _pendingParts.remove(entry.key);
        continue;
      }
      // Sibelius writes one part after the other: offered once none was
      // added for a while.
      final newest = paths.map((p) => pdfs[p]!).reduce((a, b) => a > b ? a : b);
      final seen = _pendingParts[entry.key];
      // The plug-in starts Attendix only after the last part.
      final resumed = _resumedAt;
      final window = rdSibeliusBroughtToFront.inMilliseconds;
      final brought =
          resumed != null && now - resumed < window && newest <= resumed && resumed - newest < window;
      // The plug-in marks the end of the export (newer plug-ins only).
      final finished = done != null && done >= newest && now - done < window;
      final settled =
          brought ||
          finished ||
          (seen != null &&
              seen.$1 == paths.length &&
              seen.$2 == newest &&
              now - seen.$3 >= rdSibeliusPartsSettle.inMilliseconds);
      if (seen == null || seen.$1 != paths.length || seen.$2 != newest) {
        _pendingParts[entry.key] = (paths.length, newest, now);
      }
      if (!settled) {
        final waiting = state.parts[entry.key];
        if (waiting != null) next[entry.key] = waiting;
        continue;
      }
      next[entry.key] = RdSibeliusParts(
        folder: entry.key,
        tenantId: entry.value.tenantId,
        songId: entry.value.songId,
        paths: paths,
        userId: entry.value.userId,
      );
      // A new export while the last one still waits counts as new too.
      final newExport = finished && _exportDone[entry.key] != done;
      if (finished) _exportDone[entry.key] = done;
      if (state.parts[entry.key] != null && !newExport) continue;
      // Just exported: Attendix comes to the front itself (Sibelius cannot
      // activate an app that already runs) and opens the Werk.
      final justExported = finished || now - newest < window;
      if (brought || justExported) ready.add(next[entry.key]!);
      if (!brought && justExported) front = true;
    }
    if (!mapEquals(_partsKeys(next), _partsKeys(state.parts))) state = state.copyWith(parts: next);
    if (front) await bringToFront();
    for (final parts in ready) {
      _events.add(RdSibeliusPartsReady(parts));
    }
  }

  static Map<String, String> _partsKeys(Map<String, RdSibeliusParts> parts) => {
    for (final e in parts.entries) e.key: e.value.paths.join('\n'),
  };

  /// Reads the waiting parts of [folder] as upload files; null when there
  /// are none any more. They stay waiting until [partsAnswered].
  Future<({RdSibeliusParts parts, List<PlatformFile> files})?> takeParts(String folder) async {
    final parts = state.parts[folder];
    if (parts == null) return null;
    _offered.add(folder);
    final files = <PlatformFile>[];
    for (final path in parts.paths) {
      try {
        final bytes = await File(path).readAsBytes();
        files.add(PlatformFile(name: rdBaseName(path), size: bytes.length, bytes: bytes, path: path));
      } catch (e) {
        debugPrint('[RdSibeliusSync] part not readable: $e');
      }
    }
    return (parts: parts, files: files);
  }

  /// Whether a Werk page shows the parts of [folder] (or has them open).
  bool isOffered(String folder) => _offered.contains(folder);

  /// The Werk page was left before [parts] were answered: offered again
  /// there.
  void partsKept(RdSibeliusParts parts) => _offered.remove(parts.folder);

  /// The user took over or turned down [parts]: not offered again (only
  /// parts exported later are).
  Future<void> partsAnswered(RdSibeliusParts parts) async {
    var newest = _partsSince[parts.folder] ?? 0;
    for (final path in parts.paths) {
      try {
        final modified = (await File(path).stat()).modified.millisecondsSinceEpoch;
        if (modified > newest) newest = modified;
      } catch (_) {
        // Gone meanwhile.
      }
    }
    _partsSince[parts.folder] = newest;
    _pendingParts.remove(parts.folder);
    _offered.remove(parts.folder);
    state = state.copyWith(parts: {...state.parts}..remove(parts.folder));
    await _save();
  }
}

final rdSibeliusSyncProvider = NotifierProvider<RdSibeliusSync, RdSibeliusState>(RdSibeliusSync.new);

const _windowChannel = MethodChannel('de.attendix/window');

/// Brings the Attendix window to the front, also out of the Dock (macOS
/// Runner, `de.attendix/window`).
Future<void> _bringAppToFront() async {
  try {
    await _windowChannel.invokeMethod<void>('bringToFront');
  } catch (e) {
    debugPrint('[RdSibeliusSync] bring to front: $e');
  }
}

/// Where [RdSibeliusSync] puts a copy: [bytes] to write there (null: the file
/// there is opened as it is), the [hash] of the content of Attendix, whether
/// the file is [fresh] (written new, not one left there before), and whether
/// the person is to be [ask]ed first (their file there holds changes and
/// Attendix has another version, see [RdNewerChoice]), or whether the file
/// there cannot be read ([busy], e.g. open in Word on Windows).
typedef _Place = ({String path, Uint8List? bytes, String hash, bool fresh, bool ask, bool busy});
