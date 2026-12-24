import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../core/providers/song_providers.dart';
import '../../../../../core/providers/tenant_providers.dart';
import '../../../../../core/services/audio_player/audio_player_service.dart';
import '../../../../../core/services/downloads_folder.dart';
import '../../../../../core/services/native/native_file_service.dart';
import '../../../../../core/services/song_file_removed.dart';
import '../../../../../core/services/song_file_service.dart';
import '../../../../../core/services/telegram_service.dart';
import '../../../../../core/services/zip_service.dart';
import '../../../../../core/services/zip_service_stub.dart'
    if (dart.library.io) '../../../../../core/services/zip_service_io.dart'
    if (dart.library.js_interop) '../../../../../core/services/zip_service_web.dart'
    as file_saver;
import '../../../../../core/utils/choir_file_utils.dart';
import '../../../../../core/utils/error_message.dart';
import '../../../../../core/utils/share_origin.dart';
import '../../../../../core/utils/toast_helper.dart';
import '../../../../../data/models/instrument/instrument.dart';
import '../../../../../data/models/song/song.dart';
import '../../../../../data/models/tenant/tenant.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../../shared/widgets/adaptive/adaptive.dart';
import '../../../data/song_print_service.dart';
import '../../../data/works_logic.dart' show RdFileGroup;
import '../../utils/song_utils.dart';
import '../copy_to_tenant_sheet.dart';
import '../saved_to_downloads_toast.dart';
import '../group_pdf_print.dart';
import '../song_file_opener.dart';
import 'removed_files_sheet.dart';
import '../../../data/providers/shared_library.dart';
import '../../../../../core/logic/words.dart';
import '../../../data/work_files_controller.dart';
import '../../../data/work_files_logic.dart';
import '../../../data/sibelius/sibelius_logic.dart' show rdIsWordFile;
import 'sibelius_actions.dart';
import '../../../../../shared/widgets/components/actions.dart';
import '../../../../../core/theme/design_theme.dart';
import 'file_category_sheet.dart';
import 'new_part_group.dart';

/// REDESIGN: what a tap and "•••" do with the files of a Werk on the
/// phone (canvas "Werke neu gedacht", boards 5 and 6). A tap opens the file
/// right away, "•••" next to it holds everything else.

/// Label of a group of „Noten & Dateien“: "PDF-Dateien", "Audiodateien",
/// "Weitere Dateien".
String rdFileGroupLabel(BuildContext context, RdFileGroup group) => switch (group) {
  RdFileGroup.pdf => context.l10n.redesignWorkGroupPdf,
  RdFileGroup.audio => context.l10n.redesignWorkGroupAudio,
  RdFileGroup.other => context.l10n.redesignWorkGroupOther,
};

bool rdIsAudioFile(SongFile file) => SongUtils.isAudio(file) || AudioPlayerService.isAudioFile(file.fileName);

/// Opens [file]: recordings play in the app's player (a second tap pauses),
/// everything else opens in the viewer. In the Mac app a Sibelius score of a
/// Werk the person may edit ([editable]) opens in Sibelius and is kept in
/// step, as in "Noten & Dateien"; so does a file opened there before.
/// Without that right the score opens in Sibelius from the same place
/// (Mac and Windows app), so it is not downloaded again each time.
/// [public]: the public Werk page, the system player gets no group logo (see
/// [AudioPlayerService.playFromUrl]). [removed]: a replaced or deleted
/// version ("Ansehen" in "Dateien wiederherstellen").
Future<void> rdOpenWorkFile(
  BuildContext context,
  WidgetRef ref,
  Song song,
  SongFile file, {
  SongDetailData? editable,
  bool public = false,
  bool removed = false,
}) async {
  if (editable != null && (rdOpensInSibelius(file) || rdReadOpenCopy(ref, editable.song.id, file) != null)) {
    // A Word document opened through Attendix comes back too ("Weiter in Word").
    await rdContinueEditing(context, ref, editable, file);
    return;
  }
  if (rdIsAudioFile(file)) {
    final audio = ref.read(audioPlayerServiceProvider);
    final service = ref.read(audioPlayerServiceProvider.notifier);
    if (audio.currentUrl == file.url) {
      await service.togglePlayPause();
    } else {
      await service.playFromUrl(file.url, file.fileName, song.name, brandedCover: !public);
    }
    return;
  }
  // A replaced or deleted version ([removed]) does not take the place of the file.
  if (!public && !removed && await rdViewInSibelius(context, ref, song, file)) return;
  if (!context.mounted) return;
  await openSongFile(context, file);
}

enum _FileAction { share, download, print, telegram, word, sibelius, reveal, finish, replace, part, rename, delete }

/// "•••" of one file, anchored at [button]: Teilen, Herunterladen, Drucken
/// and Telegram for everybody; people who may edit the Werk also change the
/// part, rename and delete (with "Rückgängig" on the page). A sheet passes
/// [beforeDelete] to close itself, so "Rückgängig" can be reached.
Future<void> rdShowWorkFileActions(
  BuildContext button,
  WidgetRef ref,
  SongDetailData data,
  SongFile file,
  List<Group> groups, {
  VoidCallback? beforeDelete,
  bool withPart = true,
}) async {
  final l10n = button.l10n;
  final song = data.song;
  final songId = song.id;
  final label = SongUtils.fileLabel(file, groups, isChoir: data.isChoir);
  final audio = rdIsAudioFile(file);
  // Werke of another group: only its leads change the files.
  final canEdit = !data.readOnly && !data.isPublic && songId != null && ref.read(rdLibraryEditableProvider);
  // Ionic: the iOS app saves PDFs from the viewer, only recordings download.
  final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  final chatId = data.isPublic ? null : ref.read(currentTenantUserProvider).valueOrNull?.telegramChatId;
  // Opened in Sibelius or Word through Attendix (Mac app).
  final openCopy = canEdit ? rdReadOpenCopy(ref, songId, file) : null;

  final action = await showAppActionSheet<_FileAction>(
    button,
    title: label,
    message: file.fileName,
    actions: [
      AppActionSheetAction(value: _FileAction.share, icon: Icons.ios_share, label: l10n.redesignWorkFileShare),
      if (!ios || audio)
        AppActionSheetAction(
          value: _FileAction.download,
          icon: Icons.download_outlined,
          label: l10n.redesignWorkFileDownload,
        ),
      if (!audio)
        AppActionSheetAction(value: _FileAction.print, icon: Icons.print_outlined, label: l10n.redesignWorkFilePrint),
      if (chatId != null && chatId.isNotEmpty)
        AppActionSheetAction(
          value: _FileAction.telegram,
          icon: Icons.send_outlined,
          label: l10n.redesignWorkFileTelegram,
        ),
      if (canEdit) ...[
        // The cards at the top only open/share; the Stimme is changed in
        // "Noten & Dateien".
        if (openCopy != null) ...[
          AppActionSheetAction(
            value: rdIsWordFile(file) ? _FileAction.word : _FileAction.sibelius,
            icon: Icons.north_east,
            label: rdIsWordFile(file) ? l10n.redesignFilesContinueWord : l10n.redesignFilesContinueSibelius,
          ),
          AppActionSheetAction(
            value: _FileAction.reveal,
            icon: Icons.folder_open_outlined,
            label: l10n.redesignFilesContinueReveal,
          ),
          AppActionSheetAction(value: _FileAction.finish, icon: Icons.task_alt, label: l10n.redesignFilesContinueFinish),
        ] else if (rdEditsInWord(file))
          AppActionSheetAction(value: _FileAction.word, icon: Icons.edit_note, label: l10n.redesignFilesWordEdit),
        if (!audio)
          AppActionSheetAction(
            value: _FileAction.replace,
            icon: Icons.upload_file_outlined,
            label: l10n.redesignFilesReplace,
          ),
        if (withPart)
          AppActionSheetAction(value: _FileAction.part, icon: Icons.swap_horiz, label: l10n.redesignWorkFilePart),
        if (rdCanRename(file))
          AppActionSheetAction(
            value: _FileAction.rename,
            icon: Icons.drive_file_rename_outline,
            label: l10n.redesignWorkFileRename,
          ),
        AppActionSheetAction(
          value: _FileAction.delete,
          icon: Icons.delete_outline,
          label: l10n.redesignWorkFileDelete,
          destructive: true,
        ),
      ],
    ],
  );
  if (action == null || !button.mounted) return;

  Future<void> run(Future<void> Function() task) async {
    try {
      await task();
    } catch (e) {
      if (button.mounted) ToastHelper.showError(button, friendlyErrorMessage(e));
    }
  }

  switch (action) {
    case _FileAction.share:
      await rdShareSongFile(
        button,
        ref,
        file,
        subject: '${song.name} · $label',
        copiedMessage: l10n.songsLinkCopied,
        public: data.isPublic,
      );
    case _FileAction.download:
      await rdDownloadWorkFiles(button, ref, song, [file], public: data.isPublic);
    case _FileAction.print:
      final base = (file.fileName.isNotEmpty ? file.fileName : song.name).replaceAll(RegExp(r'\.[^.]+$'), '');
      await run(() async {
        final result = await ref.read(songPrintServiceProvider).printEntries([
          SongPrintEntry(song: song, file: file),
        ], '$base.pdf');
        if (button.mounted && result != null && result.pageCount == 0) {
          ToastHelper.showWarning(button, l10n.songsFlutterPrintFileFailed);
        }
      });
    case _FileAction.telegram:
      await run(() async {
        await ref.read(telegramServiceProvider).sendDocumentPerTelegram(url: file.url, chatId: chatId!);
        if (button.mounted) ToastHelper.showSuccess(button, l10n.songsFlutterTelegramSent);
      });
    case _FileAction.word:
      await rdEditInWord(button, ref, data, file);
    case _FileAction.sibelius:
      await rdEditInSibelius(button, ref, data, file);
    case _FileAction.reveal:
      await rdRevealOpenCopy(button, openCopy!);
    case _FileAction.finish:
      await rdFinishEditing(button, ref, openCopy!);
    case _FileAction.replace:
      await rdReplaceWorkFile(button, ref, songId!, file);
    case _FileAction.part:
      // Ionic category modal: Chor (alle) (choirs) / Sonstige (Freitext) /
      // Aufnahme / Liedtext / groups.
      final result = await showRdFileCategorySheet(
        button,
        title: file.fileName,
        instruments: data.partGroups,
        isChoir: data.isChoir,
        initialInstrumentId:
            data.isChoir && file.instrumentId == null && ((file.note ?? '').isEmpty || isChoirAllFile(note: file.note))
                ? kChoirAllOptionValue
                : file.instrumentId,
        initialNote:
            isChoirAllFile(instrumentId: file.instrumentId, note: file.note) && data.isChoir ? '' : (file.note ?? ''),
        onNewGroup: () async {
          final group = await rdCreatePartGroup(
            button,
            ref,
            groups: data.partGroups,
            suggestion: rdNewPartGroupSuggestion(file.fileName, workName: song.name, isChoir: data.isChoir),
          );
          return group?.id;
        },
      );
      if (result == null) return;
      if (result.instrumentId == file.instrumentId && (result.instrumentId != null || result.note == file.note)) {
        return;
      }
      await run(
        () => ref
            .read(rdWorkFilesProvider(songId!).notifier)
            .setCategory(file, result.instrumentId, result.note, mainGroupId: data.mainGroupId),
      );
    case _FileAction.rename:
      final input = await showAppPrompt(
        button,
        title: l10n.redesignWorkFileRename,
        initialValue: file.fileName,
        confirmText: l10n.commonSave,
      );
      if (input == null) return;
      final name = rdRenamedFileName(file.fileName, input);
      if (name == null) return;
      await run(() => ref.read(rdWorkFilesProvider(songId!).notifier).rename(file, name));
    case _FileAction.delete:
      beforeDelete?.call();
      ref
          .read(rdWorkFilesProvider(songId!).notifier)
          .delete([file], mainGroupId: data.mainGroupId, notice: l10n.redesignFilesDeletedOne(file.fileName));
  }
}

/// "Durch neue Version ersetzen …": the person picks the edited file (same
/// type), which takes the place of [file] (name, part and place stay; the
/// old content is deleted). Works on every device, e.g. after editing a
/// Word file in Word on the phone.
Future<void> rdReplaceWorkFile(BuildContext context, WidgetRef ref, int songId, SongFile file) async {
  final l10n = context.l10n;
  final ext = rdStoredExtension(file);
  final FilePickerResult? result;
  try {
    result = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
  } catch (e) {
    if (context.mounted) ToastHelper.showError(context, friendlyErrorMessage(e));
    return;
  }
  final picked = result?.files.firstOrNull;
  final bytes = picked?.bytes;
  if (picked == null || bytes == null || !context.mounted) return;
  if (bytes.length > rdMaxUploadBytes) {
    ToastHelper.showError(context, l10n.songsFileTooLarge(picked.name));
    return;
  }
  // Same type as the stored file (the display name may have lost its
  // extension by renaming); a file of unknown type is not replaced.
  if (ext.isEmpty || (picked.extension ?? '').toLowerCase() != ext) {
    ToastHelper.showError(
      context,
      ext.isEmpty ? l10n.songsFlutterOpenFileFailed : l10n.redesignFilesReplaceWrongType(ext),
    );
    return;
  }
  final ok = await showAppConfirm(
    context,
    title: l10n.redesignFilesReplaceTitle,
    message: l10n.redesignFilesReplaceMessage(file.fileName, picked.name),
    confirmText: l10n.redesignFilesReplaceConfirm,
  );
  if (!ok || !context.mounted) return;
  try {
    final replaced = await ref.read(rdWorkFilesProvider(songId).notifier).replaceContent(file, bytes);
    if (!context.mounted) return;
    if (replaced == null) {
      ToastHelper.showError(context, l10n.redesignFilesReplaceGone(file.fileName));
    } else {
      ToastHelper.showSuccess(context, l10n.redesignFilesReplaced(file.fileName));
    }
  } catch (e) {
    if (context.mounted) ToastHelper.showError(context, friendlyErrorMessage(e));
  }
}

enum _WorkAction { zip, copy, groupPdfs, restore }

/// Whether the Werk has a public page whose link the share button at the
/// top passes on ([rdShareWorkLink]).
bool rdCanShareWorkLink(SongDetailData data) => (data.songSharingId ?? '').isNotEmpty && data.song.id != null;

/// Share button at the top of the Werk: the link to its public page (no
/// sign-in needed), sent as "🎼 Werk · Komponist" with the link below.
Future<void> rdShareWorkLink(BuildContext button, SongDetailData data) {
  final link = SongUtils.shareLink(data.songSharingId!, data.song.id!);
  return rdShareLink(
    button,
    link,
    subject: SongUtils.shareTitle(data.song),
    message: SongUtils.shareMessage(data.song, link),
    copiedMessage: button.l10n.songsLinkCopied,
  );
}

/// Whether the "•••" of the Werk has anything to offer (see
/// [rdShowWorkMenu]).
/// [removed]: replaced and deleted files that can be brought back (only
/// passed to people who edit the Werk's files).
bool rdWorkMenuHasActions(
  SongDetailData data,
  List<SongFile> files,
  List<Tenant> copyTargets, {
  List<RemovedSongFile> removed = const [],
}) =>
    files.length > 1 ||
    copyTargets.isNotEmpty ||
    (!data.readOnly && !data.isPublic && hasGroupPdfs(files)) ||
    removed.isNotEmpty;

/// Groups of the organisation the Werk can be copied to: every other
/// instance where the person is admin or responsible (Ionic: any logged-in
/// user may copy, limited to those).
List<Tenant> rdCopyTargets(List<Tenant> linked, List<Tenant> mine, int? currentId) => [
  for (final t in linked)
    if (t.id != null && t.id != currentId && _leads(mine.where((m) => m.id == t.id).firstOrNull?.role)) t,
];

bool _leads(int? role) => role == 1 || role == 5;

/// "•••" at the top of the Werk: rarely needed actions (canvas board 6).
Future<void> rdShowWorkMenu(
  BuildContext button,
  WidgetRef ref, {
  required SongDetailData data,
  required List<SongFile> files,
  required List<Group> groups,
  required List<Tenant> copyTargets,
  List<RemovedSongFile> removed = const [],
}) async {
  final l10n = button.l10n;
  final song = data.song;
  final action = await showAppActionSheet<_WorkAction>(
    button,
    title: song.name,
    // On wide screens a small menu at the button, like the Dateiablage.
    anchor: button,
    actions: [
      if (files.length > 1)
        AppActionSheetAction(
          value: _WorkAction.zip,
          icon: Icons.download_outlined,
          label: l10n.redesignWorkZip,
          subtitle: l10n.redesignWorkZipHint(files.length),
        ),
      if (copyTargets.isNotEmpty)
        AppActionSheetAction(
          value: _WorkAction.copy,
          icon: Icons.copy_outlined,
          label: l10n.redesignWorkCopy,
          subtitle: l10n.redesignWorkCopyHint,
        ),
      if (!data.readOnly && !data.isPublic && hasGroupPdfs(files))
        AppActionSheetAction(value: _WorkAction.groupPdfs, icon: Icons.print_outlined, label: l10n.rdWordsPrintGroupPdfs(ref.read(rdGroupKindProvider))),
      // Only while there is something to bring back.
      if (removed.isNotEmpty)
        AppActionSheetAction(
          value: _WorkAction.restore,
          icon: Icons.restore,
          label: l10n.redesignWorkRestore,
          subtitle: l10n.redesignWorkRestoreHint(removed.length),
        ),
    ],
  );
  if (action == null || !button.mounted) return;
  switch (action) {
    case _WorkAction.zip:
      await rdDownloadWorkFiles(button, ref, song, files, public: data.isPublic);
    case _WorkAction.copy:
      await showModalBottomSheet<void>(
        context: button,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: false, // not closable while copying
        // No Material drag handle: it could drag the sheet closed while
        // copying (the sheet draws a decorative one itself).
        backgroundColor: button.rd.bg,
        builder:
            (_) =>
                SafeArea(top: false, child: CopyToTenantSheet(song: song, availableTenants: copyTargets)),
      );
    case _WorkAction.groupPdfs:
      await printGroupPdfs(context: button, ref: ref, song: song, files: files, groups: groups);
    case _WorkAction.restore:
      await rdShowRemovedFiles(button, ref, data, removed);
  }
}

/// Downloads [files] of [song]: one file as it is, several as one ZIP
/// ("Alle Dateien herunterladen" and the selection). For a ZIP a small
/// window with "3 von 19" appears right away while the files load, then the
/// share sheet (Mac and Windows app: "Downloads" with a toast; web: download). Returns
/// true on success. [public]: the public Werk page (no tenant, see
/// [publicSongFileServiceProvider]).
Future<bool> rdDownloadWorkFiles(
  BuildContext context,
  WidgetRef ref,
  Song song,
  List<SongFile> files, {
  bool public = false,
}) async {
  if (files.isEmpty) return false;
  if (files.length == 1) return _downloadOne(context, ref, files.single, public: public);
  final l10n = context.l10n;
  return _withLoadingOverlay(context, l10n.redesignWorkZipLoading(0, files.length), (progress, close) async {
    final path = await ref
        .read(zipServiceProvider)
        .downloadSongFilesAsZip(
          files: files,
          songName: song.name.isEmpty ? 'songs' : song.name,
          onProgress:
              (done, total) =>
                  progress.value =
                      done < total ? l10n.redesignWorkZipLoading(done, total) : l10n.redesignWorkZipPacking,
          onPacked: close,
        );
    if (context.mounted) showSavedToDownloads(context, path);
  });
}

/// "Teilen" for files picked on the phone (app only, the browser
/// downloads): they go into the share sheet as single files (WhatsApp,
/// Mail, AirDrop …), not as a ZIP. While they load "3 von 19" shows; if one
/// cannot load nothing is shared and the toast names it. Returns true on success.
Future<bool> rdShareWorkFiles(BuildContext context, WidgetRef ref, Song song, List<SongFile> files) async {
  if (files.isEmpty) return false;
  final l10n = context.l10n;
  if (files.length == 1) {
    await rdShareSongFile(
      context,
      ref,
      files.single,
      subject: song.name,
      copiedMessage: l10n.songsLinkCopied,
    );
    return true;
  }
  return _withLoadingOverlay(context, l10n.redesignWorkZipLoading(0, files.length), (progress, close) async {
    final bodies = await ref
        .read(zipServiceProvider)
        .loadAll(files, onProgress: (done, total) => progress.value = l10n.redesignWorkZipLoading(done, total));
    close();
    final failed = [
      for (var i = 0; i < files.length; i++)
        if (bodies[i] == null) files[i].fileName,
    ];
    if (failed.isNotEmpty) throw _FilesFailed(l10n.songsFlutterFileDownloadFailed(failed.join(', ')));
    if (!context.mounted) return;
    final used = <String>{};
    final windows = defaultTargetPlatform == TargetPlatform.windows;
    final names = [
      for (final f in files)
        ZipService.uniqueArchiveName(
          f.fileName.isEmpty ? 'datei' : f.fileName,
          used,
          windows: windows,
          // share_plus writes them into the temporary folder.
          maxLength: windows ? windowsShareMaxLength : null,
        ),
    ];
    await Share.shareXFiles(
      [for (var i = 0; i < files.length; i++) XFile.fromData(bodies[i]!, name: names[i])],
      subject: song.name,
      fileNameOverrides: names,
      sharePositionOrigin: shareOriginFor(context),
    );
  });
}

class _FilesFailed implements Exception {
  _FilesFailed(this.message);

  final String message;
}

/// Runs [task] under a small window with [message] (updated through the
/// notifier); `close` takes the window away early (e.g. before the share
/// sheet). Errors become a toast. Returns whether [task] succeeded.
Future<bool> _withLoadingOverlay(
  BuildContext context,
  String message,
  Future<void> Function(ValueNotifier<String> progress, VoidCallback close) task,
) async {
  final l10n = context.l10n;
  final progress = ValueNotifier<String>(message);
  // Close exactly the overlay's route (see printGroupPdfs).
  Route<dynamic>? overlayRoute;
  var overlay = true;
  void closeOverlay() {
    if (!overlay) return;
    overlay = false;
    final route = overlayRoute;
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
  }

  showAppDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      overlayRoute ??= ModalRoute.of(ctx);
      if (!overlay) WidgetsBinding.instance.addPostFrameCallback((_) => closeOverlay());
      return ValueListenableBuilder<String>(
        valueListenable: progress,
        builder: (_, message, _) => PrintLoadingOverlay(message: message),
      );
    },
  );
  try {
    await task(progress, closeOverlay);
    return true;
  } catch (e) {
    closeOverlay();
    if (context.mounted) {
      ToastHelper.showError(
        context,
        switch (e) {
          ZipDownloadException() => e.message(l10n),
          DownloadsFolderException() => e.message(l10n),
          _FilesFailed() => e.message,
          _ => friendlyErrorMessage(e),
        },
      );
    }
    return false;
  } finally {
    closeOverlay();
    progress.dispose();
  }
}

/// Files whose single download is still running: a second click on
/// "Herunterladen" meanwhile does nothing instead of saving "Noten (1).pdf".
@visibleForTesting
final Set<String> rdDownloadsInFlight = {};

Future<bool> _downloadOne(BuildContext context, WidgetRef ref, SongFile file, {required bool public}) async {
  final key = file.url.isEmpty ? file.fileName : file.url;
  if (!rdDownloadsInFlight.add(key)) return false;
  try {
    return await _downloadOneNow(context, ref, file, public: public);
  } finally {
    rdDownloadsInFlight.remove(key);
  }
}

Future<bool> _downloadOneNow(BuildContext context, WidgetRef ref, SongFile file, {required bool public}) async {
  // Ionic 4.17.23: iOS app on a Mac → the browser downloads the file.
  if (await NativeFileService.downloadInMacBrowser(file.url, file.fileName)) return true;
  try {
    final service = ref.read(public ? publicSongFileServiceProvider : songFileServiceProvider);
    final bytes = await service.downloadFileBytes(file.url);
    if (bytes == null) throw Exception(l10nWithoutContext.songsFlutterDownloadFileFailed);
    final path = await file_saver.saveDownload(bytes, file.fileName);
    if (context.mounted) showSavedToDownloads(context, path);
    return true;
  } catch (e) {
    if (context.mounted) {
      ToastHelper.showError(
        context,
        e is DownloadsFolderException ? e.message(context.l10n) : friendlyErrorMessage(e),
      );
    }
    return false;
  }
}
