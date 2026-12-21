part of 'sibelius_sync.dart';

/// "In Sibelius bearbeiten" (and "In Word bearbeiten") with the card
/// "Weiterbearbeiten" exist in the Mac and the Windows app (the app may
/// open files in other apps and see their saves).
bool get rdSibeliusSupported =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.windows);

/// The Attendix plug-in for Sibelius (Stimmen export) only in the Mac app:
/// it starts the app by its Mac path and is installed into the Mac plug-ins
/// folder. On Windows a score is only kept in step (no plug-in, no intro).
bool get rdSibeliusPluginSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

/// How often the copies are compared while any is open.
const Duration rdSibeliusPollInterval = Duration(seconds: 3);

/// How long a save must stay unchanged before it is uploaded (Sibelius
/// writes it in several steps), and how long no part may be added before the
/// parts are offered (Sibelius exports one part after the other).
const Duration rdSibeliusSaveSettle = Duration(seconds: 3);
const Duration rdSibeliusPartsSettle = Duration(seconds: 6);

/// The plug-in brings Attendix to the front (or starts it) once all parts are
/// written: parts written shortly before that moment are offered at once.
const Duration rdSibeliusBroughtToFront = Duration(seconds: 30);

const String _prefsKey = 'rd_sibelius_state_v1';

/// Files in the work folders not kept in step ([RdKnownCopy]).
const String _knownKey = 'rd_sibelius_known_v1';

/// What happened with a save in Sibelius (shown as a toast).
sealed class RdSibeliusEvent {
  const RdSibeliusEvent(this.fileName);
  final String fileName;
}

/// The new content replaced the file in Attendix; [afterRetry]: only now, after
/// tries that failed (offline).
class RdSibeliusSaved extends RdSibeliusEvent {
  const RdSibeliusSaved(super.fileName, {this.afterRetry = false});
  final bool afterRetry;
}

/// The file changed in Attendix meanwhile: the save was added as [copyName].
class RdSibeliusSavedAsCopy extends RdSibeliusEvent {
  const RdSibeliusSavedAsCopy(super.fileName, this.copyName);
  final String copyName;
}

/// The upload failed: the save is on the Mac only and is uploaded by itself
/// later (shown once, not for every further try).
class RdSibeliusSaveFailed extends RdSibeliusEvent {
  const RdSibeliusSaveFailed(super.fileName, this.error);
  final Object error;
}

/// The Werk was deleted in Attendix: the copy is not kept in step any more
/// (it stays in Downloads › Attendix).
class RdSibeliusWorkGone extends RdSibeliusEvent {
  const RdSibeliusWorkGone(super.fileName);
}

/// The plug-in brought Attendix to the front with new [parts]; [fileName] is
/// their folder. Shown on the Werk page (opened if another page is shown).
class RdSibeliusPartsReady extends RdSibeliusEvent {
  RdSibeliusPartsReady(this.parts) : super(parts.folder);
  final RdSibeliusParts parts;
}

/// A save that went up as a copy because the file changed in Attendix
/// meanwhile: shown once on the Werk page until closed.
class RdSibeliusConflict {
  const RdSibeliusConflict({
    required this.tenantId,
    required this.songId,
    required this.userId,
    required this.fileName,
    required this.copyName,
  });
  final int tenantId;
  final int songId;

  /// The account whose save it was (only it sees the notice).
  final String userId;
  final String fileName;
  final String copyName;
}

class RdSibeliusState {
  const RdSibeliusState({
    this.parts = const {},
    this.waiting = const [],
    this.open = const [],
    this.uploading = const {},
    this.locked = const {},
    this.conflicts = const [],
  });

  /// Exported parts per parts folder of the signed-in user, waiting for
  /// their Werk page.
  final Map<String, RdSibeliusParts> parts;

  /// Copies of the signed-in user whose last save is only on this device so
  /// far (upload failed, tried again by itself).
  final List<RdSibeliusCheckout> waiting;

  /// Copies of the signed-in user that are kept in step ("Weiterbearbeiten").
  final List<RdSibeliusCheckout> open;

  /// Paths of copies whose save is being uploaded right now.
  final Set<String> uploading;

  /// Paths of copies with a save that cannot be read while the file is open
  /// (Word on Windows): uploaded once it is closed.
  final Set<String> locked;

  /// Saves of the signed-in user that went up as a copy, not closed yet.
  final List<RdSibeliusConflict> conflicts;

  bool isWaiting(int tenantId, int songId, SongFile file) => waiting.any((c) => c.matches(tenantId, songId, file));

  /// The open copy of [file] of [songId] in [tenantId], if any.
  RdSibeliusCheckout? openCopy(int tenantId, int songId, SongFile file) =>
      open.where((c) => c.matches(tenantId, songId, file)).firstOrNull;

  RdSibeliusState copyWith({
    Map<String, RdSibeliusParts>? parts,
    List<RdSibeliusCheckout>? waiting,
    List<RdSibeliusCheckout>? open,
    Set<String>? uploading,
    Set<String>? locked,
    List<RdSibeliusConflict>? conflicts,
  }) => RdSibeliusState(
    parts: parts ?? this.parts,
    waiting: waiting ?? this.waiting,
    open: open ?? this.open,
    uploading: uploading ?? this.uploading,
    locked: locked ?? this.locked,
    conflicts: conflicts ?? this.conflicts,
  );

  RdSibeliusParts? partsFor(int tenantId, int songId) {
    for (final p in parts.values) {
      if (p.tenantId == tenantId && p.songId == songId) return p;
    }
    return null;
  }
}

/// Result of [RdSibeliusSync.edit] and [RdSibeliusSync.view].
/// [newerInAttendix]: the file in the folder holds changes and Attendix has
/// another version; nothing happened, ask which one ([RdNewerChoice]).
/// [busy]: the file in the folder cannot be read (open in Word on Windows);
/// nothing happened.
enum RdSibeliusOpen { opened, noFolder, notOpened, newerInAttendix, busy }

/// The answer to [RdSibeliusOpen.newerInAttendix]: "Meine Datei öffnen"
/// ([mine]) or "Fassung aus Attendix laden" ([load], the changes in the file
/// are gone).
enum RdNewerChoice { mine, load }
