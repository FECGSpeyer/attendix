import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../../core/services/downloads_folder.dart';
import '../../../../data/models/song/song.dart';

/// REDESIGN (Mac app): "In Sibelius bearbeiten". A Sibelius score of a Werk
/// is copied into a work folder (Downloads › Attendix › Gruppe › Werk) and
/// opened in Sibelius; every save there replaces the file in Attendix. The
/// Attendix plug-in for Sibelius ([rdSibeliusPluginSource]) saves the score
/// and exports the full score and all parts as PDFs into the folder
/// [rdSibeliusPartsFolder] next to it; Attendix then offers them as the new
/// Partitur and Stimmen of the Werk.
///
/// Pure helpers (no I/O) of that flow.

/// Folder next to the score the plug-in exports the parts into.
const String rdSibeliusPartsFolder = 'Stimmen';

/// File name of the full score the plug-in exports next to the parts
/// (Attendix reads it as "Partitur" and replaces the score PDF with it).
const String rdSibeliusScorePdf = 'Partitur.pdf';

/// Written by the plug-in into [rdSibeliusPartsFolder] once all PDFs are
/// out: Attendix takes the parts and comes to the front right away.
const String rdSibeliusExportDone = '.attendix-export-fertig';

/// Folder (in Downloads) that holds the work folders.
const String rdSibeliusRootFolder = 'Attendix Noten';

/// Category folder and file name of the installed plug-in (Sibelius shows
/// the category as "Plug-ins › Attendix").
const String rdSibeliusPluginCategory = 'Attendix';
const String rdSibeliusPluginFileName = 'AttendixStimmen.plg';

/// Whether [file] is a Sibelius score (.sib).
bool rdIsSibeliusFile(SongFile file) {
  for (final name in [file.fileName, file.storageName ?? '']) {
    if (rdIsSibeliusName(name)) return true;
  }
  return rdIsSibeliusName(Uri.tryParse(file.url)?.path ?? '');
}

/// Whether [file] is a Word document (.docx): the Mac app opens it in Word
/// the same way as a Sibelius score ("In Word bearbeiten").
bool rdIsWordFile(SongFile file) {
  for (final name in [file.fileName, file.storageName ?? '']) {
    if (rdIsWordName(name)) return true;
  }
  return rdIsWordName(Uri.tryParse(file.url)?.path ?? '');
}

bool rdIsSibeliusName(String name) => name.toLowerCase().endsWith('.sib');

bool rdIsWordName(String name) => name.toLowerCase().endsWith('.docx');

/// Whether paths are Windows paths here (the Windows app).
bool get _onWindows => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

/// Longest path segment: 80 characters, on Windows 60 (Sibelius and Word
/// there may not open a path longer than 260 characters:
/// `C:\Users\<name>\Downloads\Attendix Noten\` plus group, Werk and file).
int rdMaxPathSegment({bool? windows}) => (windows ?? _onWindows) ? 60 : 80;

/// [name] as one segment of a path on this device: no "/" or ":" (Finder
/// shows ":" as "/"), no "\", no control or invisible characters (as in
/// "Downloads", [stripUnsafeNameChars]), no leading dots, at most
/// [rdMaxPathSegment] characters. On Windows ([windows], default: this
/// device) also none of `< > " | ? *`, no trailing dots or spaces and no
/// reserved device name ("CON", "AUX.sib", "COM1" …, [windowsSafeName]).
String rdSafePathSegment(String name, {String fallback = 'Werk', bool? windows}) {
  final win = windows ?? _onWindows;
  var s = stripUnsafeNameChars(
    name
        .replaceAll(win ? windowsForbiddenNameChars : RegExp(r'[/:\\]'), '-')
        .replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '')
        .replaceAll(RegExp(r'\s+'), ' '),
  );
  final max = rdMaxPathSegment(windows: win);
  if (s.length > max) {
    // Shortened before the extension (".sib" decides which app opens it).
    final dot = s.lastIndexOf('.');
    final ext = dot > 0 && s.length - dot <= 6 ? s.substring(dot) : '';
    s = s.substring(0, max - ext.length).trim() + ext;
  }
  if (win) s = windowsSafeName(s, replacement: '-');
  return s.isEmpty ? fallback : s;
}

/// Last segment of [path] (the file name). On Windows a path may hold "\"
/// and "/" (folders listed by Windows use "\", Attendix joins with "/").
String rdBaseName(String path, {bool? windows}) =>
    path.split((windows ?? _onWindows) ? RegExp(r'[/\\]') : RegExp('/')).last;

/// Whether [a] and [b] name the same path (on Windows "\" and "/" alike,
/// letters in any case, as Windows compares them).
bool rdSamePath(String a, String b, {bool? windows}) {
  if (!(windows ?? _onWindows)) return a == b;
  String norm(String p) => p.replaceAll('/', r'\').toLowerCase();
  return norm(a) == norm(b);
}

/// [path] without trailing "\" or "/" ("D:\" is "D:", Downloads at a
/// drive root); "/" alone stays.
String rdWithoutTrailingSeparator(String path) {
  final trimmed = path.replaceFirst(RegExp(r'[/\\]+$'), '');
  return trimmed.isEmpty ? path : trimmed;
}

/// Work folder of a Werk: "Nr Titel", as in the Werke list.
String rdSibeliusWorkFolder({int? number, required String name}) =>
    rdSafePathSegment(number == null ? name : '$number $name');

/// File name of the copy that is kept next to the replaced one when the file
/// changed in Attendix while it was being edited in Sibelius
/// ("Lied.sib" → "Lied (aus Sibelius).sib").
String rdSibeliusCopyName(String fileName, String suffix) {
  final dot = fileName.lastIndexOf('.');
  if (dot <= 0) return '$fileName $suffix';
  return '${fileName.substring(0, dot)} $suffix${fileName.substring(dot)}';
}

/// A file in a work folder that Attendix wrote, or that was kept in step
/// before ("Bearbeitung abschließen", two weeks idle, opened without the
/// right to edit): which Attendix file it was ([url] of the Werk [songId] in
/// [tenantId]), its content then ([hash], SHA-256), the account that had it
/// ([userId], null: nobody signed in) and whether it was kept in step for
/// that account ([edited]; false: only opened), and [name], the name of
/// the copy before any " (2)" (which Attendix file of the Werk it is: a
/// numbered copy of another file is never taken). An entry with an empty
/// [url] only reserves the place: its file holds changes that were given
/// up ("Trotzdem abschließen") and is never opened as it is or replaced.
/// With it the next opening
/// knows whether the file there is still that file, changed only on this
/// computer, or older than the one in Attendix.
typedef RdKnownCopy = ({String url, String hash, int tenantId, int songId, String? userId, bool edited, String name});

/// What happens with a file already at the place where a score is opened
/// (Downloads › Attendix Noten › Gruppe › Werk › Name).
enum RdExistingCopy {
  /// It is opened again as it is (no "Partitur (2).sib").
  reuse,

  /// Unchanged on this computer, but Attendix has a newer version: that
  /// version replaces it.
  overwrite,

  /// Changed on this computer and different from Attendix (or unknown):
  /// never replaced without asking ("Meine Datei öffnen" or "Fassung aus
  /// Attendix laden"); a numbered copy is skipped.
  besides,
}

/// [known] when it is a file of the Werk [songId] in [tenantId]; null for
/// a file of another Werk (same folder name) or unknown.
RdKnownCopy? rdKnownCopyOf(RdKnownCopy? known, int tenantId, int songId) =>
    known != null && known.tenantId == tenantId && known.songId == songId ? known : null;

/// Whether the file, known as [known] (of the same Werk, [rdKnownCopyOf]),
/// is still the Attendix file [url] of the account [userId]: then it opens
/// as it is, with the changes that account made on this computer, without
/// loading it again. For editing ([forEditing]) only a file that account
/// kept in step before: its changes are uploaded with the next save, those
/// of a file only opened (or of another account) never are.
bool rdKnownCopyCurrent(RdKnownCopy? known, String url, {required String? userId, bool forEditing = false}) =>
    known != null &&
    known.url.isNotEmpty &&
    known.url == url &&
    known.userId == userId &&
    (!forEditing || known.edited);

/// What happens with the file already at the place (see [RdExistingCopy]):
/// [localHash] is its content (null: not readable, e.g. locked by Word),
/// [serverHash] the content of the file in Attendix, [known] what Attendix
/// knows of the file there (of the same Werk). Changes made on this
/// computer are never overwritten.
RdExistingCopy rdExistingCopyChoice({required String? localHash, required String serverHash, RdKnownCopy? known}) {
  if (localHash == null) return RdExistingCopy.besides;
  if (localHash == serverHash) return RdExistingCopy.reuse;
  if (known != null && known.hash.isNotEmpty && localHash == known.hash) return RdExistingCopy.overwrite;
  return RdExistingCopy.besides;
}

/// Whether [path] is [name] in [dir] or one of its numbered copies
/// ("Partitur (2).sib" …, see the free path of a new copy).
bool rdIsCopyOf(String path, String dir, String name, {bool? windows}) {
  final win = windows ?? _onWindows;
  final file = rdBaseName(path, windows: win);
  if (!rdSamePath('$dir/$file', path, windows: win)) return false;
  final dot = name.lastIndexOf('.');
  final stem = dot > 0 ? name.substring(0, dot) : name;
  final ext = dot > 0 ? name.substring(dot) : '';
  // " (2)", " (3)" … as a new copy gets them, no " (1)" or " (2024)" of another file.
  final pattern = RegExp(
    '^${RegExp.escape(stem)}( \\(([2-9]|[1-9][0-9]{1,2})\\))?${RegExp.escape(ext)}\$',
    caseSensitive: !win,
  );
  return pattern.hasMatch(file);
}

/// Most files [rdKnownCopiesJson] keeps (the newest).
const int rdKnownCopiesMax = 300;

/// [known] as stored (at most [rdKnownCopiesMax], the last ones added).
String rdKnownCopiesJson(Map<String, RdKnownCopy> known) {
  final entries = known.entries.toList();
  final kept = entries.length > rdKnownCopiesMax ? entries.sublist(entries.length - rdKnownCopiesMax) : entries;
  return jsonEncode({
    for (final e in kept)
      e.key: {
        'url': e.value.url,
        'hash': e.value.hash,
        'tenantId': e.value.tenantId,
        'songId': e.value.songId,
        'userId': e.value.userId,
        'edited': e.value.edited,
        'name': e.value.name,
      },
  });
}

/// The files stored by [rdKnownCopiesJson]; nothing when unreadable.
Map<String, RdKnownCopy> rdKnownCopiesFromJson(String? json) {
  if (json == null || json.isEmpty) return {};
  try {
    final decoded = jsonDecode(json);
    if (decoded is! Map) return {};
    final known = <String, RdKnownCopy>{};
    for (final e in decoded.entries) {
      final v = e.value;
      if (e.key is! String || v is! Map) continue;
      final url = v['url'], hash = v['hash'], tenantId = v['tenantId'], songId = v['songId'], userId = v['userId'];
      if (url is! String || hash is! String || tenantId is! int || songId is! int) continue;
      if (userId != null && userId is! String) continue;
      known[e.key as String] = (
        url: url,
        hash: hash,
        tenantId: tenantId,
        songId: songId,
        userId: userId as String?,
        edited: v['edited'] == true,
        name: v['name'] is String ? v['name'] as String : rdBaseName(e.key as String),
      );
    }
    return known;
  } catch (_) {
    return {};
  }
}

/// The home folder of the user from a path inside it (the sandboxed Mac app
/// sees its container as home: `/Users/x/Library/Containers/<id>/Data`).
String rdRealHome(String path) {
  final i = path.indexOf('/Library/Containers/');
  if (i > 0) return path.substring(0, i);
  final parts = path.split('/');
  // /Users/<name>/…
  if (parts.length >= 3 && parts[1] == 'Users') return '/${parts[1]}/${parts[2]}';
  return path;
}

/// Folder of the user's Sibelius plug-ins (Sibelius loads them from its
/// subfolders, one per category).
String rdSibeliusPluginsFolder(String home) => '$home/Library/Application Support/Avid/Sibelius/Plugins';

/// A score being edited in Sibelius: where its copy lies and which Attendix
/// file it replaces.
class RdSibeliusCheckout {
  const RdSibeliusCheckout({
    required this.path,
    required this.tenantId,
    required this.songId,
    required this.userId,
    required this.url,
    required this.storageName,
    required this.fileName,
    required this.hash,
    required this.modified,
    this.instrumentId,
    this.note,
    this.mainGroupId,
    this.failedModified,
    this.failedAt,
    this.failCount = 0,
    this.attempts = const [],
    this.openedAt,
  });

  /// Real path of the copy (its key).
  final String path;

  /// Tenant whose songs hold the file (the song source tenant).
  final int tenantId;
  final int songId;

  /// User who opened it; others never upload it.
  final String userId;

  /// The Attendix file the copy replaces (changes with every upload).
  final String url;
  final String? storageName;
  final String fileName;
  final int? instrumentId;
  final String? note;
  final int? mainGroupId;

  /// SHA-256 of the content Attendix has, and the modification time (ms) of
  /// the copy when it was last compared.
  final String hash;
  final int modified;

  /// Modification time of a save whose upload failed, when (ms) it failed
  /// last and how often in a row: it is tried again after
  /// [rdSibeliusRetryDelay], also after a restart.
  final int? failedModified;
  final int? failedAt;
  final int failCount;

  /// Storage names of tries since the last confirmed upload: one of them may
  /// have gone through although its answer got lost.
  final List<String> attempts;

  /// When (ms) it was last opened through Attendix (null: copies stored
  /// before Attendix kept it).
  final int? openedAt;

  /// Whether [file] (of [songId] in [tenantId]) is the one this copy edits.
  bool matches(int tenantId, int songId, SongFile file) =>
      this.tenantId == tenantId &&
      this.songId == songId &&
      (url == file.url ||
          ((storageName ?? '').isNotEmpty && storageName == file.storageName) ||
          // A try whose answer got lost may already be the file in Attendix.
          attempts.contains(file.storageName));

  RdSibeliusCheckout copyWith({
    String? url,
    String? storageName,
    String? fileName,
    String? hash,
    int? modified,
    int? failedModified,
    int? failedAt,
    int? failCount,
    List<String>? attempts,
    int? openedAt,
    bool clearFailed = false,
  }) => RdSibeliusCheckout(
    path: path,
    tenantId: tenantId,
    songId: songId,
    userId: userId,
    url: url ?? this.url,
    storageName: storageName ?? this.storageName,
    fileName: fileName ?? this.fileName,
    instrumentId: instrumentId,
    note: note,
    mainGroupId: mainGroupId,
    hash: hash ?? this.hash,
    modified: modified ?? this.modified,
    failedModified: clearFailed ? null : (failedModified ?? this.failedModified),
    failedAt: clearFailed ? null : (failedAt ?? this.failedAt),
    failCount: clearFailed ? 0 : (failCount ?? this.failCount),
    attempts: attempts ?? this.attempts,
    openedAt: openedAt ?? this.openedAt,
  );

  Map<String, dynamic> toJson() => {
    'path': path,
    'tenantId': tenantId,
    'songId': songId,
    'userId': userId,
    'url': url,
    'storageName': storageName,
    'fileName': fileName,
    'instrumentId': instrumentId,
    'note': note,
    'mainGroupId': mainGroupId,
    'hash': hash,
    'modified': modified,
    'failedModified': failedModified,
    'failedAt': failedAt,
    'failCount': failCount,
    'attempts': attempts,
    'openedAt': openedAt,
  };

  static RdSibeliusCheckout? fromJson(Object? json) {
    if (json is! Map) return null;
    final path = json['path'];
    final tenantId = json['tenantId'];
    final songId = json['songId'];
    final userId = json['userId'];
    final url = json['url'];
    final fileName = json['fileName'];
    final hash = json['hash'];
    final modified = json['modified'];
    if (path is! String ||
        tenantId is! int ||
        songId is! int ||
        userId is! String ||
        url is! String ||
        fileName is! String ||
        hash is! String ||
        modified is! int) {
      return null;
    }
    return RdSibeliusCheckout(
      path: path,
      tenantId: tenantId,
      songId: songId,
      userId: userId,
      url: url,
      storageName: json['storageName'] as String?,
      fileName: fileName,
      instrumentId: json['instrumentId'] as int?,
      note: json['note'] as String?,
      mainGroupId: json['mainGroupId'] as int?,
      hash: hash,
      modified: modified,
      failedModified: json['failedModified'] as int?,
      failedAt: json['failedAt'] as int?,
      failCount: (json['failCount'] as int?) ?? 0,
      attempts: [
        for (final a in (json['attempts'] as List?) ?? const [])
          if (a is String) a,
      ],
      openedAt: json['openedAt'] as int?,
    );
  }
}

/// Whether a save of [checkout] is only on this device so far (its upload
/// failed and is tried again).
bool rdSibeliusUploadPending(RdSibeliusCheckout checkout) => checkout.failedModified != null;

/// How long the copy may be missing before it is let go (Sibelius replaces
/// the file while saving; a moved or deleted copy is let go after that).
const Duration rdSibeliusMissingGrace = Duration(minutes: 1);

/// How long a copy without a pending save is kept in step without being
/// opened or saved.
const Duration rdSibeliusIdleLimit = Duration(days: 14);

/// Whether [checkout] is let go at [now] (ms): its copy has been missing
/// since [missingSince] for [rdSibeliusMissingGrace], or it was neither
/// opened nor saved for [rdSibeliusIdleLimit] and nothing waits for upload.
bool rdSibeliusCheckoutStale(RdSibeliusCheckout checkout, int now, {int? missingSince}) {
  // A missing copy is let go only after the grace (Sibelius replaces the
  // file while saving): never by the idle limit meanwhile.
  if (missingSince != null) return now - missingSince >= rdSibeliusMissingGrace.inMilliseconds;
  if (rdSibeliusUploadPending(checkout)) return false;
  final active = (checkout.openedAt ?? 0) > checkout.modified ? checkout.openedAt! : checkout.modified;
  return now - active >= rdSibeliusIdleLimit.inMilliseconds;
}

/// Pause before a failed upload is tried again: 15 s, 30 s, then every
/// minute (a try without connection fails at once; coming back online or to
/// the app tries right away).
Duration rdSibeliusRetryDelay(int failCount) {
  if (failCount <= 0) return Duration.zero;
  return Duration(seconds: failCount == 1 ? 15 : (failCount == 2 ? 30 : 60));
}

/// Storage name of one upload try of [fileName]: unique per try, so a try
/// whose answer got lost can be recognised by it.
String rdSibeliusAttemptName(String fileName, int stamp) {
  final dot = fileName.lastIndexOf('.');
  final base = dot > 0 ? fileName.substring(0, dot) : fileName;
  final ext = dot > 0 && dot < fileName.length - 1 ? fileName.substring(dot + 1) : 'sib';
  // Same cleaning as the other storage names.
  final safe = base
      .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
      .replaceAll(RegExp(r'[^\w\s-]'), '-')
      .replaceAll(RegExp(r'\s+'), '-')
      .replaceAll(RegExp(r'-+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return '${safe}_$stamp.$ext';
}

/// Exported parts waiting to be taken over: the PDFs in a work folder's
/// [rdSibeliusPartsFolder] that are newer than what was taken last.
class RdSibeliusParts {
  const RdSibeliusParts({
    required this.folder,
    required this.tenantId,
    required this.songId,
    required this.paths,
    this.userId,
  });

  /// The parts folder (key).
  final String folder;
  final int tenantId;
  final int songId;
  final List<String> paths;

  /// The account whose copy exported them (only it is offered them).
  final String? userId;
}

/// The PDFs of a parts folder ([entries]: path, modification time in ms)
/// that are newer than [since], sorted by name.
List<String> rdNewPartPdfs(Map<String, int> entries, int since) => [
  for (final e in entries.entries)
    if (e.value > since && e.key.toLowerCase().endsWith('.pdf')) e.key,
]..sort();

/// Where the Mac app is installed when it cannot tell (TestFlight / App
/// Store install there).
const String rdAttendixAppDefaultPath = '/Applications/Attendix.app';

/// The app bundle of [executable] (`…/Attendix.app/Contents/MacOS/Attendix`);
/// [rdAttendixAppDefaultPath] when it is none or cannot stand in a plug-in
/// string.
String rdAttendixAppPath(String executable) {
  final i = executable.indexOf('.app/Contents/MacOS/');
  if (i <= 0) return rdAttendixAppDefaultPath;
  final path = executable.substring(0, i + 4);
  final unsafe = ['"', "'", '\\', '\n'].any(path.contains);
  return unsafe ? rdAttendixAppDefaultPath : path;
}

/// [rdSibeliusPluginSource] for the app at [appPath] (see [rdAttendixAppPath]).
String rdSibeliusPluginFor(String appPath) => rdSibeliusPluginSource.replaceFirst(_appPlaceholder, appPath);

const String _appPlaceholder = '{{ATTENDIX_APP}}';

/// The Sibelius plug-in (ManuScript): asks which parts (and whether the full
/// score) go to Attendix, saves the active score, exports the full score as
/// [rdSibeliusScorePdf] and the chosen parts as separate PDFs named after the
/// part into the folder [rdSibeliusPartsFolder] next to the score, marks the end with [rdSibeliusExportDone] and starts Attendix. The
/// running app sees the mark, comes to the front itself and offers the parts
/// (Sibelius' `LaunchApplication` does not activate an app that already
/// runs; a Sibelius message box cannot show the Attendix logo). Without the
/// app it says so itself. A score without parts exports the full score only.
///
/// The choice: a window with a check box per part and one for the full
/// score, all on at first (Return exports everything as before), with
/// "Alle" / "Keine". Sibelius cannot build a window at run time, so the
/// plug-in brings windows for up to 4, 8, … 48 parts ([_choiceSizes]) and
/// fills the names in. A score with more parts gets a list of "[X] Name" /
/// "[ ] Name" entries instead ("An/Aus" flips the selected one), as Sibelius'
/// own plug-ins (Rehearsal Recordings) do it.
/// Attendix offers only the PDFs that are new, so parts left out stay as they
/// are in the Werk.
///
/// `ExportScoreAsPDF(filename)` and `ExportPartsAsPDF(filename, single file,
/// part IDs, include score)` (a sparse array of the parts, 0 for all) as in
/// Sibelius' "ManuScript Language" guide.
///
/// Inside a method body strings use single quotes (the body itself is a
/// double-quoted string), as in the plug-ins shipped with Sibelius.
final String rdSibeliusPluginSource = _pluginTemplate
    .replaceFirst('{{CHOICE_METHODS}}', _choiceMethods())
    .replaceFirst('{{CHOICE_DIALOGS}}', _choiceDialogs())
    .replaceFirst('{{CHOICE_DATA}}', _choiceData());

const String _pluginTemplate = r'''
{
	Initialize "() {
AddToPluginsMenu(_MenuName,'Run'); }"
	Run "() {
if (Sibelius.ScoreCount = 0)
{
	Sibelius.MessageBox(_msgNoScore);
	return False;
}
score = Sibelius.ActiveScore;
if (score.FileName = '')
{
	Sibelius.MessageBox(_msgNotSaved);
	return False;
}
names = CreateArray();
count = 0;
shown = score.CurrentDynamicPart;
i = 0;
for each part in score.DynamicParts
{
	if (i > 0)
	{
		score.CurrentDynamicPart = part;
		names[count] = '' & score.PartName;
		count = count + 1;
	}
	i = i + 1;
}
score.CurrentDynamicPart = shown;
dlgScore = True;
withScore = True;
picked = 0;
if (count > 0)
{
	dlgCount = count;
	FillChoice(names);
	ask = True;
	while (ask)
	{
		if (ShowChoice() = False)
		{
			return False;
		}
		picked = 0;
		for j = 0 to count
		{
			if (PartOn(j))
			{
				picked = picked + 1;
			}
		}
		withScore = False;
		if (dlgScore)
		{
			withScore = True;
		}
		ask = False;
		if ((picked = 0) and (withScore = False))
		{
			Sibelius.MessageBox(_msgNothing);
			ask = True;
		}
	}
}
score.Save(score.FileName);
file = Sibelius.GetFile(score.FileName);
folder = file.Path;
if (CharAt(folder, Length(folder) - 1) != Sibelius.PathSeparator)
{
	folder = folder & Sibelius.PathSeparator;
}
folder = folder & _Subfolder;
if (Sibelius.FolderExists(folder) = False)
{
	created = Sibelius.CreateFolder(folder);
	if ((created = null) or (IsObject(created) = False))
	{
		Sibelius.MessageBox(_msgNoFolder & folder);
		return False;
	}
}
if (withScore)
{
	score.ExportScoreAsPDF(folder & Sibelius.PathSeparator & _ScoreFile);
}
if (picked = count)
{
	if (count > 0)
	{
		score.ExportPartsAsPDF(folder & Sibelius.PathSeparator & '%p.pdf', False, 0, False);
	}
}
else
{
	if (picked > 0)
	{
		chosen = CreateSparseArray();
		i = 0;
		for each part in score.DynamicParts
		{
			if (i > 0)
			{
				if (PartOn(i - 1))
				{
					chosen.Push(part);
				}
			}
			i = i + 1;
		}
		score.ExportPartsAsPDF(folder & Sibelius.PathSeparator & '%p.pdf', False, chosen, False);
	}
}
Sibelius.CreateTextFile(folder & Sibelius.PathSeparator & _DoneFile);
if (Sibelius.FolderExists(_App))
{
	Sibelius.LaunchApplication(_App);
	return True;
}
Sibelius.MessageBox(_msgDone1 & picked & _msgDone2);
return True; }"
	IsOn "(entry) {
entry = '' & entry;
return (Substring(entry, 0, Length(_On)) = _On); }"
	Toggle "() {
for j = 0 to dlgParts.NumChildren
{
	entry = '' & dlgParts[j];
	if (entry = dlgPart)
	{
		if (IsOn(entry))
		{
			entry = _Off & Substring(entry, Length(_On));
		}
		else
		{
			entry = _On & Substring(entry, Length(_Off));
		}
		dlgParts[j] = entry;
		dlgPart = entry;
		Sibelius.RefreshDialog();
		return True;
	}
}
return False; }"
{{CHOICE_METHODS}}	ChooseDialog "Dialog"
	{
		Title "Stimmen für Attendix exportieren"
		X "200"
		Y "150"
		Width "232"
		Height "236"
		Controls
		{
			Text
			{
				Title "Was soll nach Attendix? Stimme anklicken und „An/Aus“ drücken."
				ID "IDC_INTRO"
				X "10"
				Y "8"
				Width "212"
				Height "22"
				RightAlign "0"
				Value
				Method
				SetFocus "0"
			}
			CheckBox
			{
				Title "Partitur"
				ID "IDC_SCORE"
				X "10"
				Y "34"
				Width "120"
				Height "14"
				Value "dlgScore"
				Method
				SetFocus "0"
			}
			ListBox
			{
				Title
				ID "IDC_PARTS"
				X "10"
				Y "52"
				Width "212"
				Height "124"
				ListVar "dlgParts"
				Value "dlgPart"
				Method
				SetFocus "1"
				AllowMultipleSelections "0"
			}
			Button
			{
				Title "An/Aus"
				ID "IDC_TOGGLE"
				X "10"
				Y "180"
				Width "50"
				Height "14"
				DefaultButton "0"
				Value
				Method "Toggle"
				SetFocus "0"
			}
			Button
			{
				Title "Alle"
				ID "IDC_ALL"
				X "64"
				Y "180"
				Width "40"
				Height "14"
				DefaultButton "0"
				Value
				Method "AllOn"
				SetFocus "0"
			}
			Button
			{
				Title "Keine"
				ID "IDC_NONE"
				X "108"
				Y "180"
				Width "40"
				Height "14"
				DefaultButton "0"
				Value
				Method "AllOff"
				SetFocus "0"
			}
			Button
			{
				Title "Abbrechen"
				ID "IDC_CANCEL"
				X "112"
				Y "212"
				Width "52"
				Height "14"
				DefaultButton "0"
				Value
				Method
				SetFocus "0"
				EndDialog "0"
			}
			Button
			{
				Title "Exportieren"
				ID "IDC_EXPORT"
				X "170"
				Y "212"
				Width "52"
				Height "14"
				DefaultButton "1"
				Value
				Method
				SetFocus "0"
				EndDialog "1"
			}
		}
	}
{{CHOICE_DIALOGS}}	dlgScore "true"
	dlgCount "0"
{{CHOICE_DATA}}	dlgPart "[X] Stimme"
	dlgParts
	{
		"[X] Stimme"
	}
	_On "[X] "
	_Off "[ ] "
	_MenuName "Stimmen für Attendix exportieren"
	_Subfolder "Stimmen"
	_ScoreFile "Partitur.pdf"
	_DoneFile ".attendix-export-fertig"
	_App "{{ATTENDIX_APP}}"
	_msgNoScore "Bitte öffne zuerst eine Partitur."
	_msgNotSaved "Bitte speichere die Partitur zuerst einmal (Datei › Speichern unter)."
	_msgNoFolder "Der Ordner für die Stimmen konnte nicht angelegt werden: "
	_msgNothing "Bitte wähle die Partitur oder mindestens eine Stimme."
	_msgDone1 "Gespeichert. "
	_msgDone2 " Stimmen (und die Partitur, falls gewählt) liegen als PDF im Ordner „Stimmen“. Öffne Attendix, um sie zu übernehmen."
}
''';

/// Sizes of the check-box windows the plug-in brings along (Sibelius builds
/// no window at run time): the smallest that holds all parts is shown, up
/// to 24 parts in two columns, then three. More parts than the last one get
/// the "[X]" list (`ChooseDialog`).
const List<int> _choiceSizes = [4, 8, 12, 16, 20, 24, 30, 36, 42, 48];

int get _choiceMax => _choiceSizes.last;

/// ManuScript methods of the choice: slot `k` is check box `c<k>` with the
/// part name `n<k>` next to it.
String _choiceMethods() {
  final max = _choiceMax;
  final b = StringBuffer();
  b.writeln('\tFillChoice "(names) {');
  b.writeln(
    'if (dlgCount > $max)\n{\n\tlst = CreateArray();\n\tfor j = 0 to dlgCount\n\t{\n\t\tlst[j] = _On & names[j];\n\t}\n\tdlgParts = lst;\n\tdlgPart = \'\' & lst[0];\n\treturn True;\n}',
  );
  for (var k = 0; k < max; k++) {
    b.writeln(
      "if (dlgCount > $k)\n{\n\tn$k = '' & names[$k];\n\tc$k = True;\n}\nelse\n{\n\tn$k = '';\n\tc$k = False;\n}",
    );
  }
  b.writeln('return True; }"');
  b.writeln('\tPartOn "(j) {');
  b.writeln('if (dlgCount > $max)\n{\n\treturn IsOn(dlgParts[j]);\n}');
  for (var k = 0; k < max; k++) {
    b.writeln('if (j = $k)\n{\n\tif (c$k)\n\t{\n\t\treturn True;\n\t}\n\treturn False;\n}');
  }
  b.writeln('return False; }"');
  b.writeln('\tShowChoice "() {');
  b.writeln('if (dlgCount > $max)\n{\n\treturn Sibelius.ShowDialog(ChooseDialog, Self);\n}');
  for (final size in _choiceSizes) {
    b.writeln('if (dlgCount <= $size)\n{\n\treturn Sibelius.ShowDialog(Check$size, Self);\n}');
  }
  b.writeln('return False; }"');
  b.writeln('\tSetAll "(on) {');
  b.writeln(
    "if (dlgCount > $max)\n{\n\tfor j = 0 to dlgParts.NumChildren\n\t{\n\t\tentry = '' & dlgParts[j];\n\t\tif (IsOn(entry))\n\t\t{\n\t\t\tentry = Substring(entry, Length(_On));\n\t\t}\n\t\telse\n\t\t{\n\t\t\tentry = Substring(entry, Length(_Off));\n\t\t}\n\t\tif (on)\n\t\t{\n\t\t\tentry = _On & entry;\n\t\t}\n\t\telse\n\t\t{\n\t\t\tentry = _Off & entry;\n\t\t}\n\t\tdlgParts[j] = entry;\n\t\tif (j = 0)\n\t\t{\n\t\t\tdlgPart = entry;\n\t\t}\n\t}\n\tSibelius.RefreshDialog();\n\treturn True;\n}",
  );
  for (var k = 0; k < max; k++) {
    b.writeln('if (dlgCount > $k)\n{\n\tc$k = on;\n}');
  }
  b.writeln('Sibelius.RefreshDialog();\nreturn True; }"');
  b.writeln('\tAllOn "() {\nreturn SetAll(True); }"');
  b.writeln('\tAllOff "() {\nreturn SetAll(False); }"');
  return b.toString();
}

/// One control of a plug-in dialog.
String _control(String type, Map<String, String?> props) {
  final b = StringBuffer('\t\t\t$type\n\t\t\t{\n');
  for (final e in props.entries) {
    b.write(e.value == null ? '\t\t\t\t${e.key}\n' : '\t\t\t\t${e.key} "${e.value}"\n');
  }
  return '$b\t\t\t}\n';
}

String _button(
  String title,
  String id,
  int x,
  int y,
  int width, {
  String? method,
  String? end,
  bool isDefault = false,
}) => _control('Button', {
  'Title': title,
  'ID': id,
  'X': '$x',
  'Y': '$y',
  'Width': '$width',
  'Height': '14',
  'DefaultButton': isDefault ? '1' : '0',
  'Value': null,
  'Method': method,
  'SetFocus': '0',
  if (end != null) 'EndDialog': end,
});

/// The check-box windows `Check<size>` (see [_choiceSizes]).
String _choiceDialogs() {
  const colWidth = 140;
  const top = 46;
  const rowHeight = 15;
  final b = StringBuffer();
  for (final size in _choiceSizes) {
    final cols = size <= 24 ? 2 : 3;
    final rows = size ~/ cols;
    final width = 20 + cols * colWidth;
    final buttons = top + rows * rowHeight + 6;
    final footer = buttons + 24;
    b.write(
      '\tCheck$size "Dialog"\n\t{\n\t\tTitle "Stimmen für Attendix exportieren"\n'
      '\t\tX "200"\n\t\tY "150"\n\t\tWidth "$width"\n\t\tHeight "${footer + 24}"\n\t\tControls\n\t\t{\n',
    );
    b.write(
      _control('Text', {
        'Title': 'Was soll nach Attendix?',
        'ID': 'IDC_INTRO',
        'X': '10',
        'Y': '8',
        'Width': '${width - 20}',
        'Height': '12',
        'RightAlign': '0',
        'Value': null,
        'Method': null,
        'SetFocus': '0',
      }),
    );
    b.write(
      _control('CheckBox', {
        'Title': 'Partitur',
        'ID': 'IDC_SCORE',
        'X': '10',
        'Y': '24',
        'Width': '120',
        'Height': '14',
        'Value': 'dlgScore',
        'Method': null,
        'SetFocus': '0',
      }),
    );
    for (var k = 0; k < size; k++) {
      final x = 10 + (k ~/ rows) * colWidth;
      final y = top + (k % rows) * rowHeight;
      b.write(
        _control('CheckBox', {
          'Title': null,
          'ID': 'IDC_C$k',
          'X': '$x',
          'Y': '$y',
          'Width': '12',
          'Height': '14',
          'Value': 'c$k',
          'Method': null,
          'SetFocus': '0',
        }),
      );
      b.write(
        _control('Text', {
          'Title': null,
          'ID': 'IDC_N$k',
          'X': '${x + 14}',
          'Y': '${y + 1}',
          'Width': '${colWidth - 18}',
          'Height': '12',
          'RightAlign': '0',
          'Value': 'n$k',
          'Method': null,
          'SetFocus': '0',
        }),
      );
    }
    b.write(_button('Alle', 'IDC_ALL', 10, buttons, 40, method: 'AllOn'));
    b.write(_button('Keine', 'IDC_NONE', 54, buttons, 40, method: 'AllOff'));
    b.write(_button('Abbrechen', 'IDC_CANCEL', width - 120, footer, 52, end: '0'));
    b.write(_button('Exportieren', 'IDC_EXPORT', width - 62, footer, 52, end: '1', isDefault: true));
    b.write('\t\t}\n\t}\n');
  }
  return b.toString();
}

/// Data of the check boxes (`c<k>`) and their part names (`n<k>`).
String _choiceData() => [for (var k = 0; k < _choiceMax; k++) '\tc$k "false"\n\tn$k ""\n'].join();

/// [source] (see [rdSibeliusPluginFor]) as Sibelius stores plug-ins: UTF-16
/// big endian with BOM.
Uint8List rdSibeliusPluginBytes(String source) {
  final units = source.codeUnits;
  final bytes = Uint8List(2 + units.length * 2);
  bytes[0] = 0xFE;
  bytes[1] = 0xFF;
  for (var i = 0; i < units.length; i++) {
    bytes[2 + i * 2] = units[i] >> 8;
    bytes[3 + i * 2] = units[i] & 0xFF;
  }
  return bytes;
}

/// JSON of the stored state: the open copies and, per parts folder, the
/// modification time (ms) up to which parts were taken.
String rdSibeliusStateJson(List<RdSibeliusCheckout> checkouts, Map<String, int> partsSince) => jsonEncode({
  'checkouts': [for (final c in checkouts) c.toJson()],
  'partsSince': partsSince,
});

({List<RdSibeliusCheckout> checkouts, Map<String, int> partsSince}) rdSibeliusStateFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return (checkouts: const [], partsSince: const {});
  try {
    final json = jsonDecode(raw);
    if (json is! Map) return (checkouts: const [], partsSince: const {});
    final list = json['checkouts'];
    final since = json['partsSince'];
    return (
      checkouts: [
        if (list is List)
          for (final c in list)
            if (RdSibeliusCheckout.fromJson(c) case final checkout?) checkout,
      ],
      partsSince: {
        if (since is Map)
          for (final e in since.entries)
            if (e.key is String && e.value is int) e.key as String: e.value as int,
      },
    );
  } catch (_) {
    return (checkouts: const [], partsSince: const {});
  }
}
