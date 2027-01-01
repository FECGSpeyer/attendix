// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get a11yAdd => 'Add';

  @override
  String get a11yClearInput => 'Clear input';

  @override
  String get a11yDecrease => 'Decrease';

  @override
  String get a11yHelp => 'Help';

  @override
  String get a11yIncrease => 'Increase';

  @override
  String get a11yMoreActions => 'More actions';

  @override
  String get a11yNextPage => 'Next page';

  @override
  String get a11yPreviousPage => 'Previous page';

  @override
  String a11yRating(Object count) {
    return '$count of 5 stars';
  }

  @override
  String get a11ySelectDate => 'Select date';

  @override
  String get adminAddChurch => 'Add church';

  @override
  String get adminChurchAdded => 'The church was added.';

  @override
  String get adminChurchName => 'Name of the church';

  @override
  String get adminChurchRenamed => 'Church renamed';

  @override
  String adminChurchesCount(Object count) {
    return 'Churches ($count)';
  }

  @override
  String get adminCurrentlyUsed => 'Currently used';

  @override
  String adminDuplicateGroups(Object count) {
    return '$count duplicate group(s) found';
  }

  @override
  String get adminDuplicatesHint =>
      'Churches with the same name can be merged.';

  @override
  String get adminEvaluation => 'Analytics';

  @override
  String adminGb(Object value) {
    return '$value GB';
  }

  @override
  String get adminInvalidLimit =>
      'Please enter a number greater than 0 or clear the field (unlimited).';

  @override
  String get adminInvalidValues => 'Please enter valid values.';

  @override
  String get adminLimitHelper =>
      'Leave empty for unlimited. New instances start with 5 GB.';

  @override
  String get adminMaxStorage => 'Max. storage (GB)';

  @override
  String get adminMerge => 'Merge';

  @override
  String get adminMergeAll => 'Merge all';

  @override
  String get adminMergeAllDuplicates => 'Merge all duplicates';

  @override
  String adminMergeAllMessage(Object total, Object groups) {
    return '$total duplicate(s) in $groups group(s) will be merged. Continue?';
  }

  @override
  String get adminMergeChurches => 'Merge churches';

  @override
  String get adminMergeFailed => 'Merging failed';

  @override
  String adminMergeMessage(Object source, Object target) {
    return '“$source” will be merged into “$target”. All people will be updated. Continue?';
  }

  @override
  String adminMergeMoveMessage(Object source, Object target) {
    return '“$source” will be deleted and all people moved to “$target”. Continue?';
  }

  @override
  String adminMergeWith(Object name) {
    return 'Merge “$name” with...';
  }

  @override
  String adminMerged(Object count) {
    return 'Merged: $count person(s) updated';
  }

  @override
  String adminMergedAll(Object updated, Object total) {
    return '$updated person(s) updated, $total duplicate(s) removed';
  }

  @override
  String get adminMerging => 'Merging churches...';

  @override
  String get adminRenameChurch => 'Rename church';

  @override
  String get adminRenameFailed => 'Renaming failed';

  @override
  String get adminShowAllChurches => 'Show all churches';

  @override
  String adminStorageFor(Object name) {
    return 'File storage: $name';
  }

  @override
  String adminStorageLimit(Object gb) {
    return 'Storage limit: $gb GB';
  }

  @override
  String get adminStorageUnlimited => 'Storage: unlimited';

  @override
  String adminTimesPresent(Object count) {
    return '$count× present';
  }

  @override
  String get adminTitle => 'Administration';

  @override
  String get adminUnlimited => 'Unlimited';

  @override
  String get agendaAddTask => 'Add task';

  @override
  String agendaAddTopics(num count, Object min) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count topics',
      one: '$count topic',
    );
    return 'Add $_temp0 · $min min';
  }

  @override
  String get agendaAgendaUpdated => 'Agenda updated';

  @override
  String get agendaAlreadyInPlan => 'already in the run sheet';

  @override
  String get agendaAlreadyPlanned => ' (already planned)';

  @override
  String get agendaChooseTopics => 'Choose topics';

  @override
  String agendaCreateAsNew(Object name) {
    return 'Create \"$name\" as a new topic';
  }

  @override
  String get agendaCreateFailed => 'Topic could not be created';

  @override
  String get agendaDefault => 'Default';

  @override
  String get agendaDeleteConfirm => 'Really delete topic?';

  @override
  String get agendaDeleteFailed => 'Delete failed';

  @override
  String get agendaDeleteMessage =>
      'It disappears from the topic store. Run sheets and minutes already planned stay unchanged. To remove it from one event only, do it there via \"Add topics\" or in team organization.';

  @override
  String get agendaDeleteTopic => 'Delete topic';

  @override
  String get agendaDeleted => 'Deleted';

  @override
  String get agendaDescription => 'Description';

  @override
  String get agendaDescriptionPlaceholder =>
      'Background, goal, open questions …';

  @override
  String agendaDone(Object who) {
    return '$who · done';
  }

  @override
  String agendaDoneOn(Object who, Object date) {
    return '$who · done $date';
  }

  @override
  String agendaDueOn(Object who, Object date) {
    return '$who · due $date';
  }

  @override
  String get agendaDurationPerSession => 'Duration per meeting (min)';

  @override
  String get agendaEnterTitle => 'Please enter a title';

  @override
  String get agendaFlutterNoMatch => 'No matching topic found.';

  @override
  String get agendaFlutterNoOpenTopics =>
      'No open topics. Create a new one above.';

  @override
  String get agendaFlutterNotFound => 'Topic not found';

  @override
  String get agendaHigh => 'High';

  @override
  String get agendaHistory => 'History';

  @override
  String agendaInsertAfter(Object name) {
    return 'Inserted after \"$name\"';
  }

  @override
  String get agendaInsertAtStart => 'Inserted at the beginning';

  @override
  String get agendaLoadFailed => 'Topics could not be loaded';

  @override
  String get agendaLonger => 'Longer';

  @override
  String get agendaLow => 'Low';

  @override
  String get agendaMedium => 'Medium';

  @override
  String agendaNewEnd(Object where, Object time) {
    return '$where · new end $time';
  }

  @override
  String get agendaNewEvent => 'Create new event';

  @override
  String get agendaNewTopic => 'New topic';

  @override
  String get agendaNoOutcome => 'No outcome';

  @override
  String get agendaNoProtocolEvent => 'No event with agenda planned yet';

  @override
  String get agendaNoTasks => 'No tasks';

  @override
  String get agendaNobody => 'Nobody';

  @override
  String get agendaNotDiscussed => 'Not discussed in any event yet.';

  @override
  String get agendaPlanFailed => 'Topic could not be planned';

  @override
  String get agendaPlanIn => 'Plan in';

  @override
  String get agendaPlanSaveFailed => 'Run sheet could not be saved';

  @override
  String get agendaPlanned => 'Planned';

  @override
  String agendaPlannedFor(Object date) {
    return 'Planned for $date';
  }

  @override
  String get agendaPostponed => 'Postponed';

  @override
  String get agendaPostponedFromLast => 'Postponed from last meeting';

  @override
  String agendaPostponedOn(Object date) {
    return 'Postponed $date';
  }

  @override
  String get agendaPriority => 'Priority';

  @override
  String agendaProposedBy(Object name) {
    return 'Proposed by $name';
  }

  @override
  String agendaRemoveTopics(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count topics',
      one: '$count topic',
    );
    return 'Remove $_temp0';
  }

  @override
  String get agendaRemovedFromPlan => 'will be removed from the run sheet';

  @override
  String get agendaResponsible => 'Responsible';

  @override
  String get agendaSaveFailed => 'Topic could not be saved';

  @override
  String get agendaSearchOrCreate => 'Search or create topic';

  @override
  String get agendaShorter => 'Shorter';

  @override
  String get agendaStatus => 'Status';

  @override
  String get agendaStatusDone => 'Done';

  @override
  String get agendaStatusDropped => 'Dropped';

  @override
  String get agendaStatusOpen => 'Open';

  @override
  String get agendaTasks => 'Tasks';

  @override
  String agendaTasksDone(Object done, Object total) {
    return '$done of $total done';
  }

  @override
  String get agendaTitlePlaceholder => 'What is it about?';

  @override
  String get agendaTopic => 'Topic';

  @override
  String get agendaTopicAdded => 'Topic added';

  @override
  String get agendaTopicRemoved => 'Topic removed from the run sheet';

  @override
  String get agendaTopicStore => 'Topic store';

  @override
  String agendaTopicsAdded(Object count) {
    return '$count topics added';
  }

  @override
  String agendaTopicsRemoved(Object count) {
    return '$count topics removed from the run sheet';
  }

  @override
  String get agendaWhichEvent => 'Plan into which event?';

  @override
  String get appChangePassword => 'Change password';

  @override
  String get appConfirmLinkInvalid =>
      'The confirmation link is invalid or has expired.';

  @override
  String get appEmailConfirmed => 'Email address confirmed. Welcome!';

  @override
  String get appIconChoiceHint =>
      'Choose the icon on your home screen here, separately from the colour theme. After a change, iOS briefly shows its own notice.';

  @override
  String get appMinSixPlaceholder => 'Enter at least 6 characters...';

  @override
  String appNativeAdGoTo(Object store) {
    return 'Go to $store';
  }

  @override
  String get appNativeAdHeader => 'Attendix is available as an app!';

  @override
  String appNativeAdMessage(Object store) {
    return 'Attendix is now available as a native app with push notifications and faster access. Download it now from the $store!';
  }

  @override
  String get appNewPassword => 'Enter new password';

  @override
  String get appPasswordMin =>
      'Please enter a password with at least 6 characters';

  @override
  String get appRedirectLoadApp => 'Get the app from your device\'s store:';

  @override
  String get appResetLinkInvalid => 'The reset link is invalid or has expired.';

  @override
  String assistantAbsenceAffected(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events will be set to excused.',
      one: '1 event will be set to excused.',
      zero: 'No upcoming event is affected.',
    );
    return '$_temp0';
  }

  @override
  String get assistantAbsenceDefaultReason => 'Absent';

  @override
  String get assistantAbsenceDone => 'Absence entered.';

  @override
  String get assistantAbsenceForMe => 'For you';

  @override
  String assistantAbsenceForPerson(Object name) {
    return 'For $name';
  }

  @override
  String get assistantAbsenceTitle => 'Planned absence';

  @override
  String get assistantBeta => 'Beta';

  @override
  String assistantBirthdaysAge(Object age) {
    return 'turns $age';
  }

  @override
  String get assistantBirthdaysTitle => 'Birthdays';

  @override
  String get assistantChangeCancel => 'Cancel';

  @override
  String get assistantChangeCancelled => 'Cancelled, nothing changed.';

  @override
  String assistantChangeConfirmAgain(Object count) {
    return 'Really change all $count?';
  }

  @override
  String assistantChangeDone(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes saved.',
      one: '1 change saved.',
      zero: 'Nothing changed.',
    );
    return '$_temp0';
  }

  @override
  String assistantChangeMore(Object count) {
    return 'and $count more';
  }

  @override
  String assistantChangeNewStatus(Object status) {
    return 'New: $status';
  }

  @override
  String get assistantChangeNotifyHint => 'The leaders are notified as usual.';

  @override
  String assistantChangeReason(Object reason) {
    return 'Reason: $reason';
  }

  @override
  String get assistantChangeSave => 'Save';

  @override
  String get assistantChangeSaving => 'Saving …';

  @override
  String assistantChangeSkippedLocked(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count events stay as they are (deadline passed, registration fields or already signed out).',
      one:
          '1 event stays as it is (deadline passed, registration fields or already signed out).',
    );
    return '$_temp0';
  }

  @override
  String assistantChangeSkippedWindow(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count events are outside the limit (14 days back to 6 months ahead).',
      one: '1 event is outside the limit (14 days back to 6 months ahead).',
    );
    return '$_temp0';
  }

  @override
  String get assistantChangeTitleChildren => 'Sign your children in or out?';

  @override
  String get assistantChangeTitleOthers => 'Change status';

  @override
  String get assistantChangeTitleSelf => 'Shall I enter this?';

  @override
  String get assistantChangeUndo => 'Undo';

  @override
  String get assistantChangeUndoFailed =>
      'Undo did not work. Please check the event.';

  @override
  String get assistantChangeUndone => 'Undone.';

  @override
  String assistantChoiceWhich(Object name) {
    return 'Who do you mean by “$name”?';
  }

  @override
  String get assistantChoiceWhichType => 'Which event type?';

  @override
  String get assistantClear => 'New chat';

  @override
  String assistantCreateDone(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events created.',
      one: '1 event created.',
    );
    return '$_temp0';
  }

  @override
  String assistantCreatePlace(Object place) {
    return 'Place: $place';
  }

  @override
  String assistantCreateSkippedExisting(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days already have an event of this type and are left out.',
      one: '1 day already has an event of this type and is left out.',
    );
    return '$_temp0';
  }

  @override
  String assistantCreateSkippedWindow(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days are in the past or more than 6 months ahead.',
      one: '1 day is in the past or more than 6 months ahead.',
    );
    return '$_temp0';
  }

  @override
  String assistantCreateTitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Create $count events?',
      one: 'Create 1 event?',
    );
    return '$_temp0';
  }

  @override
  String get assistantCreateUndoHint =>
      'Undo deletes exactly these new events again.';

  @override
  String get assistantDutyDone => 'Duty taken over.';

  @override
  String get assistantDutyHint =>
      'You\'ll be signed up for the duty and set to present.';

  @override
  String assistantDutyPlaces(Object occupied, Object required) {
    return '$occupied of $required places taken';
  }

  @override
  String get assistantDutyTitle => 'Take over this duty?';

  @override
  String get assistantEntryEnableHint =>
      'Still off for this group. Tap to switch it on.';

  @override
  String get assistantEntryHint =>
      'Attendance, who is coming, signing out: just write';

  @override
  String get assistantEntryTitle => 'Ask the assistant';

  @override
  String get assistantEventAbsent => 'Signed out';

  @override
  String get assistantEventAbsentNames => 'Signed out';

  @override
  String get assistantEventAllAnswered => 'Everyone has answered.';

  @override
  String get assistantEventOpen => 'Open';

  @override
  String get assistantEventOpenEvent => 'Open event';

  @override
  String get assistantEventOpenNames => 'No answer yet';

  @override
  String get assistantEventPresent => 'Coming';

  @override
  String get assistantEventSongsTitle => 'Pieces';

  @override
  String assistantEventTime(Object time) {
    return '$time';
  }

  @override
  String get assistantHelpTitle => 'This might help';

  @override
  String get assistantInputHint => 'Ask something …';

  @override
  String get assistantIntro =>
      'Hi! I answer questions about your group and can sign you in or out. Before I change anything, I show you exactly what will happen.';

  @override
  String get assistantMessageGenericTitle => 'Message';

  @override
  String get assistantMessageHint =>
      'I don\'t send anything. Check the text and send it yourself.';

  @override
  String get assistantMessageOnlyOpen =>
      'Only those who haven\'t answered yet.';

  @override
  String get assistantMessageOpen => 'Open draft';

  @override
  String assistantMessageReminderBody(Object title, Object date) {
    return 'Reminder of $title on $date.';
  }

  @override
  String assistantMessageReminderBodyTime(
    Object title,
    Object date,
    Object time,
  ) {
    return 'Reminder of $title on $date at $time.';
  }

  @override
  String assistantMessageReminderTitle(Object title) {
    return 'Reminder: $title';
  }

  @override
  String get assistantMessageTitle => 'Message (draft)';

  @override
  String assistantMessageTo(num count, Object to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'To: $to · $count people',
      one: 'To: $to · 1 person',
    );
    return '$_temp0';
  }

  @override
  String get assistantMessageToAll => 'everyone';

  @override
  String get assistantMoveDone => 'Event moved.';

  @override
  String assistantMoveFrom(Object when) {
    return 'Before: $when';
  }

  @override
  String get assistantMoveHint =>
      'Statuses stay. Anyone with an absence on the new day is excused.';

  @override
  String get assistantMoveTitle => 'Move event';

  @override
  String assistantMoveTo(Object when) {
    return 'New: $when';
  }

  @override
  String get assistantNextTitle => 'Next event';

  @override
  String get assistantNoticeAbsenceOutOfRange =>
      'I can enter an absence starting today and up to 6 months ahead.';

  @override
  String get assistantNoticeChangeLater =>
      'I can\'t change that yet. Status, absences, events, pieces, tasks and duties already work. Deleting is never possible in the chat.';

  @override
  String get assistantNoticeDateOutOfRange =>
      'I only create or move events from today up to 6 months ahead.';

  @override
  String get assistantNoticeDisabled =>
      'The assistant is switched off for this group. An admin can switch it on in the settings.';

  @override
  String get assistantNoticeDutyAlready => 'You already have this duty.';

  @override
  String get assistantNoticeDutyFull => 'This duty is already fully staffed.';

  @override
  String get assistantNoticeDutyNotMember =>
      'You\'re not on the list for this duty, so you can\'t take it over.';

  @override
  String get assistantNoticeDutyNotSelf =>
      'You can\'t sign up for this duty yourself. The leaders assign it.';

  @override
  String get assistantNoticeEventLocked =>
      'I do not change this event: it is archived or outside the limit (14 days back to 6 months ahead).';

  @override
  String get assistantNoticeEventsExist =>
      'These days already have an event of this type.';

  @override
  String get assistantNoticeExcuseNeedsReason =>
      'Excusing or reporting being late only works with a reason. Write for example: “Sign me out for Sunday, I am ill”.';

  @override
  String get assistantNoticeFailed =>
      'That didn\'t work just now. Please try again.';

  @override
  String assistantNoticeGroupNotFound(Object name) {
    return 'I can\'t find a group “$name”.';
  }

  @override
  String get assistantNoticeLimit =>
      'Today\'s limit is reached. You can continue tomorrow.';

  @override
  String get assistantNoticeNoAbsenceRights =>
      'Your role can\'t enter planned absences here.';

  @override
  String get assistantNoticeNoBirthdays =>
      'Nobody has a birthday in this period.';

  @override
  String get assistantNoticeNoData =>
      'There are no events that count in this period.';

  @override
  String get assistantNoticeNoDuty => 'I couldn\'t find a matching duty.';

  @override
  String get assistantNoticeNoEvent => 'I can\'t find an event for that.';

  @override
  String get assistantNoticeNoHelp =>
      'I can\'t find anything about that in the help.';

  @override
  String get assistantNoticeNoOwnPerson =>
      'You are not listed as a person in this group, so there is no attendance of your own.';

  @override
  String get assistantNoticeNoRecipients =>
      'There\'s nobody I could write to for this selection.';

  @override
  String get assistantNoticeNoRights =>
      'I can\'t answer this question with your role.';

  @override
  String get assistantNoticeNoSongsForType => 'This event type has no pieces.';

  @override
  String get assistantNoticeNoSongsYet =>
      'No pieces have been added to this event yet.';

  @override
  String get assistantNoticeNoTasks => 'You have no open tasks right now.';

  @override
  String get assistantNoticeNoType =>
      'This group has no event type I can create events with.';

  @override
  String get assistantNoticeNotUnderstood =>
      'I didn\'t understand that. I answer questions about attendance, events, birthdays, pieces, tasks and the app.';

  @override
  String get assistantNoticeNothingToChange =>
      'There is nothing to change: the status is already set, or the event does not allow it (for example the deadline has passed).';

  @override
  String assistantNoticePersonNotFound(Object name) {
    return 'I can\'t find anyone called “$name”.';
  }

  @override
  String get assistantNoticeSelfStatusNotAllowed =>
      'You can sign in, sign out or report being late. Other statuses are set by the leaders.';

  @override
  String assistantNoticeSongNotFound(Object name) {
    return 'I can\'t find a work “$name”.';
  }

  @override
  String assistantNoticeSongsNotFound(Object name) {
    return 'I cannot find pieces for “$name”.';
  }

  @override
  String get assistantNoticeTaskDueOutOfRange =>
      'The due date must be between today and 6 months from now.';

  @override
  String assistantNoticeTooLong(Object max) {
    return 'The message is too long. Please use at most $max characters.';
  }

  @override
  String assistantNoticeTooManyChanges(Object count, Object max) {
    return 'That would be $count changes. The chat does at most $max at once. Please narrow it down, for example to one event or one group.';
  }

  @override
  String assistantPersonBirthday(Object date) {
    return 'Birthday: $date';
  }

  @override
  String assistantPersonGroup(Object name) {
    return 'Group: $name';
  }

  @override
  String get assistantPersonHint =>
      'I don\'t save anything. Check the details in the form and save there.';

  @override
  String assistantPersonMissingGroup(Object name) {
    return 'There is no group \"$name\". Please pick one in the form.';
  }

  @override
  String get assistantPersonOpen => 'Open in form';

  @override
  String get assistantPersonTitle => 'New person (draft)';

  @override
  String get assistantPrivacy =>
      'Only your message goes to the AI service, no data from Attendix. The app works out the answers itself, with your rights. With voice input your device or browser recognises the words; only the text is sent, when you tap Send.';

  @override
  String get assistantRateAll => 'Attendance of everyone';

  @override
  String assistantRateDetail(Object attended, Object total) {
    return 'Attended $attended of $total events';
  }

  @override
  String get assistantRateLowest => 'Came least often';

  @override
  String get assistantRateMe => 'Your attendance';

  @override
  String assistantRateOf(Object name) {
    return 'Attendance of $name';
  }

  @override
  String assistantRateOnlyType(Object type) {
    return 'Only $type';
  }

  @override
  String get assistantRateOpenPerson => 'Open person';

  @override
  String assistantRateRange(Object from, Object to) {
    return '$from to $to';
  }

  @override
  String get assistantSend => 'Send';

  @override
  String get assistantSettingsToggle => 'Chat assistant (beta)';

  @override
  String get assistantSettingsToggleHint =>
      'Everyone in the group can ask questions and sign in or out by chat, leaders can also set statuses and absences of others. Every change needs a confirmation. Only the typed message goes to the AI service.';

  @override
  String assistantSongLastSung(Object date) {
    return 'Last sung on $date';
  }

  @override
  String get assistantSongNever => 'Not sung yet according to the history.';

  @override
  String get assistantSongOpen => 'Open work';

  @override
  String assistantSongsAdded(Object names) {
    return 'New: $names';
  }

  @override
  String get assistantSongsDone => 'Pieces saved.';

  @override
  String assistantSongsNotFound(Object names) {
    return 'Not found: $names';
  }

  @override
  String assistantSongsRemoved(Object names) {
    return 'Removed: $names';
  }

  @override
  String get assistantSongsTitle => 'Pieces for the event';

  @override
  String get assistantStatusAbsent => 'Absent';

  @override
  String get assistantStatusExcused => 'Excused';

  @override
  String get assistantStatusLate => 'Late';

  @override
  String get assistantStatusLateExcused => 'Late (reported)';

  @override
  String get assistantStatusNeutral => 'Open';

  @override
  String get assistantStatusPresent => 'Present';

  @override
  String get assistantSuggestBirthdays => 'Who has a birthday this month?';

  @override
  String get assistantSuggestChildren =>
      'Sign my children out for the next event, they are ill';

  @override
  String get assistantSuggestHelp => 'How do I sign out?';

  @override
  String get assistantSuggestMyRate =>
      'How was my attendance in the last 3 months?';

  @override
  String get assistantSuggestNextEvent => 'When is the next event?';

  @override
  String get assistantSuggestSignOut =>
      'Sign me out for the next event, I am ill';

  @override
  String get assistantSuggestSongs => 'Which pieces are we singing on Sunday?';

  @override
  String get assistantSuggestWhoComes => 'Who is coming to the next event?';

  @override
  String get assistantTaskDone => 'Task created.';

  @override
  String assistantTaskDue(Object date) {
    return 'Due on $date';
  }

  @override
  String assistantTaskFor(Object name) {
    return 'Responsible: $name';
  }

  @override
  String get assistantTaskForMe => 'Responsible: you';

  @override
  String get assistantTaskNobody => 'Nobody responsible yet';

  @override
  String assistantTaskNotified(Object name) {
    return '$name has been notified.';
  }

  @override
  String assistantTaskNotify(Object name) {
    return 'Notify $name';
  }

  @override
  String get assistantTaskNotifyFailed => 'Notifying didn\'t work.';

  @override
  String assistantTaskNotifyHint(Object name) {
    return '$name only gets a message when you tap \"Notify\" after saving.';
  }

  @override
  String get assistantTaskOpen => 'Open task';

  @override
  String assistantTaskPriority(Object priority) {
    return 'Priority: $priority';
  }

  @override
  String get assistantTaskPriorityHigh => 'high';

  @override
  String get assistantTaskPriorityLow => 'low';

  @override
  String get assistantTaskPriorityMedium => 'medium';

  @override
  String get assistantTaskTitle => 'Create a new task?';

  @override
  String assistantTasksDue(Object date) {
    return 'due $date';
  }

  @override
  String get assistantTasksInProgress => 'in progress';

  @override
  String get assistantTasksTitle => 'Your open tasks';

  @override
  String get assistantThinking => 'One moment …';

  @override
  String get assistantTitle => 'Assistant';

  @override
  String get assistantVoiceListening => 'Listening …';

  @override
  String get assistantVoiceStart => 'Voice input';

  @override
  String get assistantVoiceStop => 'Stop voice input';

  @override
  String get assistantVoiceUnavailable =>
      'Voice input is not available here. Please allow the microphone or type your question.';

  @override
  String get attListAddEvent => 'Add event';

  @override
  String get attListAddEvents => 'Add events';

  @override
  String get attListAddSongs => 'Add piece(s)';

  @override
  String get attListArchived => 'Archived';

  @override
  String attListArchivedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archived events',
      one: '$count archived event',
    );
    return '$_temp0';
  }

  @override
  String get attListAverage => 'Average';

  @override
  String get attListChooseOneDate => 'Please choose at least one date';

  @override
  String get attListChooseSongs => 'Choose pieces';

  @override
  String get attListConductor => 'Conductor';

  @override
  String get attListContinue => 'Continue';

  @override
  String attListCountAbsent(Object count) {
    return '$count absent';
  }

  @override
  String attListCountExcused(Object count) {
    return '$count excused';
  }

  @override
  String attListCountPresent(Object count) {
    return '$count present';
  }

  @override
  String get attListDateMulti => 'Date (multiple selection possible)';

  @override
  String get attListDistributeDuties => 'Distribute duties';

  @override
  String get attListDurationDays => 'Duration (in days)';

  @override
  String attListDutyFilled(Object text) {
    return '$text filled';
  }

  @override
  String get attListEnterConductor => 'Enter conductor';

  @override
  String get attListEventAdded => 'Event added';

  @override
  String get attListEventTypes => 'Event types';

  @override
  String get attListEvents => 'Events';

  @override
  String get attListEventsAdded => 'Events added';

  @override
  String attListEventsSelected(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events selected',
      one: '$count event selected',
    );
    return '$_temp0';
  }

  @override
  String get attListHolidays => 'Public holidays';

  @override
  String get attListHolidaysOfState => 'Public holidays of the selected state';

  @override
  String get attListInfoText => 'Info text (optional)';

  @override
  String get attListInfoTextHelper => 'This text is shown instead of the type.';

  @override
  String get attListInvalidType => 'Invalid event type selected';

  @override
  String get attListLess => 'Less';

  @override
  String get attListMore => 'More';

  @override
  String attListNeededPeople(Object label) {
    return 'People needed · $label';
  }

  @override
  String get attListNoDate => 'No date selected';

  @override
  String get attListNoEventsYet => 'No events have been created yet';

  @override
  String get attListNoSongsFound => 'No pieces found';

  @override
  String get attListNoSongsSelected => 'No pieces selected';

  @override
  String get attListOtherConductor => 'Other conductor';

  @override
  String get attListPlace => 'Location (for navigation)';

  @override
  String get attListPlacePlaceholder =>
      'e.g. Community Hall, 1 Main Street, Springfield';

  @override
  String attListPresentOf(Object present, Object total) {
    return '$present of $total present';
  }

  @override
  String get attListRemoveConfirm => 'Do you really want to remove the event?';

  @override
  String get attListSchoolHolidays => 'School holidays';

  @override
  String get attListSchoolHolidaysOfState =>
      'School holidays of the selected state';

  @override
  String get attListSearchSong => 'Search piece...';

  @override
  String get attListShowAll => 'Show all';

  @override
  String get attListShowArchived => 'Show archived';

  @override
  String get attListSongs => 'Pieces';

  @override
  String get attListSongsLabel => 'Piece(s)';

  @override
  String attListSongsSelected(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces',
      one: '$count piece',
    );
    return '$_temp0 selected';
  }

  @override
  String get attListTodayDeselected => 'Today\'s date was deselected';

  @override
  String get attListType => 'Type';

  @override
  String get attListUnknownConductor => 'Unknown conductor';

  @override
  String get attListUnknownSong => 'Unknown song';

  @override
  String get attendanceAdd => 'Add';

  @override
  String get attendanceAddNote => 'Add note';

  @override
  String get attendanceAddPeopleFailed => 'Could not add the people';

  @override
  String get attendanceAddPerson => 'Add person';

  @override
  String attendanceAddPersonsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count people',
      one: 'Add $count person',
    );
    return '$_temp0';
  }

  @override
  String get attendanceAddTodo => 'Add to-do';

  @override
  String get attendanceAddTopics => 'Add topics';

  @override
  String get attendanceAddingPeople => 'Adding people...';

  @override
  String get attendanceAddressPlaceholder => 'Address or place name';

  @override
  String get attendanceAllAlreadyIncluded =>
      'Everyone is already part of this attendance.';

  @override
  String get attendanceArchive => 'Archive';

  @override
  String get attendanceArchiveConfirmHeader => 'Archive event?';

  @override
  String get attendanceArchiveConfirmMessage =>
      'Members will no longer see this event or their attendance for it. Admins and responsibles still see it and can restore it at any time.';

  @override
  String get attendanceArchiveFailed => 'The event could not be changed.';

  @override
  String get attendanceArchivedBanner => 'Archived';

  @override
  String get attendanceArchivedBannerHint =>
      'Hidden from members. Only admins and responsibles can see this event.';

  @override
  String get attendanceArchivedToast => 'Event archived';

  @override
  String get attendanceAssign => 'Assign';

  @override
  String get attendanceAssignPerson => 'Assign person';

  @override
  String attendanceAssignedNotified(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Assigned, the people will be notified',
      one: 'Assigned, the person will be notified',
    );
    return '$_temp0';
  }

  @override
  String attendanceAtTime(Object time) {
    return ' at $time';
  }

  @override
  String get attendanceAttachmentUploaded => 'Attachment uploaded';

  @override
  String get attendanceAvailable => 'Available';

  @override
  String attendanceCannotWithNote(Object note) {
    return 'Can\'t: $note';
  }

  @override
  String get attendanceChangeConductor => 'Change conductor';

  @override
  String get attendanceChangeFolder => 'Change folder';

  @override
  String attendanceChangedOn(Object date) {
    return '· changed on $date';
  }

  @override
  String get attendanceChecklist => 'Checklist';

  @override
  String get attendanceChecklistRestored => 'Checklist restored';

  @override
  String get attendanceChoose => 'Choose';

  @override
  String get attendanceChoosePeople => 'Choose people';

  @override
  String get attendanceChoosePersonMin => 'Please choose at least one person';

  @override
  String get attendanceChurchOverview => 'Church overview';

  @override
  String get attendanceClearFilter => 'Clear filter';

  @override
  String get attendanceConfirmed => 'confirmed';

  @override
  String get attendanceConnectionRestored => 'Connection restored';

  @override
  String get attendanceCreateNewPerson => 'Create new person';

  @override
  String get attendanceCreateNewPersonHint =>
      'Is created and added to this event right away.';

  @override
  String get attendanceCreateRunSheet => 'Create run sheet';

  @override
  String attendanceCurrentNote(Object note) {
    return 'Current: $note';
  }

  @override
  String get attendanceCustomNote => 'Custom note';

  @override
  String get attendanceCustomNoteEllipsis => 'Custom note...';

  @override
  String get attendanceDate => 'Date';

  @override
  String get attendanceDeadlineDate => 'Deadline';

  @override
  String get attendanceDeadlineHelper =>
      'People can only sign up until this date. Signing out is still possible.';

  @override
  String get attendanceDeadlineHours => 'Deadline in hours (optional)';

  @override
  String get attendanceDeclined => 'declined';

  @override
  String get attendanceDefaultSortGroup => 'Default (group)';

  @override
  String get attendanceDeleteNote => 'Delete note';

  @override
  String get attendanceDeleteTodo => 'Delete to-do';

  @override
  String get attendanceDeleteTodoConfirm =>
      'Do you really want to delete this to-do?';

  @override
  String get attendanceDeletedByOther =>
      'This attendance was just deleted by another user';

  @override
  String get attendanceDescriptionAttachment => 'Description & attachment';

  @override
  String get attendanceDescriptionPlaceholder => 'Enter description...';

  @override
  String get attendanceDraft => 'Draft';

  @override
  String attendanceDraftEdited(Object date) {
    return 'Draft · last edited $date';
  }

  @override
  String get attendanceDueNow => 'Due now';

  @override
  String attendanceDueOn(Object date) {
    return '· due $date';
  }

  @override
  String get attendanceEditDescription => 'Edit description & attachment';

  @override
  String get attendanceEditRegFields => 'Edit sign-up fields';

  @override
  String get attendanceEditRunSheet => 'Edit run sheet';

  @override
  String get attendanceEmailLink => 'Link in the email';

  @override
  String get attendanceEnd => 'End';

  @override
  String get attendanceEnterNote => 'Enter note...';

  @override
  String get attendanceEnterText => 'Please enter a text';

  @override
  String get attendanceEventFallback => 'Event';

  @override
  String attendanceEventOnDate(Object type, Object date) {
    return '$type on $date';
  }

  @override
  String get attendanceExplicitStatus => 'Explicit status selection';

  @override
  String get attendanceExplicitStatusHint =>
      'Choose status from a dropdown instead of tapping';

  @override
  String get attendanceExportExcel => 'Export attendance to Excel';

  @override
  String get attendanceExportPdf => 'Export (PDF)';

  @override
  String get attendanceExportPdfA5 => 'Export (PDF 2x A5)';

  @override
  String get attendanceFewerPeopleNeeded => 'Fewer people needed';

  @override
  String get attendanceFilesFolder => 'Folder in file storage';

  @override
  String get attendanceFilesFolderHint => 'e.g. recordings of the event';

  @override
  String attendanceFilterActive(Object count) {
    return '$count active';
  }

  @override
  String get attendanceFlutterA4Standard => 'A4 (default)';

  @override
  String get attendanceFlutterA5OnA4 => '2x A5 on A4';

  @override
  String get attendanceFlutterAddAttachment => 'Add attachment';

  @override
  String get attendanceFlutterAddPhoto => 'Add photo';

  @override
  String get attendanceFlutterAsImage => 'As image';

  @override
  String attendanceFlutterAttendancesCount(Object count) {
    return '$count events';
  }

  @override
  String get attendanceFlutterCalendar => 'Calendar';

  @override
  String get attendanceFlutterCamera => 'Camera';

  @override
  String get attendanceFlutterChooseDeadline => 'Choose registration deadline';

  @override
  String get attendanceFlutterChooseType => 'Please choose an event type';

  @override
  String get attendanceFlutterCreatingExcel => 'Creating Excel export...';

  @override
  String get attendanceFlutterDataUnavailable => 'Data not available';

  @override
  String get attendanceFlutterDeadlineDisabled =>
      'Registration deadline disabled';

  @override
  String get attendanceFlutterDeadlineEnabled =>
      'Registration deadline enabled';

  @override
  String get attendanceFlutterDeadlineUpdated =>
      'Registration deadline updated';

  @override
  String get attendanceFlutterDeleteTodoTitle => 'Delete to-do?';

  @override
  String get attendanceFlutterEndAfterStart => 'End must be after start';

  @override
  String get attendanceFlutterEndTime => 'End time';

  @override
  String get attendanceFlutterEndTimeUpdated => 'End time updated';

  @override
  String attendanceFlutterErrorWith(Object error) {
    return 'Error: $error';
  }

  @override
  String attendanceFlutterEventsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '$count event',
    );
    return '$_temp0';
  }

  @override
  String get attendanceFlutterExcusedShort => 'Exc.';

  @override
  String get attendanceFlutterExportFormat => 'Export format';

  @override
  String get attendanceFlutterGallery => 'Gallery';

  @override
  String get attendanceFlutterHoliday => 'Public holiday';

  @override
  String get attendanceFlutterListLoadFailed =>
      'The attendance list could not be loaded.';

  @override
  String get attendanceFlutterLoadError => 'Error while loading';

  @override
  String get attendanceFlutterNoAccount => 'This person has no account';

  @override
  String get attendanceFlutterNoEntry => 'No attendance entry found';

  @override
  String get attendanceFlutterNoEventTypes => 'No event types configured';

  @override
  String get attendanceFlutterNoItemsToExport => 'No programme items to export';

  @override
  String get attendanceFlutterNoItemsToSend => 'No programme items to send';

  @override
  String get attendanceFlutterNoPermission => 'No permission';

  @override
  String get attendanceFlutterNoPlanToExport => 'No run sheet to export';

  @override
  String get attendanceFlutterNoPlanToSend => 'No run sheet to send';

  @override
  String get attendanceFlutterNoTodos => 'No to-dos yet';

  @override
  String get attendanceFlutterNotFound => 'Attendance not found';

  @override
  String get attendanceFlutterNoteDeleted => 'Note deleted';

  @override
  String get attendanceFlutterNotesOptional => 'Notes (optional)';

  @override
  String get attendanceFlutterOnePlanPerPage => 'One plan per page';

  @override
  String get attendanceFlutterOpen => 'Open';

  @override
  String get attendanceFlutterPhoto => 'Photo';

  @override
  String get attendanceFlutterPhotoUploaded => 'Photo uploaded';

  @override
  String get attendanceFlutterPlanNotShared => 'The plan is no longer shared';

  @override
  String get attendanceFlutterPlanSentTelegram => 'Plan sent via Telegram';

  @override
  String get attendanceFlutterPlanShared =>
      'The plan is now shared with members';

  @override
  String get attendanceFlutterQuickPreview => 'For a quick preview';

  @override
  String get attendanceFlutterRecordAttendance => 'Record attendance';

  @override
  String get attendanceFlutterRegFieldsSaved => 'Registration fields saved';

  @override
  String get attendanceFlutterRemoveAttachment => 'Remove attachment';

  @override
  String get attendanceFlutterRestoreChecklistMessage =>
      'The current checklist will be replaced by the default checklist.';

  @override
  String get attendanceFlutterRestoreChecklistTitle => 'Restore checklist?';

  @override
  String attendanceFlutterSaveFailedWith(Object error) {
    return 'Could not save: $error';
  }

  @override
  String get attendanceFlutterSchoolHolidays => 'School holidays';

  @override
  String get attendanceFlutterSelectDate => 'Select date';

  @override
  String attendanceFlutterSendFailedWith(Object error) {
    return 'Sending failed: $error';
  }

  @override
  String attendanceFlutterShowAllCount(Object count) {
    return 'Show all $count';
  }

  @override
  String get attendanceFlutterShowLess => 'Show less';

  @override
  String get attendanceFlutterSongRemoved => 'Piece removed';

  @override
  String get attendanceFlutterStandardFormat => 'Default format';

  @override
  String get attendanceFlutterStartTimeUpdated => 'Start time updated';

  @override
  String get attendanceFlutterTelegramNotConnected =>
      'Telegram is not connected. Please connect it in the settings first.';

  @override
  String get attendanceFlutterTodoAdded => 'To-do added';

  @override
  String get attendanceFlutterTodoDeleted => 'To-do deleted';

  @override
  String get attendanceFlutterTwoIdenticalPlans =>
      'Two identical plans (landscape)';

  @override
  String get attendanceFlutterTwoPlansOnePage => 'Two plans on one page';

  @override
  String attendanceFlutterUploadFailedWith(Object error) {
    return 'Upload failed: $error';
  }

  @override
  String get attendanceFlutterUploadingPhoto => 'Uploading photo...';

  @override
  String get attendanceGeneral => 'General';

  @override
  String attendanceInDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'in $count day',
    );
    return '$_temp0';
  }

  @override
  String attendanceInHours(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count hours',
      one: 'in $count hour',
    );
    return '$_temp0';
  }

  @override
  String get attendanceInfoText => 'Info text';

  @override
  String attendanceLastChangedBy(Object name) {
    return 'Last changed by $name';
  }

  @override
  String attendanceLastChangedByAt(Object name, Object date, Object time) {
    return 'Last changed by $name on $date at $time';
  }

  @override
  String get attendanceLateExcusedParen => 'Late (excused)';

  @override
  String get attendanceLoadFailed => 'Attendance list could not be loaded';

  @override
  String get attendanceLoadFailedReopen =>
      'Attendance could not be loaded. Please open it again.';

  @override
  String get attendanceLoadPeopleFailed => 'Could not load people';

  @override
  String get attendanceLoadingPeople => 'Loading people...';

  @override
  String get attendanceMatchingPeople => 'Matching people';

  @override
  String get attendanceMessage => 'Message';

  @override
  String get attendanceMessagePlaceholder => 'Message text';

  @override
  String attendanceMinutesShort(Object min) {
    return '$min min';
  }

  @override
  String get attendanceMorePeopleNeeded => 'More people needed';

  @override
  String attendanceNeeded(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return 'Needed: $_temp0';
  }

  @override
  String attendanceNewPersonAddFailed(Object name) {
    return '$name was created but could not be added to the event.';
  }

  @override
  String attendanceNewPersonAdded(Object name) {
    return '$name created and added';
  }

  @override
  String get attendanceNewPersonCreate => 'Create';

  @override
  String get attendanceNewPersonFailed => 'The person could not be created.';

  @override
  String get attendanceNewPersonFirstName => 'First name';

  @override
  String get attendanceNewPersonHint =>
      'The person becomes a member of the group and is added to this event right away. Add more details later on the person.';

  @override
  String get attendanceNewPersonLastName => 'Last name';

  @override
  String get attendanceNewPersonNameMissing =>
      'Please enter first and last name.';

  @override
  String attendanceNewPersonOthersMissing(Object name) {
    return '$name was created and added, but is still missing in other upcoming events.';
  }

  @override
  String get attendanceNewPersonTitle => 'New person';

  @override
  String get attendanceNoConnection => 'No internet connection';

  @override
  String get attendanceNoDefaultChecklist => 'No default checklist available';

  @override
  String get attendanceNoGroup => 'No group';

  @override
  String get attendanceNoPeople => 'No people';

  @override
  String get attendanceNobodyAssigned => 'Nobody assigned';

  @override
  String get attendanceNotStarted => 'Not started yet';

  @override
  String get attendanceNoteAdded => 'Note added';

  @override
  String get attendanceNotes => 'Notes';

  @override
  String get attendanceOffline => 'Offline';

  @override
  String get attendanceOnlyNeutral => 'Only people without status';

  @override
  String get attendanceOnlyNeutralHint =>
      'Only sends to people who have not responded yet';

  @override
  String get attendanceOpenProtocol => 'Open minutes';

  @override
  String get attendanceOtherPeople => 'Other people';

  @override
  String attendanceOverdueDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days overdue',
      one: '$count day overdue',
    );
    return '$_temp0';
  }

  @override
  String attendanceOverdueHours(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours overdue',
      one: '$count hour overdue',
    );
    return '$_temp0';
  }

  @override
  String attendancePending(Object count) {
    return '$count pending';
  }

  @override
  String attendancePeopleAdded(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people added',
      one: '$count person added',
    );
    return '$_temp0';
  }

  @override
  String get attendancePersonRemoveFailed => 'Could not remove the person';

  @override
  String get attendancePersonRemoved => 'Person removed from attendance';

  @override
  String get attendancePictureFailed =>
      'Could not add the picture, please try again later';

  @override
  String get attendancePlace => 'Location';

  @override
  String get attendancePresentNotAssigned => 'Present, not assigned';

  @override
  String get attendancePresentPeople => 'Present';

  @override
  String get attendanceProtocol => 'Minutes';

  @override
  String get attendancePublished => 'Published';

  @override
  String attendancePublishedOn(Object date) {
    return 'Published on $date';
  }

  @override
  String get attendanceReadProtocol => 'Read minutes';

  @override
  String get attendanceRegFields => 'Sign-up fields';

  @override
  String attendanceRegularlyUnavailableWithReason(Object reason) {
    return 'Regularly unavailable: $reason';
  }

  @override
  String get attendanceReload => 'Reload';

  @override
  String get attendanceReloadFailed => 'Reload failed. Please try again.';

  @override
  String get attendanceReminderInfo =>
      'The reminder is sent as an app notification and by email. You can freely adjust the subject and message.';

  @override
  String get attendanceReminderSent => 'Reminder sent';

  @override
  String attendanceReminderTitle(Object event) {
    return '🔔 Reminder: $event';
  }

  @override
  String get attendanceRemoveFolder => 'Remove folder';

  @override
  String get attendanceRemovePerson => 'Remove person';

  @override
  String attendanceRemovePersonConfirm(Object name) {
    return 'Do you really want to remove $name from this attendance? This action cannot be undone.';
  }

  @override
  String get attendanceRequested => 'requested';

  @override
  String get attendanceResetChecklist => 'Reset checklist';

  @override
  String get attendanceRestore => 'Restore';

  @override
  String get attendanceRestoredToast => 'Event restored';

  @override
  String get attendanceRunSheetAgenda => 'Run sheet & agenda';

  @override
  String get attendanceSelfSignedUp => 'signed up themselves';

  @override
  String get attendanceSend => 'Send';

  @override
  String get attendanceSendFailed => 'Sending failed';

  @override
  String get attendanceSendReminder => 'Send reminder';

  @override
  String get attendanceSendReminderShort => 'Send reminder';

  @override
  String get attendanceSending => 'Sending...';

  @override
  String get attendanceSetDeadline => 'Set sign-up deadline';

  @override
  String get attendanceSetNeutral => 'Set status to neutral';

  @override
  String get attendanceShare => 'Share';

  @override
  String get attendanceShareRunSheet => 'Share run sheet';

  @override
  String get attendanceShowPictures => 'Show pictures';

  @override
  String get attendanceShowRegFields => 'Show sign-up fields';

  @override
  String get attendanceSignedOut => 'signed out';

  @override
  String attendanceSongsChip(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces',
      one: '$count piece',
    );
    return '$_temp0';
  }

  @override
  String attendanceSongsCount(Object count) {
    return 'Pieces ($count)';
  }

  @override
  String get attendanceSongsNoScoresForYou => 'No sheet music for you';

  @override
  String get attendanceSongsOpenRunSheet => 'Open run sheet';

  @override
  String get attendanceSongsPrintAll => 'Print all sheet music';

  @override
  String get attendanceSongsShow => 'Show pieces';

  @override
  String attendanceSongsTileEvents(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: 'Next event',
    );
    return '$_temp0';
  }

  @override
  String get attendanceSongsTitle => 'Pieces';

  @override
  String get attendanceSorting => 'Sorting';

  @override
  String get attendanceStaffing => 'Staffing';

  @override
  String get attendanceStart => 'Start';

  @override
  String get attendanceStartChecklist => 'Start checklist';

  @override
  String get attendanceStartLabel => 'Start';

  @override
  String get attendanceStartSession => 'Start meeting & take minutes';

  @override
  String get attendanceStatusChangeFailed =>
      'Could not change the attendance status, please try again later';

  @override
  String get attendanceStatusFilter => 'Status filter';

  @override
  String get attendanceStatusNotChanged =>
      'The status has not been changed yet';

  @override
  String get attendanceStatusOverview => 'Status overview';

  @override
  String get attendanceSubject => 'Subject';

  @override
  String get attendanceSubjectPlaceholder =>
      'e.g. 🔔 Reminder: Rehearsal on 01/09/2026';

  @override
  String get attendanceTasksFromEvent => 'Tasks from this event';

  @override
  String get attendanceTelegramCard => 'Send as Telegram card';

  @override
  String get attendanceTelegramCardFailed =>
      'The Telegram card could not be created.';

  @override
  String get attendanceTelegramCardHint =>
      'Pick the group in Telegram. @attendix_bot posts a card for this event there, where everyone with a linked Telegram can sign in and out.';

  @override
  String get attendanceTelegramCardOpen => 'Open Telegram';

  @override
  String get attendanceTelegramImage => 'Send via Telegram (image)';

  @override
  String get attendanceTelegramPdf => 'Send via Telegram (PDF)';

  @override
  String get attendanceTelegramPdfA5 => 'Send via Telegram (PDF 2x A5)';

  @override
  String attendanceTimeOClock(Object time) {
    return '$time';
  }

  @override
  String get attendanceToSong => 'Go to piece';

  @override
  String get attendanceTodoText => 'To-do text...';

  @override
  String attendanceTotalPeople(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return 'Total: $_temp0';
  }

  @override
  String get attendanceTryAgain => 'Please try again.';

  @override
  String get attendanceUnassign => 'Remove';

  @override
  String get attendanceUnassignConfirm => 'Remove from this duty?';

  @override
  String get attendanceUploadFailed => 'Upload failed';

  @override
  String get attendanceView => 'View';

  @override
  String get attendanceWhoChanged => 'Who changed it?';

  @override
  String audioPlayFailed(Object error) {
    return 'Playback failed: $error';
  }

  @override
  String get authConfirmEmailFirst =>
      'Please confirm your email address first.';

  @override
  String get authConfirmationResent => 'Confirmation email sent again';

  @override
  String get authInvalidCredentials => 'Invalid credentials';

  @override
  String get authResendConfirmationFailed =>
      'Could not send the confirmation email';

  @override
  String get authResetFailed => 'Could not reset the password';

  @override
  String get authResetRetry => 'Reset failed, please try again';

  @override
  String get authResetSent => 'Password reset email sent';

  @override
  String get authUserNotFound => 'User not found';

  @override
  String get autoMessagesActive => 'Active';

  @override
  String get autoMessagesActiveHint =>
      'A rule that is switched on applies from now on. Past events are not sent afterwards. Check the preview below first.';

  @override
  String get autoMessagesAllTypes => 'all event types';

  @override
  String get autoMessagesAllowResponses => 'Members can reply';

  @override
  String get autoMessagesAllowResponsesHint =>
      'Buttons “Add reason” and “I was there” in the message';

  @override
  String get autoMessagesChannelEmail => 'Email';

  @override
  String get autoMessagesChannelPush => 'Push / Telegram';

  @override
  String get autoMessagesChannels => 'Channels';

  @override
  String get autoMessagesChipCopy => 'Copy';

  @override
  String get autoMessagesChipEmail => 'Email';

  @override
  String get autoMessagesChipPush => 'Push';

  @override
  String get autoMessagesChipResponses => 'Add reason';

  @override
  String get autoMessagesCopy => 'Copy (optional)';

  @override
  String get autoMessagesCopyHint =>
      'One summary per event of who was contacted.';

  @override
  String get autoMessagesCopyResponsibles => 'Admins and people in charge';

  @override
  String get autoMessagesCopyVoiceLeaders =>
      'Section leaders (their group only)';

  @override
  String get autoMessagesCustomHint =>
      'Your own text is sent as you write it, in every language. Tap a placeholder to insert it.';

  @override
  String get autoMessagesCustomText => 'Own text';

  @override
  String autoMessagesDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String get autoMessagesDecideAcceptPresent =>
      'Set the status to “present”? The person will be notified.';

  @override
  String get autoMessagesDecideAcceptReason =>
      'Set the status to “excused”? The person will be notified.';

  @override
  String get autoMessagesDecideReject =>
      'Reject the reply? The status stays, the reason stays as a note.';

  @override
  String get autoMessagesDecidedAccepted => 'Accepted';

  @override
  String get autoMessagesDecidedRejected => 'Rejected';

  @override
  String get autoMessagesDelay => 'Wait after the event ends';

  @override
  String get autoMessagesDelayHint =>
      'During this time you can still correct the attendance or suspend the message for this event.';

  @override
  String autoMessagesDelayHours(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hrs',
      one: '$count hr',
    );
    return '$_temp0 later';
  }

  @override
  String autoMessagesDelayMinutes(Object count) {
    return '$count min later';
  }

  @override
  String get autoMessagesDelayNone => 'Right after the end';

  @override
  String get autoMessagesDeleteConfirm => 'Delete rule?';

  @override
  String get autoMessagesDeleteHint => 'Messages already sent are kept.';

  @override
  String get autoMessagesDeleteRule => 'Delete rule';

  @override
  String get autoMessagesDisabledToast => 'Rule switched off';

  @override
  String get autoMessagesEnabledToast => 'Rule switched on';

  @override
  String get autoMessagesErrChannel => 'Please choose at least one channel';

  @override
  String get autoMessagesErrName => 'Please give the rule a name';

  @override
  String get autoMessagesErrStatus => 'Please choose at least one trigger';

  @override
  String get autoMessagesErrText => 'Please enter a title and a text';

  @override
  String get autoMessagesExcuse => 'Excuse';

  @override
  String get autoMessagesExcuseAfterCheck => 'Excused after confirmation';

  @override
  String get autoMessagesExcuseInstant => 'Excused right away';

  @override
  String get autoMessagesFreqCount => 'From how many times';

  @override
  String get autoMessagesFreqDays => 'Period';

  @override
  String get autoMessagesFreqEach => 'Every time';

  @override
  String get autoMessagesFreqHintEach => 'For every matching event.';

  @override
  String autoMessagesFreqHintStreak(Object count) {
    return 'Only when someone misses $count times in a row. After that only again once they attended in between.';
  }

  @override
  String autoMessagesFreqHintWindow(Object days, Object count) {
    return 'When someone matches for the ${count}th time within $days days.';
  }

  @override
  String get autoMessagesFreqStreak => 'In a row';

  @override
  String autoMessagesFreqStreakShort(Object count) {
    return 'from $count× in a row';
  }

  @override
  String get autoMessagesFreqWindow => 'In a period';

  @override
  String autoMessagesFreqWindowShort(Object count, Object days) {
    return 'from $count× in $days days';
  }

  @override
  String get autoMessagesGeneral => 'General';

  @override
  String get autoMessagesGroups => 'Groups';

  @override
  String get autoMessagesGroupsAll =>
      'Nothing selected: applies to all groups.';

  @override
  String get autoMessagesGroupsSome =>
      'Applies only to people from the selected groups.';

  @override
  String get autoMessagesHistEmpty => 'This rule has not sent anything yet.';

  @override
  String get autoMessagesHistRead => 'read';

  @override
  String get autoMessagesHistResponses => 'replies';

  @override
  String get autoMessagesHistRowNone => 'Nobody matched';

  @override
  String get autoMessagesHistRowNotRecorded =>
      'Not sent: attendance was not taken';

  @override
  String autoMessagesHistRowSent(num count, Object read, Object responses) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return '$_temp0 · $read read · $responses replies';
  }

  @override
  String autoMessagesHistRowSuspended(Object name) {
    return 'Suspended by $name';
  }

  @override
  String get autoMessagesHistSent => 'people contacted';

  @override
  String get autoMessagesHistory => 'History';

  @override
  String get autoMessagesHowOften => 'How often?';

  @override
  String get autoMessagesIntro =>
      'Automatically send members a message after an event, for example when they were absent without cancelling. All rules stay off until you switch them on.';

  @override
  String autoMessagesLastWeek(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people contacted',
      one: '$count person contacted',
    );
    return 'Last 7 days: $_temp0';
  }

  @override
  String get autoMessagesLess => 'Less';

  @override
  String get autoMessagesLoadFailed => 'Automatic messages could not be loaded';

  @override
  String autoMessagesManualBody(Object termin, Object datum, Object instanz) {
    return 'Hi,\n\nyou were not at $termin on $datum and had not cancelled.\n\nIf you had a reason, feel free to add it in the app. Please cancel in advance next time.\nYour team at $instanz';
  }

  @override
  String autoMessagesManualRecipients(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unexcused people',
      one: '$count unexcused person',
    );
    return '$_temp0 of this event';
  }

  @override
  String get autoMessagesManualTitle => 'We missed you';

  @override
  String get autoMessagesMessage => 'Message';

  @override
  String get autoMessagesMore => 'More';

  @override
  String get autoMessagesName => 'Name';

  @override
  String get autoMessagesNewRule => 'New rule';

  @override
  String get autoMessagesOnlyEmail => 'email only';

  @override
  String get autoMessagesOpenTermin => 'Open event';

  @override
  String autoMessagesPanelNone(Object rule) {
    return '“$rule”: nobody matched';
  }

  @override
  String autoMessagesPanelNotRecorded(Object rule) {
    return '“$rule” not sent: attendance was not taken';
  }

  @override
  String autoMessagesPanelPending(Object rule) {
    return '“$rule” will be checked shortly';
  }

  @override
  String get autoMessagesPanelPendingHint =>
      'The message only goes out when attendance has been taken.';

  @override
  String autoMessagesPanelResponses(Object count) {
    return 'Replies ($count open)';
  }

  @override
  String get autoMessagesPanelSaysPresent => 'Says: “I was there”';

  @override
  String autoMessagesPanelSent(Object rule, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return '“$rule” went to $_temp0';
  }

  @override
  String autoMessagesPanelSuspended(Object rule) {
    return '“$rule” is suspended for this event';
  }

  @override
  String autoMessagesPanelWillSend(Object rule, Object time) {
    return '“$rule” goes out at $time';
  }

  @override
  String get autoMessagesPanelWillSendHint =>
      'Until then you can still correct the attendance.';

  @override
  String get autoMessagesPreview => 'Preview';

  @override
  String autoMessagesPreviewAt(Object time) {
    return 'It would have been sent on $time';
  }

  @override
  String autoMessagesPreviewExcluded(Object excused, Object paused) {
    return 'Not contacted: $excused cancelled, $paused paused';
  }

  @override
  String get autoMessagesPreviewFailed => 'Preview could not be loaded';

  @override
  String get autoMessagesPreviewHint =>
      'The preview sends nothing. With “In a row”, earlier events count too.';

  @override
  String get autoMessagesPreviewNoTermine =>
      'No matching events in the last 60 days.';

  @override
  String get autoMessagesPreviewNotRecorded =>
      'Skipped: attendance was not taken';

  @override
  String autoMessagesPreviewWould(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people would have got the message',
      one: '$count person would have got the message',
      zero: 'Nobody would have got the message',
    );
    return '$_temp0';
  }

  @override
  String get autoMessagesReasonFamily => 'Family';

  @override
  String get autoMessagesReasonForgot => 'Forgot to cancel';

  @override
  String get autoMessagesReasonOther => 'Other';

  @override
  String get autoMessagesReasonSick => 'Sick';

  @override
  String get autoMessagesReasonWork => 'Work / school';

  @override
  String get autoMessagesReject => 'Reject';

  @override
  String get autoMessagesResetToTemplate => 'Reset to template';

  @override
  String get autoMessagesRespAddReason => 'Add reason';

  @override
  String get autoMessagesRespAlreadyDecided =>
      'Your reply has already been handled';

  @override
  String get autoMessagesRespChange => 'Change reply';

  @override
  String get autoMessagesRespDone => 'Thanks! Your reply was sent.';

  @override
  String get autoMessagesRespDoneInstant => 'Thanks! You are now excused.';

  @override
  String get autoMessagesRespExpired =>
      'Replies are no longer possible for this event';

  @override
  String get autoMessagesRespFailed => 'The reply could not be sent';

  @override
  String get autoMessagesRespHadReason => 'I had a reason';

  @override
  String get autoMessagesRespHint =>
      'The people in charge see your reason as a note on the event.';

  @override
  String get autoMessagesRespReason => 'Reason';

  @override
  String get autoMessagesRespSend => 'Send';

  @override
  String get autoMessagesRespStateAccepted => 'Accepted';

  @override
  String get autoMessagesRespStatePending => 'Being checked';

  @override
  String get autoMessagesRespStateRejected => 'Not accepted';

  @override
  String get autoMessagesRespText => 'Details (optional)';

  @override
  String get autoMessagesRespTitle => 'Reply';

  @override
  String get autoMessagesRespWasThere => 'I was there';

  @override
  String get autoMessagesRespWasThereHint =>
      'The people in charge get a notice and can correct the attendance.';

  @override
  String get autoMessagesRespWasThereShort =>
      '“I was there” is sent as a notice to the people in charge.';

  @override
  String get autoMessagesResponses => 'Add reason';

  @override
  String autoMessagesResponsesHint(Object days) {
    return 'Replies are possible up to $days days after the event. “I was there” is always checked first.';
  }

  @override
  String get autoMessagesRule => 'Rule';

  @override
  String get autoMessagesRules => 'Rules';

  @override
  String get autoMessagesSafety =>
      'Messages are only sent when attendance was taken for the event. People who cancelled, paused or left never get a message.';

  @override
  String get autoMessagesSampleFirstName => 'Lena';

  @override
  String get autoMessagesSampleName => 'Lena Sample';

  @override
  String get autoMessagesSampleTermin => 'Rehearsal';

  @override
  String get autoMessagesSaveFailed => 'Saving failed';

  @override
  String get autoMessagesSaved => 'Rule saved';

  @override
  String get autoMessagesSetPresent => 'Mark present';

  @override
  String get autoMessagesShowPreview => 'Preview with the last events';

  @override
  String get autoMessagesStartFromTemplate => 'Start from a template';

  @override
  String get autoMessagesStatus0 => 'No reply';

  @override
  String get autoMessagesStatus1 => 'Present';

  @override
  String get autoMessagesStatus2 => 'Excused';

  @override
  String get autoMessagesStatus3 => 'Late';

  @override
  String get autoMessagesStatus4 => 'Unexcused';

  @override
  String get autoMessagesStatus5 => 'Late, excused';

  @override
  String get autoMessagesSuspend => 'Skip this time';

  @override
  String get autoMessagesTemplate => 'Template';

  @override
  String get autoMessagesTemplateHint =>
      'The template exists in several languages. Every member gets it in their app language.';

  @override
  String get autoMessagesTitle => 'Automatic messages';

  @override
  String autoMessagesTplAbsentBody(
    Object vorname,
    Object termin,
    Object datum,
    Object instanz,
  ) {
    return 'Hi $vorname,\n\nyou were not at $termin on $datum and had not cancelled.\n\nIs everything alright? If you had a reason, feel free to add it in the app.\n\nPlease cancel in advance next time so we can plan better.\nYour team at $instanz';
  }

  @override
  String autoMessagesTplAbsentTitle(Object vorname) {
    return 'We missed you, $vorname';
  }

  @override
  String get autoMessagesTplHintAbsent =>
      'After every event where someone is absent without excuse';

  @override
  String get autoMessagesTplHintLate =>
      'When someone arrives late without letting you know';

  @override
  String get autoMessagesTplHintNoAnswer =>
      'When someone has not replied by the end of the event';

  @override
  String get autoMessagesTplHintStreak => 'Only from the 2nd absence in a row';

  @override
  String autoMessagesTplLateBody(
    Object vorname,
    Object termin,
    Object datum,
    Object instanz,
  ) {
    return 'Hi $vorname,\n\nyou arrived late at $termin on $datum without letting us know.\n\nIf you had a reason, feel free to add it in the app. Please tell us in advance next time.\nYour team at $instanz';
  }

  @override
  String autoMessagesTplLateTitle(Object vorname) {
    return 'You were late, $vorname';
  }

  @override
  String get autoMessagesTplNameAbsent => 'Absent without excuse';

  @override
  String get autoMessagesTplNameLate => 'Late without notice';

  @override
  String get autoMessagesTplNameNoAnswer => 'No reply';

  @override
  String get autoMessagesTplNameStreak => 'Missed several times in a row';

  @override
  String autoMessagesTplNoAnswerBody(
    Object vorname,
    Object termin,
    Object datum,
    Object instanz,
  ) {
    return 'Hi $vorname,\n\nwe did not get a reply from you for $termin on $datum.\n\nPlease let us know in the app whether you are coming. If you had a reason, you can add it here.\nYour team at $instanz';
  }

  @override
  String autoMessagesTplNoAnswerTitle(Object termin) {
    return 'No reply for $termin';
  }

  @override
  String autoMessagesTplStreakBody(
    Object vorname,
    Object anzahl,
    Object termin,
    Object datum,
    Object instanz,
  ) {
    return 'Hi $vorname,\n\nyou have now missed $anzahl times in a row without cancelling, most recently $termin on $datum.\n\nIs everything alright? Feel free to get in touch. If you had a reason, add it in the app.\nYour team at $instanz';
  }

  @override
  String autoMessagesTplStreakTitle(Object vorname) {
    return '$vorname, we miss you';
  }

  @override
  String get autoMessagesTrigger0 => 'No reply';

  @override
  String get autoMessagesTrigger3 => 'Late without notice';

  @override
  String get autoMessagesTrigger4 => 'Absent without excuse';

  @override
  String get autoMessagesTriggerHint0 =>
      'Status still “neutral” after the event';

  @override
  String get autoMessagesTriggerHint3 => 'Status “late”, not “late, excused”';

  @override
  String get autoMessagesTriggerHint4 => 'Status “unexcused” after the event';

  @override
  String get autoMessagesTypesAll =>
      'Nothing selected: applies to all event types.';

  @override
  String get autoMessagesTypesSome =>
      'Applies only to the selected event types.';

  @override
  String get autoMessagesUnreachable => 'not reachable';

  @override
  String get autoMessagesUnsuspend => 'Switch back on';

  @override
  String get autoMessagesUseTemplate => 'Template';

  @override
  String get autoMessagesWhen => 'When is it sent?';

  @override
  String get autoMessagesWhichTermine => 'For which events?';

  @override
  String get autoMessagesWhoCanUse =>
      'Admins and people in charge can create and change rules.';

  @override
  String get autoMessagesWhoRead => 'Who read it?';

  @override
  String autoMessagesWriteUnexcusedMenu(Object count) {
    return 'Message the unexcused ($count)';
  }

  @override
  String get bellCurrentInstance => 'Current instance';

  @override
  String get bellDeleteAll => 'Delete all';

  @override
  String get bellDeleteAllHeader => 'Delete all notifications?';

  @override
  String get bellDeleteAllMessage =>
      'All notifications from all instances will be deleted. This action cannot be undone.';

  @override
  String get bellMark => 'Mark';

  @override
  String get bellMarkAllHeader => 'Mark all as read?';

  @override
  String get bellMarkAllMessage =>
      'All notifications from all instances will be marked as read.';

  @override
  String get bellMarkAllRead => 'All read';

  @override
  String get bellNone => 'No notifications';

  @override
  String get bellNoneAvailable => 'No notifications available.';

  @override
  String get bellTitle => 'Notifications';

  @override
  String get brandingFlutterReplaceLogo => 'Replace logo';

  @override
  String get brandingFlutterUploadLogo => 'Upload logo';

  @override
  String get brandingIntro =>
      'Logo and text appear subtly on exported plans and lists (PDF/image). The logo may be at most 2 MB. Branding applies to all instances of the organisation.';

  @override
  String get brandingLogo => 'Logo';

  @override
  String get brandingLogoRemoved => 'Logo removed. Don\'t forget to save.';

  @override
  String get brandingLogoTooBig => 'The logo may be at most 2 MB.';

  @override
  String get brandingLogoUploaded => 'Logo uploaded. Don\'t forget to save.';

  @override
  String get brandingOrgOnly =>
      'Branding is managed at organisation level. This instance is not assigned to an organisation.';

  @override
  String get brandingRemoveLogo => 'Remove logo';

  @override
  String get brandingSaved => 'Branding saved.';

  @override
  String get brandingSaving => 'Saving branding...';

  @override
  String get brandingSelectImage => 'Please select an image file.';

  @override
  String get brandingText => 'Branding text';

  @override
  String get brandingTextPh => 'e.g. association name';

  @override
  String get carplayChooseGroup => 'Choose a group';

  @override
  String get carplayCurrentGroup => 'Current group';

  @override
  String get carplayGroups => 'Groups';

  @override
  String get carplayNext => 'Next event';

  @override
  String get carplayNoNext => 'No upcoming event with recordings';

  @override
  String get carplayNoWorks => 'No pieces with a recording';

  @override
  String get carplaySignIn => 'Sign in to the Attendix app';

  @override
  String get carplayWorks => 'Pieces';

  @override
  String catalogAddCount(String kind, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count voices',
      one: 'Add 1 voice',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count instruments',
      one: 'Add 1 instrument',
    );
    String _temp2 = intl.Intl.selectLogic(kind, {
      'choir': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String get catalogAddPart => 'Add another voice';

  @override
  String get catalogAllFamilies => 'All';

  @override
  String get catalogApply => 'Use selection';

  @override
  String get catalogBrowse => 'Collection';

  @override
  String catalogCustom(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'choir': 'Custom voice',
      'other': 'Custom instrument',
    });
    return '$_temp0';
  }

  @override
  String get catalogEditHint => 'A different name lets you add another voice.';

  @override
  String get catalogEditName => 'Use a custom name';

  @override
  String get catalogExisting => 'Already exists';

  @override
  String get catalogImportFailed =>
      'The selection could not be applied. Please check the list and try again.';

  @override
  String catalogImportSuccess(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries added',
      one: '1 entry added',
      zero: 'All selected entries already exist.',
    );
    return '$_temp0';
  }

  @override
  String get catalogName => 'Name';

  @override
  String catalogNameHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'choir': 'Voice name',
      'other': 'Instrument name',
    });
    return '$_temp0';
  }

  @override
  String get catalogNoResults =>
      'No matching entries. You can add a custom name.';

  @override
  String get catalogOffline =>
      'The collection is available offline. You need a connection to apply it.';

  @override
  String get catalogOptional => 'Optional';

  @override
  String get catalogPreset => 'Preset';

  @override
  String get catalogPresetChangeMessage =>
      'You can add the new preset or replace your selection. Replacing it discards custom names and entries.';

  @override
  String get catalogPresetChangeTitle => 'Change preset?';

  @override
  String get catalogPresetMerge => 'Add to selection';

  @override
  String get catalogPresetReplace => 'Replace';

  @override
  String get catalogRemove => 'Remove selection';

  @override
  String catalogSearch(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'choir': 'Search voices',
      'other': 'Search an instrument or alternative name',
    });
    return '$_temp0';
  }

  @override
  String catalogSearchHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'choir': 'e.g. soprano or alto',
      'other': 'e.g. violin or bass flute',
    });
    return '$_temp0';
  }

  @override
  String get catalogSelected => 'Selected';

  @override
  String catalogSelectedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries selected',
      one: '1 entry selected',
      zero: 'No entries selected',
    );
    return '$_temp0';
  }

  @override
  String get catalogSetupChoose => 'Adjust selection';

  @override
  String catalogSetupCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries selected',
      one: '1 entry selected',
    );
    return '$_temp0';
  }

  @override
  String get catalogSetupDiscard => 'Discard selection';

  @override
  String get catalogSetupFailed =>
      'Ensemble created. The selection could not be applied. You can add it later in management.';

  @override
  String get catalogSetupLater => 'Set up later';

  @override
  String get catalogSetupNone => 'No selection';

  @override
  String get catalogSetupSkipMessage =>
      'The selected instruments or voices will not be created. You can set up the instrumentation later in Manage.';

  @override
  String get catalogSetupSkipTitle => 'Discard selection?';

  @override
  String get catalogSetupTitle => 'Choose instrumentation';

  @override
  String catalogTitle(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'choir': 'Choose voices',
      'other': 'Choose instruments',
    });
    return '$_temp0';
  }

  @override
  String get catalogWithoutPreset => 'Without preset';

  @override
  String get churchOverviewChurches => 'Churches';

  @override
  String get churchOverviewNoChurch => 'No church';

  @override
  String get churchOverviewNoPeople => 'No people';

  @override
  String get churchOverviewTitle => 'Church overview';

  @override
  String get churchOverviewTotal => 'Total';

  @override
  String get churchOverviewUnassigned => 'Unassigned';

  @override
  String get churchOverviewUnknownChurch => 'Unknown church';

  @override
  String get collectionsAdd => 'Add collection';

  @override
  String get collectionsAddFailed => 'The collection could not be created.';

  @override
  String get collectionsAddHint => 'e.g. Warm-up, Strings, In preparation';

  @override
  String get collectionsAddTitle => 'New collection';

  @override
  String collectionsBannerGroups(Object names) {
    return 'Only $names and the leads see this piece.';
  }

  @override
  String get collectionsBannerLeads => 'Only the leads see this piece.';

  @override
  String get collectionsCategory => 'Category';

  @override
  String get collectionsCategoryAll => 'All categories';

  @override
  String collectionsChip(Object name, Object count) {
    return '$name · $count';
  }

  @override
  String get collectionsDelete => 'Delete collection';

  @override
  String collectionsDeleteChoose(Object name) {
    return 'What should happen to the pieces in \"$name\"?';
  }

  @override
  String collectionsDeleteConfirm(Object name) {
    return 'Delete \"$name\"? Its pieces go back to the repertoire.';
  }

  @override
  String collectionsDeleteEmptyConfirm(Object name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get collectionsDeleteFailed => 'The collection could not be deleted.';

  @override
  String get collectionsDeleteImportRunning =>
      'A sheet music import is running. Delete the pieces when it is done.';

  @override
  String collectionsDeleteKeepWorks(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move the $count pieces to the repertoire',
      one: 'Move the piece to the repertoire',
    );
    return '$_temp0';
  }

  @override
  String collectionsDeleteKeepWorksVisible(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Move the $count pieces to the repertoire. Everyone can see them then.',
      one: 'Move the piece to the repertoire. Everyone can see it then.',
    );
    return '$_temp0';
  }

  @override
  String collectionsDeleteWithWorks(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete all $count pieces with their sheet music',
      one: 'Delete the piece with its sheet music',
    );
    return '$_temp0';
  }

  @override
  String get collectionsDeleteWorksConfirm => 'Delete for good';

  @override
  String collectionsDeleteWorksFailed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces could not be deleted. They stay in the collection.',
      one: '1 piece could not be deleted. It stays in the collection.',
    );
    return '$_temp0';
  }

  @override
  String collectionsDeleteWorksMessage(Object name) {
    return 'The pieces in \"$name\" are deleted with all sheet music and files, then the collection. This cannot be undone.';
  }

  @override
  String collectionsDeleteWorksTitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count pieces for good?',
      one: 'Delete 1 piece for good?',
    );
    return '$_temp0';
  }

  @override
  String collectionsDeletedWorks(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Collection and $count pieces deleted',
      one: 'Collection and 1 piece deleted',
    );
    return '$_temp0';
  }

  @override
  String collectionsDeletingWorks(Object done, Object total) {
    return 'Deleting … $done of $total';
  }

  @override
  String get collectionsEditHint => 'Changes are saved right away.';

  @override
  String get collectionsEditTitle => 'Edit collection';

  @override
  String get collectionsEmpty =>
      'No own collections yet. Add for example \"Warm-up\" or \"In preparation\".';

  @override
  String collectionsEmptyIn(Object name) {
    return 'There is no piece in \"$name\" yet.';
  }

  @override
  String collectionsGroupsNone(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Pick at least one $_temp0. Until then only the leads see it.';
  }

  @override
  String collectionsIntoRepertoire(Object number) {
    return 'Add to repertoire (no. $number)';
  }

  @override
  String get collectionsIntro =>
      'Every piece lives in exactly one collection. The repertoire is always there.';

  @override
  String get collectionsLeadsSeeAll => 'Leads see every collection.';

  @override
  String get collectionsManage => 'Manage collections';

  @override
  String get collectionsMove => 'Move to collection';

  @override
  String collectionsMoveDone(Object name) {
    return 'Moved to \"$name\"';
  }

  @override
  String collectionsMoveDoneNumber(Object name, Object number) {
    return 'Moved to \"$name\" as no. $number';
  }

  @override
  String get collectionsMoveFailed => 'The piece could not be moved.';

  @override
  String get collectionsMoveHint =>
      'A piece always lives in exactly one collection.';

  @override
  String collectionsMoveNext(Object number) {
    return 'next no. $number';
  }

  @override
  String get collectionsName => 'Name';

  @override
  String get collectionsNameEmpty => 'Without a name the name is not saved.';

  @override
  String get collectionsNotFound => 'This collection no longer exists.';

  @override
  String get collectionsNotPlannable => 'not plannable';

  @override
  String get collectionsOnlyLeads => 'leads only';

  @override
  String get collectionsOrderFailed => 'The order could not be saved.';

  @override
  String get collectionsOrderSaved => 'Order saved';

  @override
  String get collectionsPlannable => 'Plannable in the event programme';

  @override
  String get collectionsPlannableHint =>
      'Its pieces can be planned into events and run sheets and then show under \"Up next\".';

  @override
  String get collectionsPrefix => 'Numbers with';

  @override
  String get collectionsPrefixHint =>
      'Prefix before the number, e.g. E for E1, E2 … A change also applies to the pieces already in the collection.';

  @override
  String get collectionsPrefixNone =>
      'Without a prefix the collection shares its numbers with the repertoire.';

  @override
  String collectionsPrefixTaken(Object prefix, Object number) {
    return 'With \"$prefix\" numbers would be taken twice ($number). Pick another prefix.';
  }

  @override
  String collectionsPrefixTakenShort(Object prefix) {
    return 'With \"$prefix\" numbers would be taken twice. Pick another prefix.';
  }

  @override
  String get collectionsPublicLink => 'In the public piece link';

  @override
  String get collectionsPublicLinkHint =>
      'Only applies when everyone sees the collection.';

  @override
  String get collectionsRepertoire => 'Repertoire';

  @override
  String get collectionsRepertoireHint => 'Default, everyone sees it';

  @override
  String get collectionsRow => 'Collection';

  @override
  String get collectionsSaveFailed => 'The change could not be saved.';

  @override
  String get collectionsSearchAll => 'Search all collections';

  @override
  String get collectionsTitle => 'Collections';

  @override
  String get collectionsVisAll => 'Everyone';

  @override
  String collectionsVisGroups(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'Certain $_temp0';
  }

  @override
  String get collectionsVisLeads => 'Leads only';

  @override
  String get collectionsWhoSees => 'Who sees this collection';

  @override
  String collectionsWorks(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces',
      one: '1 piece',
      zero: 'No piece',
    );
    return '$_temp0';
  }

  @override
  String get commonAll => 'All';

  @override
  String get commonAppleMaps => 'Apple Maps';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonBack => 'Back';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonCannotUndo => 'This action cannot be undone.';

  @override
  String get commonClefC => 'Alto clef';

  @override
  String get commonClefF => 'Bass clef';

  @override
  String get commonClefG => 'Treble clef';

  @override
  String get commonClose => 'Close';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonCreate => 'Create';

  @override
  String commonCreatedAt(Object date) {
    return 'Created on: $date';
  }

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonError => 'Error';

  @override
  String get commonGroupLabelGroup => 'Group';

  @override
  String get commonGroupLabelInstrument => 'Instrument';

  @override
  String get commonGroupLabelVoice => 'Voice';

  @override
  String get commonHistoryArchived => 'Archived';

  @override
  String get commonHistoryGroupChange => 'Change';

  @override
  String get commonHistoryPaused => 'Paused';

  @override
  String get commonHistoryReturned => 'Reactivated';

  @override
  String get commonHistoryUnexcused => 'Unexcused';

  @override
  String get commonIntlLocale => 'en-GB';

  @override
  String get commonLoading => 'Loading …';

  @override
  String get commonNext => 'Next';

  @override
  String get commonNgDate => 'dd/MM/yyyy';

  @override
  String get commonNgDayMonth => 'dd/MM';

  @override
  String get commonNo => 'No';

  @override
  String get commonOk => 'OK';

  @override
  String get commonOpen => 'Open';

  @override
  String get commonOther => 'Other';

  @override
  String get commonOtherPlural => 'Other';

  @override
  String get commonPeople => 'People';

  @override
  String commonPersons(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return '$_temp0';
  }

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonRolesAdmin => 'Admin';

  @override
  String get commonRolesHelper => 'Helper';

  @override
  String get commonRolesMember => 'Member';

  @override
  String get commonRolesParent => 'Parent';

  @override
  String get commonRolesResponsible => 'Person in charge';

  @override
  String get commonRolesViewer => 'Observer';

  @override
  String get commonRolesVoiceLeader => 'Section leader';

  @override
  String get commonRolesVoiceLeaderHelper => 'Section leader & helper';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonStatusAbsent => 'Absent';

  @override
  String get commonStatusAccepted => 'Accepted';

  @override
  String get commonStatusExcused => 'Excused';

  @override
  String get commonStatusLate => 'Present, late';

  @override
  String get commonStatusLateExcused => 'Late, excused';

  @override
  String get commonStatusLateExcusedShort => 'Late, excused';

  @override
  String get commonStatusLateReported => 'Late arrival reported';

  @override
  String get commonStatusLateShort => 'Late';

  @override
  String get commonStatusNeutral => 'Neutral';

  @override
  String get commonStatusPresent => 'Present';

  @override
  String get commonUnknown => 'Unknown';

  @override
  String get commonUnknownError => 'Unknown error';

  @override
  String commonWithout(Object list) {
    return 'Without $list';
  }

  @override
  String get commonYes => 'Yes';

  @override
  String get coreFlutterAccessDenied => 'Access denied';

  @override
  String get coreFlutterDifficultyEasy => 'Easy';

  @override
  String get coreFlutterDifficultyHard => 'Hard';

  @override
  String get coreFlutterDifficultyMedium => 'Medium';

  @override
  String get coreFlutterDifficultyVeryHard => 'Very hard';

  @override
  String coreFlutterErrorWith(Object error) {
    return 'Error: $error';
  }

  @override
  String coreFlutterExportAttendanceHeader(Object name, Object date) {
    return '$name attendance as of $date';
  }

  @override
  String coreFlutterExportEndAt(Object time) {
    return 'End: $time';
  }

  @override
  String get coreFlutterExportOpen => 'Open';

  @override
  String get coreFlutterExportPdfRenderFailed => 'PDF could not be rendered';

  @override
  String coreFlutterExportPlayerListHeader(Object name, Object date) {
    return '$name member list as of $date';
  }

  @override
  String get coreFlutterExportPlayerListSheet => 'Member list';

  @override
  String get coreFlutterExportRate => 'Rate';

  @override
  String get coreFlutterExportRehearsalProgramme => 'Rehearsal programme';

  @override
  String get coreFlutterFeedbackAnonymousHint => 'Your data will not be sent';

  @override
  String get coreFlutterFeedbackQuestionIntro =>
      'Do you have a question or need help?';

  @override
  String get coreFlutterFeedbackQuestionRequired => 'Please enter a question';

  @override
  String get coreFlutterFeedbackRatingIntro => 'How do you like the app?';

  @override
  String get coreFlutterFileBytesUnavailable => 'File bytes not available';

  @override
  String get coreFlutterFilePathUnavailable => 'File path not available';

  @override
  String get coreFlutterHistoryApproved => 'Approved';

  @override
  String get coreFlutterHistoryCopiedFrom => 'Copied from';

  @override
  String get coreFlutterHistoryCopiedTo => 'Copied to';

  @override
  String get coreFlutterHistoryCritical => 'Marked critical';

  @override
  String get coreFlutterHistoryDeclined => 'Declined';

  @override
  String get coreFlutterHistoryInstrumentChange => 'Instrument change';

  @override
  String get coreFlutterHistoryReturned => 'Returned';

  @override
  String get coreFlutterHistoryTransferredFrom => 'Transferred from';

  @override
  String get coreFlutterHistoryTransferredTo => 'Transferred to';

  @override
  String get coreFlutterHistoryUnpaused => 'Pause ended';

  @override
  String get coreFlutterHoliday => 'Public holiday';

  @override
  String coreFlutterImportBirthdayUnreadable(Object value) {
    return 'Birth date \"$value\" could not be read';
  }

  @override
  String coreFlutterImportCategoryNotFound(Object name) {
    return 'Category \"$name\" not found';
  }

  @override
  String coreFlutterImportDifficultyInvalid(Object value) {
    return 'Difficulty \"$value\" must be 1, 2 or 3';
  }

  @override
  String get coreFlutterImportDuplicateEmailInFile =>
      'Duplicate email in the file';

  @override
  String get coreFlutterImportDuplicateNumberInFile =>
      'Duplicate number in the file';

  @override
  String get coreFlutterImportEmailExists =>
      'Email already exists in this instance';

  @override
  String coreFlutterImportEmailInvalid(Object email) {
    return 'Email \"$email\" looks invalid';
  }

  @override
  String coreFlutterImportJoinedUnreadable(Object value) {
    return 'Join date \"$value\" could not be read';
  }

  @override
  String coreFlutterImportLinkInvalid(Object link) {
    return 'Link \"$link\" looks invalid';
  }

  @override
  String get coreFlutterImportNameRequired =>
      'First and last name are required';

  @override
  String get coreFlutterImportNumberRequired =>
      'Number is required and must be a number';

  @override
  String get coreFlutterImportSongNameRequired => 'Name is required';

  @override
  String get coreFlutterImportSongNumberExists =>
      'Song number already exists in this instance';

  @override
  String get coreFlutterInvalidCopyCount => 'Invalid number of copies';

  @override
  String get coreFlutterLoadFailed => 'Error loading';

  @override
  String get coreFlutterNewVersionAvailable => 'New version available';

  @override
  String get coreFlutterNoBranding => 'No branding';

  @override
  String get coreFlutterNoConnection => 'No internet connection';

  @override
  String get coreFlutterNoCopiesSelected => 'No copies selected for printing';

  @override
  String get coreFlutterNoEmailAddress => 'No email address available';

  @override
  String get coreFlutterNoFilesDownloaded => 'No files could be downloaded';

  @override
  String get coreFlutterNoFilesToDownload => 'No files to download';

  @override
  String get coreFlutterNoInstanceSelected => 'No instance selected';

  @override
  String get coreFlutterNoResponse => 'No response received';

  @override
  String coreFlutterNoResultsFor(Object query) {
    return 'No results for \"$query\"';
  }

  @override
  String get coreFlutterNoTenantSelected => 'No tenant selected';

  @override
  String get coreFlutterNoVersionHistory => 'No version history available';

  @override
  String get coreFlutterNotLoggedIn => 'Not logged in';

  @override
  String get coreFlutterNotSignedIn => 'Not signed in';

  @override
  String get coreFlutterOfflineQueueSaveFailed =>
      'The change could not be saved offline';

  @override
  String get coreFlutterOpenExternally => 'Open externally';

  @override
  String get coreFlutterPausedLower => 'paused';

  @override
  String coreFlutterPausedUntil(Object date) {
    return 'until $date';
  }

  @override
  String coreFlutterPdfLoadFailed(Object status) {
    return 'PDF could not be loaded (HTTP $status)';
  }

  @override
  String get coreFlutterPersonHasNoId => 'Person has no ID';

  @override
  String coreFlutterPlanDayN(Object day) {
    return 'Day $day';
  }

  @override
  String coreFlutterPlanStartsInHours(Object hours) {
    return 'starts in $hours h';
  }

  @override
  String coreFlutterPlanStartsInHoursMin(Object hours, Object min) {
    return 'starts in $hours h $min min';
  }

  @override
  String coreFlutterPlanStartsInMin(Object min) {
    return 'starts in $min min';
  }

  @override
  String get coreFlutterPlanStartsSoon => 'starts soon';

  @override
  String get coreFlutterRegistration => 'Registration';

  @override
  String get coreFlutterRepoAccountCreateFailed =>
      'The account could not be created.';

  @override
  String get coreFlutterRepoAlreadyAdmin => 'This person is already an admin.';

  @override
  String get coreFlutterRepoCategoryCreateFailed =>
      'Category could not be created';

  @override
  String coreFlutterRepoCategoryNotFound(Object id) {
    return 'Group category with ID $id not found';
  }

  @override
  String coreFlutterRepoChangeRoleFailed(Object error) {
    return 'Error changing the role: $error';
  }

  @override
  String get coreFlutterRepoEventExistsOnDate =>
      'An event already exists on this date';

  @override
  String get coreFlutterRepoEventNotInTenant =>
      'Event does not belong to the current instance';

  @override
  String get coreFlutterRepoForeignTenantDenied =>
      'Access to another instance denied';

  @override
  String get coreFlutterRepoGroupCreateFailed => 'Group could not be created';

  @override
  String coreFlutterRepoGroupHasPlayers(Object count) {
    return 'Group cannot be deleted: $count members are still assigned';
  }

  @override
  String coreFlutterRepoGroupNotFound(Object id) {
    return 'Group with ID $id not found';
  }

  @override
  String get coreFlutterRepoMeetingExistsOnDate =>
      'A meeting already exists on this date';

  @override
  String get coreFlutterRepoNoPermissionInTenant =>
      'No permission in this instance';

  @override
  String get coreFlutterRepoNoValidPersons => 'No valid persons';

  @override
  String get coreFlutterRepoPersonsNotInTenant =>
      'Persons do not belong to the current instance';

  @override
  String get coreFlutterRepoRootNotDeletable => 'Root cannot be deleted.';

  @override
  String get coreFlutterRepoSongNotFoundOrDenied =>
      'Song not found or access denied';

  @override
  String get coreFlutterRepoTenantNotLinked => 'Instance is not linked';

  @override
  String coreFlutterRepoTypeInUse(Object count) {
    return 'Type cannot be deleted: used by $count attendance(s)';
  }

  @override
  String coreFlutterRepoUnlinkAccountFailed(Object error) {
    return 'Error removing the account link: $error';
  }

  @override
  String get coreFlutterRolePermissionWithoutId => 'Role permission without ID';

  @override
  String get coreFlutterRouterGoHome => 'Go home';

  @override
  String get coreFlutterRouterInvalidAttendanceId => 'Invalid attendance ID';

  @override
  String get coreFlutterRouterInvalidPersonId => 'Invalid person ID';

  @override
  String get coreFlutterRouterInvalidTenantId => 'Invalid instance ID';

  @override
  String coreFlutterRouterPageNotFound(Object path) {
    return 'Page not found: $path';
  }

  @override
  String get coreFlutterRuleOverall => 'overall';

  @override
  String get coreFlutterRuleSinceSeasonStart => 'since season start';

  @override
  String get coreFlutterSchoolHolidays => 'School holidays';

  @override
  String get coreFlutterSearchHint => 'Search...';

  @override
  String get coreFlutterSheetMusic => 'Sheet music';

  @override
  String coreFlutterShiftFreeRange(Object start, Object end) {
    return 'Off ($start - $end)';
  }

  @override
  String coreFlutterShiftWorkRange(Object start, Object end, Object hours) {
    return 'Work ($start - $end, ${hours}h)';
  }

  @override
  String get coreFlutterSongFiles => 'Song files';

  @override
  String get coreFlutterSongNotFound => 'Song not found or already deleted';

  @override
  String get coreFlutterUpdate => 'Update';

  @override
  String get coreFlutterVoices => 'Voices';

  @override
  String get coreFlutterXlsUnsupported =>
      'The old Excel format (.xls) is not supported. Please save as .xlsx or .csv.';

  @override
  String get coreFlutterZipFailed => 'ZIP could not be created';

  @override
  String get dashSettingsCards => 'Cards';

  @override
  String get dashSettingsFlutterReorder => 'Change order';

  @override
  String dashSettingsFlutterSaveFailed(Object error) {
    return 'Error while saving: $error';
  }

  @override
  String get dashSettingsReorderHint =>
      'Tap the icon at the top right to change the order by drag & drop.';

  @override
  String get dashSettingsReset => 'Reset';

  @override
  String get dashSettingsShowTab => 'Show dashboard tab';

  @override
  String get dashSettingsTab => 'Tab';

  @override
  String get dateDialogChangeDate => 'Change date';

  @override
  String get dateDialogChangeFailed => 'The date could not be changed';

  @override
  String get dateDialogCreateFailed => 'The event could not be created';

  @override
  String dateDialogCreated(Object date) {
    return 'Event created on $date';
  }

  @override
  String get dateDialogFromToday => 'Please choose a date from today on';

  @override
  String get dateDialogKeep => 'Keep';

  @override
  String get dateDialogLoadFailed => 'The event could not be loaded';

  @override
  String get dateDialogMoveTo => 'Which day should the event be moved to?';

  @override
  String dateDialogMoved(Object date) {
    return 'Event moved to $date';
  }

  @override
  String get dateDialogNoProtocolType =>
      'No event type with minutes & agenda available';

  @override
  String get dateDialogReset => 'Reset';

  @override
  String get dateDialogResetStatus => 'Reset status?';

  @override
  String dateDialogResetStatusMessage(Object status) {
    return 'Not everyone is set to “$status”. Should everyone be reset to the default status with the move? Absences on the new day will be entered again afterwards.';
  }

  @override
  String get dateDialogWhichDay => 'On which day does the event take place?';

  @override
  String get dateDialogWhichType => 'Which event type?';

  @override
  String get dbAccountDisabled =>
      'Your account has been deactivated. Please contact the administrator of your instance.';

  @override
  String get dbAddDefaultTypesFailed => 'Could not add the default event types';

  @override
  String get dbAddParentFailed => 'Could not add the parent.';

  @override
  String get dbAddViewerFailed => 'Could not add the observer.';

  @override
  String get dbChooseInstanceHeader => 'Choose instance';

  @override
  String get dbChooseInstanceMessage =>
      'Please choose the instance you want to open:';

  @override
  String get dbCodeExpired => 'The code has expired. Please request a new one.';

  @override
  String get dbCodeInvalid => 'The code is invalid. Please check your input.';

  @override
  String get dbCodeSendFailed =>
      'The code could not be sent. Please try again.';

  @override
  String get dbCodeSent => 'We have sent you a code by email.';

  @override
  String get dbCreateAccountFailed => 'Could not create the account';

  @override
  String dbCreateAccountFailedWith(Object error) {
    return 'Could not create the account: $error';
  }

  @override
  String get dbCreateInstanceFailed =>
      'Could not create the instance, please try again later.';

  @override
  String get dbCreateUserFailed =>
      'Could not create the user, please try again later.';

  @override
  String get dbDeleteAccountFailed => 'Could not delete the account';

  @override
  String get dbDeleteInstanceFailed =>
      'Could not delete the instance, please try again later.';

  @override
  String get dbDeleteParentFailed => 'Could not delete the parent';

  @override
  String get dbDeleteViewerFailed => 'Could not delete the observer';

  @override
  String get dbDemoRestricted => 'This feature is not available in demo mode.';

  @override
  String get dbEmailExists =>
      'Your email address already exists. Please sign in.';

  @override
  String get dbEnterCorrectData => 'Please enter the correct details!';

  @override
  String get dbFavoriteFailed =>
      'Could not set the favourite, please try again later.';

  @override
  String get dbInstanceCreated => 'Instance created successfully!';

  @override
  String get dbInstanceDeleted => 'Instance deleted successfully!';

  @override
  String get dbInvalidEmail => 'Invalid email address';

  @override
  String get dbInvalidPassword => 'Invalid password';

  @override
  String get dbLoadAttendanceTypeFailed => 'Could not load the event type';

  @override
  String get dbLoadChildrenFailed => 'Could not load the children';

  @override
  String get dbLoadGroupMembersFailed => 'Could not load the group members';

  @override
  String get dbLoadPeopleFailed => 'Could not load the people';

  @override
  String get dbLoadRoleFailed => 'Could not load the role';

  @override
  String get dbLoadTenantsFailed => 'Could not load instances';

  @override
  String get dbLoadTenantsFailed2 => 'Could not load the instances';

  @override
  String get dbLoadUserFailed => 'Could not load the user';

  @override
  String get dbLoginFailed => 'Sign-in failed';

  @override
  String get dbMainGroupNotFound => 'Main group not found';

  @override
  String get dbNoAccount =>
      'No account found with this email address. Please sign up first.';

  @override
  String get dbNoPersonFound => 'No person found';

  @override
  String get dbNotifyUserFailed => 'Could not notify the user';

  @override
  String get dbOtpUnavailable =>
      'Signing in with a code is currently not possible.';

  @override
  String get dbPasswordChangeFailed =>
      'The password could not be changed. Please try again.';

  @override
  String get dbPasswordSameAsOld =>
      'The new password must not be the same as the old one.';

  @override
  String get dbPasswordTooWeak =>
      'The password is too weak. Please choose a stronger password.';

  @override
  String get dbPasswordUpdated => 'Password updated successfully';

  @override
  String get dbPauseOtherFailed => 'Could not pause in the other instance';

  @override
  String dbPersonExistsWithEmail(Object email) {
    return 'A person with the email address \"$email\" already exists in the target instance.';
  }

  @override
  String dbPersonExistsWithName(Object name) {
    return 'A person named \"$name\" already exists in the target instance.';
  }

  @override
  String get dbRegisterFailed => 'Sign-up failed';

  @override
  String get dbRemoveAuthEmailFailed =>
      'Could not remove the email from authentication';

  @override
  String get dbRemoveFromTenantFailed =>
      'Could not remove the account from the instance';

  @override
  String get dbResetPasswordFailed =>
      'Could not reset the password. Please try again later';

  @override
  String get dbResetPasswordSent =>
      'An email with further instructions has been sent to you';

  @override
  String get dbRoleParent => 'Parent';

  @override
  String get dbRoleViewer => 'Observer';

  @override
  String get dbSessionExpired =>
      'Your session has expired. Please request the reset link again.';

  @override
  String get dbTooManyAttempts => 'Too many attempts. Please try again later.';

  @override
  String get dbTooManyAttemptsWait =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get dbTooManyLogins =>
      'Too many sign-in attempts. Please try again later.';

  @override
  String get dbTooManyRequests =>
      'Too many requests. Please wait a moment and try again.';

  @override
  String get dbUpdateChurchFailed => 'Could not update the church assignment';

  @override
  String get dbUpdatePlayerFailed => 'Could not update the person';

  @override
  String get dbUpdateProfileFailed => 'Could not update the profile';

  @override
  String get dbUpdateRoleFailed => 'Could not update the user role';

  @override
  String get dbUpdateSongHistoryFailed => 'Could not update the song history';

  @override
  String get dbUpdateUserFailed => 'Could not update the user';

  @override
  String get dbUpdateUserFailed2 => 'Could not update the user';

  @override
  String dbUserAlreadyInInstanceAs(Object name, Object role) {
    return 'The user is already in this instance: $name ($role)';
  }

  @override
  String get dbUserAlreadyInTenant => 'The user is already in this instance';

  @override
  String dbUserAlreadyInTenantAs(Object name, Object role) {
    return 'The user is already in this instance: $name ($role)';
  }

  @override
  String get dbWeakPasswordRequirements =>
      'The password does not meet the security requirements.';

  @override
  String get dbWrongCredentials =>
      'Wrong email or password. If you have not set a password, use the sign-in code by email.';

  @override
  String get defaultsShowAllInfoText => 'You are not part of this event.';

  @override
  String get defaultsTypesMeeting => 'Meeting';

  @override
  String get defaultsTypesPerformance => 'Performance';

  @override
  String get defaultsTypesRehearsal => 'Rehearsal';

  @override
  String get defaultsTypesRehearsalPlan => 'Rehearsal plan';

  @override
  String get deleteAccountAccess => 'Your access to the app';

  @override
  String get deleteAccountAttendance => 'All your attendance data';

  @override
  String get deleteAccountCannotUndo =>
      'This action <strong>cannot be undone</strong>.';

  @override
  String get deleteAccountCode => 'Confirmation code';

  @override
  String get deleteAccountCodePlaceholder => 'Enter code';

  @override
  String get deleteAccountConfirm => 'Really delete account?';

  @override
  String get deleteAccountConfirmMessage =>
      'Your account and all related data will be removed permanently. This action cannot be undone.';

  @override
  String get deleteAccountDeleteFinal => 'Delete permanently';

  @override
  String get deleteAccountDeleteForever => 'Delete account permanently';

  @override
  String get deleteAccountDeleted => 'Your account was deleted.';

  @override
  String get deleteAccountDeleting => 'Deleting account...';

  @override
  String get deleteAccountEnterCode =>
      'Please enter the following code to confirm:';

  @override
  String deleteAccountFailed(Object error) {
    return 'Deletion failed: $error';
  }

  @override
  String get deleteAccountIntro =>
      'If you delete your account, <strong>all</strong> your data will be removed permanently:';

  @override
  String get deleteAccountMemberships =>
      'All your memberships in every instance';

  @override
  String get deleteAccountProfile => 'Your profile and photo';

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccountWarning => 'Warning';

  @override
  String get dutyAddRule => 'Add rule';

  @override
  String get dutyAllAssigned =>
      'Everyone in the group of people is already assigned.';

  @override
  String get dutyAllTypes => 'all event types';

  @override
  String get dutyAllTypesHint =>
      'Without a selection the rule applies to all event types.';

  @override
  String get dutyAlsoPlanned => 'Planned events too?';

  @override
  String get dutyAlsoPlannedButton => 'Planned too';

  @override
  String dutyAlsoPlannedOther(num count, Object preview, Object name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count planned events match',
      one: '$count planned event matches',
    );
    return '$_temp0 this rule ($preview). Should $name be marked as excused there? Events with their own answer or an assignment stay unchanged.';
  }

  @override
  String dutyAlsoPlannedSelf(num count, Object preview) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count planned events match',
      one: '$count planned event matches',
    );
    return '$_temp0 this rule ($preview). Should you be marked as excused there? Events with your own answer or an assignment stay unchanged.';
  }

  @override
  String get dutyAssignHint =>
      'Sorted by number of duties. Assigned people get a push notification right away and have to confirm.';

  @override
  String dutyAssignName(Object name) {
    return 'Assign $name';
  }

  @override
  String dutyAssignPeople(Object count) {
    return 'Assign $count people';
  }

  @override
  String dutyAssignedToast(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count duties assigned',
      one: '$count duty assigned',
    );
    return '$_temp0. Everyone gets a push notification.';
  }

  @override
  String get dutyAssigning => 'Assigning…';

  @override
  String get dutyCalculate => 'Calculate suggestion';

  @override
  String get dutyChildrenHourPlaceholder => 'e.g. children\'s hour';

  @override
  String get dutyChoosePerson => 'Choose person';

  @override
  String get dutyChooseTypeMin => 'Please choose at least one event type';

  @override
  String get dutyChooseWeekday => 'Please choose at least one weekday';

  @override
  String get dutyDeclinedToast => 'Declined, the team will be notified.';

  @override
  String get dutyDeleteRule => 'Delete rule';

  @override
  String get dutyDeleteRuleConfirm => 'Delete rule?';

  @override
  String get dutyDeleteRuleMessage => 'Absences already entered remain.';

  @override
  String get dutyDistributeHint =>
      'Only open places are filled, existing assignments stay. People who declined or are regularly unavailable are not assigned. Whoever has had the fewest duties so far goes first.';

  @override
  String get dutyDistributing => 'Distributing duties…';

  @override
  String dutyDutiesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count duties',
      one: '$count duty',
    );
    return '$_temp0';
  }

  @override
  String get dutyDutiesPerPerson => 'Duties per person in the period';

  @override
  String get dutyDuty => 'Duty';

  @override
  String get dutyEventTypes => 'Event types';

  @override
  String dutyEventsAdjusted(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events adjusted',
      one: '$count event adjusted',
    );
    return '$_temp0';
  }

  @override
  String get dutyFlutterAllFilled => 'all filled';

  @override
  String get dutyFlutterDeclineFailed => 'Error while declining';

  @override
  String get dutyFlutterDeleteFailed => 'Error while deleting';

  @override
  String dutyFlutterErrorWith(Object error) {
    return 'Error: $error';
  }

  @override
  String dutyFlutterNameRequested(Object name) {
    return '$name (requested)';
  }

  @override
  String get dutyFlutterNobodyAssigned => 'nobody assigned yet';

  @override
  String get dutyFlutterNothingToDistribute => 'Nothing to distribute';

  @override
  String dutyFlutterPlannedNew(Object count) {
    return '(+$count new)';
  }

  @override
  String dutyFlutterSaveAssignments(Object count) {
    return 'Save $count assignments';
  }

  @override
  String dutyFlutterTimeOClock(Object time) {
    return '$time';
  }

  @override
  String dutyFlutterUnassignMessage(Object name) {
    return '$name will then no longer be assigned.';
  }

  @override
  String get dutyForWhichTypes => 'For which event types?';

  @override
  String get dutyFrom => 'From';

  @override
  String get dutyGreyHint => 'Grey = already assigned, stays unchanged.';

  @override
  String dutyInMonth(Object month) {
    return ' in $month';
  }

  @override
  String get dutyMaxPerPerson => 'At most per person';

  @override
  String get dutyMyRequestsTitle => 'Your duties: please confirm';

  @override
  String get dutyNoDutyEvents =>
      'There are no events with duty mode in this period.';

  @override
  String get dutyNoRuleOther =>
      'No rule yet. Enter the weekdays this person generally can\'t make, e.g. Wednesdays because of children\'s hour.';

  @override
  String get dutyNoRuleSelf =>
      'No rule yet. Enter the weekdays you generally can\'t make, e.g. Wednesdays because of children\'s hour.';

  @override
  String get dutyNobody => 'Nobody (leave place open)';

  @override
  String get dutyNobodyElse => 'Nobody else is available for this event';

  @override
  String get dutyNotTwiceSameDay => 'Not twice on the same day';

  @override
  String get dutyOnlyNew => 'Only new events';

  @override
  String get dutyOpen => 'open';

  @override
  String get dutyOverbooked =>
      'You chose more people than there are free places. The duty will be overstaffed.';

  @override
  String get dutyPeriod => 'Period';

  @override
  String dutyPlacesFree(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places free',
      one: '$count place free',
    );
    return '$_temp0';
  }

  @override
  String dutyPlannedSummary(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count assignments',
      one: '$count assignment',
    );
    return '$_temp0 planned.';
  }

  @override
  String dutyPlannedSummaryMissing(num count, num missing) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count assignments',
      one: '$count assignment',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing places stay',
      one: '$missing place stays',
    );
    return '$_temp0 planned, $_temp1 open.';
  }

  @override
  String get dutyReasonOptional => 'Reason (optional)';

  @override
  String get dutyRedistribute => 'Redistribute';

  @override
  String get dutyRuleHint =>
      'New events on these days are automatically marked as excused. You won\'t be assigned to duties then.';

  @override
  String get dutyRules => 'Rules';

  @override
  String get dutySameDay => '· already on duty that day';

  @override
  String get dutySaved => 'Saved';

  @override
  String dutySwap(Object name) {
    return 'Swap $name';
  }

  @override
  String get dutyTapToSwap => 'Tap a name to swap.';

  @override
  String get dutyTo => 'To';

  @override
  String get dutyUnlimited => 'no end date';

  @override
  String dutyUntil(Object date) {
    return 'until $date';
  }

  @override
  String get dutyValidUntil => 'Valid until (optional)';

  @override
  String get dutyWeekdays => 'Weekdays';

  @override
  String get editorAgendaDesc => 'Insert agenda item';

  @override
  String get editorBold => 'Bold';

  @override
  String get editorBulletDesc => 'Unordered list';

  @override
  String get editorBulletList => 'Bulleted list';

  @override
  String get editorFormatting => 'Formatting';

  @override
  String get editorH1 => 'Heading 1';

  @override
  String get editorH1Desc => 'Large heading';

  @override
  String get editorH2 => 'Heading 2';

  @override
  String get editorH2Desc => 'Medium heading';

  @override
  String get editorHeading => 'Heading';

  @override
  String get editorItalic => 'Italic';

  @override
  String get editorLink => 'Link';

  @override
  String get editorLinkText => 'Display text (optional)';

  @override
  String get editorMessagePlaceholder => 'Write a message …';

  @override
  String get editorNewTask => '/aufgabe – New task';

  @override
  String get editorNewTaskDesc => 'Create and link a task';

  @override
  String get editorNotesPlaceholder => 'Tap here to write notes …';

  @override
  String get editorOrderedDesc => 'Ordered list';

  @override
  String get editorOrderedList => 'Numbered list';

  @override
  String get editorStrike => 'Strikethrough';

  @override
  String get editorUnderline => 'Underline';

  @override
  String get editorUndo => 'Undo';

  @override
  String get ensembleGuideBack => 'Back';

  @override
  String get ensembleGuideChange => 'Change';

  @override
  String ensembleGuideCreate(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Create orchestra',
      'choir': 'Create choir',
      'other': 'Create group',
    });
    return '$_temp0';
  }

  @override
  String get ensembleGuideCustom => 'Choose your own';

  @override
  String get ensembleGuideInstrumentsHint =>
      'Choose a matching preset and adjust it for your ensemble. You can also set up the instrumentation later.';

  @override
  String get ensembleGuideLeadership => 'Leadership group';

  @override
  String get ensembleGuideLeadershipDefault => 'Leadership';

  @override
  String get ensembleGuideLeadershipEdit => 'Name the leadership group';

  @override
  String get ensembleGuideNameHint =>
      'We suggest an abbreviation from the name. You can change it.';

  @override
  String get ensembleGuideNext => 'Next';

  @override
  String get ensembleGuideOtherGroup => 'Other group';

  @override
  String ensembleGuideProgress(Object current, Object total) {
    return 'Step $current of $total';
  }

  @override
  String get ensembleGuideQuestionInstruments =>
      'Which instrumentation would you like to start with?';

  @override
  String ensembleGuideQuestionName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'What is your orchestra called?',
      'choir': 'What is your choir called?',
      'other': 'What is your group called?',
    });
    return '$_temp0';
  }

  @override
  String get ensembleGuideQuestionType =>
      'What kind of group would you like to create?';

  @override
  String get ensembleGuideSummary => 'Ready to create';

  @override
  String get excuseCustomOption => 'Other reason (text)';

  @override
  String get excuseLate => 'Late arrival';

  @override
  String get excuseMinChars => 'Enter at least 5 characters...';

  @override
  String get excuseReason => 'Reason';

  @override
  String get excuseSignOut => 'Absence';

  @override
  String get exportAddExtraField => 'Add extra field';

  @override
  String get exportAddField => 'Add field';

  @override
  String get exportAsc => 'Ascending (A–Z)';

  @override
  String get exportAttendance => 'Attendance';

  @override
  String exportAttendanceFile(Object name, Object date) {
    return '${name}_${date}_Attendance.xlsx';
  }

  @override
  String exportAttendanceFileAsOf(Object name, Object date) {
    return '${name}_attendance_$date';
  }

  @override
  String get exportAttendancePercent => 'Attendance %';

  @override
  String exportAttendanceTitle(Object name) {
    return '$name attendance';
  }

  @override
  String get exportChurch => 'Church';

  @override
  String get exportDesc => 'Descending (Z–A)';

  @override
  String get exportDuration => 'Duration';

  @override
  String get exportExport => 'Export';

  @override
  String get exportExportType => 'Export type';

  @override
  String get exportFields => 'Fields';

  @override
  String get exportFirstName => 'First name';

  @override
  String get exportFlutterColumnName => 'Column name';

  @override
  String get exportFlutterCustomFieldEmpty => 'Custom field (empty)';

  @override
  String exportFlutterFailedWith(Object error) {
    return 'Export failed: $error';
  }

  @override
  String get exportFlutterPdfLimitHint =>
      'The PDF export is limited to the last 8 events. Use the Excel export for all events of the season.';

  @override
  String get exportFlutterSuccess => 'Export successful';

  @override
  String get exportGroup => 'Group';

  @override
  String get exportLastName => 'Last name';

  @override
  String get exportNoPlan => 'No plan available';

  @override
  String get exportNotes => 'Notes';

  @override
  String get exportOrder => 'Order';

  @override
  String get exportPerformer => 'Performed by';

  @override
  String exportPlayerListFile(Object name, Object date) {
    return '${name}_member_list_$date';
  }

  @override
  String exportPlayerListTitle(Object name) {
    return '$name member list';
  }

  @override
  String get exportPlayers => 'Members';

  @override
  String get exportProgrammeItem => 'Programme item';

  @override
  String get exportRunSheet => 'Run sheet';

  @override
  String get exportSortBy => 'Sort by';

  @override
  String get exportStatus => 'Status';

  @override
  String get exportTime => 'Time';

  @override
  String get exportTitle => 'Export data';

  @override
  String get extraFieldsAddNew => 'Add new field';

  @override
  String get extraFieldsAddOption =>
      'Please add at least one option to the selection field.';

  @override
  String get extraFieldsAllNeedName => 'All fields must have a name.';

  @override
  String get extraFieldsAsChip => 'As chip';

  @override
  String get extraFieldsChurch => 'BFECG church';

  @override
  String get extraFieldsDefaultOptional => 'Default value (optional)';

  @override
  String get extraFieldsDefaultValue => 'Default value';

  @override
  String get extraFieldsDeleteField => 'Delete field?';

  @override
  String extraFieldsDeleteFieldMessage(Object name) {
    return 'Do you really want to delete the field “$name”?';
  }

  @override
  String get extraFieldsDeleteOption => 'Delete option?';

  @override
  String extraFieldsDeleteOptionMessage(Object option) {
    return 'If you delete the option “$option”, all affected records are reset to the default value.';
  }

  @override
  String get extraFieldsDisplay => 'Display in lists';

  @override
  String extraFieldsDisplayLine(Object mode) {
    return 'Display: $mode';
  }

  @override
  String get extraFieldsEditable => 'Editable by members';

  @override
  String get extraFieldsEditableHelper =>
      'Enable so members can change the value themselves.';

  @override
  String get extraFieldsEditableSuffix => ' (editable)';

  @override
  String get extraFieldsFlutterFirstOptionDefault =>
      'The first option is the default value';

  @override
  String get extraFieldsFlutterLeaveMessage =>
      'You have unsaved changes. Do you want to leave the page anyway?';

  @override
  String get extraFieldsFlutterUpdatingPersons => 'Updating persons...';

  @override
  String get extraFieldsForPersons => 'Additional fields for people';

  @override
  String get extraFieldsForSongs => 'Additional fields for pieces';

  @override
  String get extraFieldsIdEmpty => 'The field ID must not be empty.';

  @override
  String get extraFieldsIdExists =>
      'A field with this ID already exists. Please choose another name.';

  @override
  String get extraFieldsInvalidName =>
      'Please enter a valid name for the field.';

  @override
  String get extraFieldsNoOptions => 'No options';

  @override
  String get extraFieldsNoOptionsSelected => 'No options selected';

  @override
  String get extraFieldsNoneYet => 'No additional fields have been added yet.';

  @override
  String get extraFieldsNumber => 'Number';

  @override
  String get extraFieldsOptionsEmpty => 'Options must not be empty.';

  @override
  String extraFieldsOptionsEmptyIn(Object name) {
    return 'The options in the field “$name” must not be empty.';
  }

  @override
  String extraFieldsPersonsUpdated(Object count) {
    return '$count people updated';
  }

  @override
  String get extraFieldsResetAll => 'Reset all values to default';

  @override
  String get extraFieldsResetValues => 'Reset values?';

  @override
  String extraFieldsResetValuesMessage(Object name) {
    return 'Do you really want to reset all values of the field “$name” to the default? This cannot be undone!';
  }

  @override
  String get extraFieldsSaveFailed => 'Error saving';

  @override
  String get extraFieldsSaved => 'Fields saved';

  @override
  String get extraFieldsSaving => 'Saving fields...';

  @override
  String get extraFieldsSelect => 'Selection';

  @override
  String extraFieldsSelectNeedsOption(Object name) {
    return 'The selection field “$name” needs at least one option.';
  }

  @override
  String get extraFieldsTextarea => 'Text area';

  @override
  String get extraFieldsTitle => 'Additional fields';

  @override
  String extraFieldsTypeLine(Object type) {
    return 'Type: $type';
  }

  @override
  String get extraFieldsUnderName => 'Below the name';

  @override
  String get extraFieldsValuePh => 'Enter value...';

  @override
  String get extraFieldsVisible => 'Visible to members';

  @override
  String get extraFieldsVisibleHelper =>
      'Enable so members can see this field in their details.';

  @override
  String get extraFieldsYesNo => 'Yes/No';

  @override
  String get fileViewerDownloadFailed => 'File could not be downloaded';

  @override
  String get fileViewerNoPreview =>
      'There is no preview for this file. Download it to open it.';

  @override
  String get filesAlmostFull => ' · almost full';

  @override
  String filesAndMore(Object count) {
    return ' and $count more';
  }

  @override
  String get filesAscending => 'ascending';

  @override
  String filesChangedAt(Object date) {
    return '· Modified: $date';
  }

  @override
  String get filesConnectTelegram =>
      'Please connect Telegram in the notifications first.';

  @override
  String get filesCreate => 'Create';

  @override
  String get filesCreateFolder => 'Create folder';

  @override
  String filesDeleteFailed(Object error) {
    return 'Deleting failed: $error';
  }

  @override
  String get filesDeleteFile => 'Delete file?';

  @override
  String get filesDeleteFolder => 'Delete folder?';

  @override
  String filesDeleteMessage(Object name) {
    return 'Do you really want to delete $name?';
  }

  @override
  String filesDeleteSelectedHeader(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count entries?',
      one: 'Delete $count entry?',
    );
    return '$_temp0';
  }

  @override
  String filesDeleteSelectedMessage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The $count selected entries will be deleted permanently, folders including all their content.',
      one: 'The selected entry will be deleted permanently.',
    );
    return '$_temp0';
  }

  @override
  String filesDeleteSummary(Object ok, Object failed) {
    return '$ok deleted, $failed failed.';
  }

  @override
  String get filesDeleted => 'Entry deleted.';

  @override
  String filesDeletedMany(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries deleted.',
      one: 'Entry deleted.',
    );
    return '$_temp0';
  }

  @override
  String get filesDescending => 'descending';

  @override
  String get filesDownload => 'Download file';

  @override
  String filesDownloadFailed(Object error) {
    return 'Download failed: $error';
  }

  @override
  String get filesExists => 'File already exists';

  @override
  String filesExistsMessage(Object names) {
    return 'The following file(s) already exist: $names. Do you want to overwrite them?';
  }

  @override
  String get filesFlutterAscending => 'Ascending';

  @override
  String get filesFlutterDescending => 'Descending';

  @override
  String get filesFlutterMovePh => 'e.g. Documents/2026';

  @override
  String get filesFlutterOpenDownload => 'Open/download file';

  @override
  String get filesFlutterOpenFolder => 'Open folder';

  @override
  String get filesFlutterOpenLinkFailed => 'Link could not be opened';

  @override
  String get filesFlutterShareFolderLink => 'Share link to this folder';

  @override
  String get filesFlutterShareRootLink => 'Share link to the file storage';

  @override
  String get filesFolderCreated => 'Folder created.';

  @override
  String get filesFolderEmpty => 'This folder is empty.';

  @override
  String filesFolderFailed(Object error) {
    return 'Folder could not be created: $error';
  }

  @override
  String get filesFolderName => 'Folder name';

  @override
  String get filesFull => ' · full';

  @override
  String get filesHowMuch => 'Roughly how much storage do you need? (optional)';

  @override
  String get filesLinkCopied => 'Link copied to clipboard';

  @override
  String filesLinkToast(Object url) {
    return 'Link: $url';
  }

  @override
  String get filesLinkedNotFound => 'The linked file was not found.';

  @override
  String filesLoadFailed(Object error) {
    return 'Error loading files: $error';
  }

  @override
  String get filesModified => 'Date modified';

  @override
  String get filesMove => 'Move';

  @override
  String get filesMoveBeingMoved => 'Being moved';

  @override
  String get filesMoveChooseTarget => 'Choose a target folder.';

  @override
  String get filesMoveCollapse => 'Collapse';

  @override
  String get filesMoveCurrentFolder => 'Current folder';

  @override
  String filesMoveExists(Object name) {
    return '“$name” already exists in the target folder. Nothing was moved.';
  }

  @override
  String get filesMoveExpand => 'Expand';

  @override
  String filesMoveFailed(Object error) {
    return 'Moving failed: $error';
  }

  @override
  String get filesMoveHint =>
      'Tap a folder to choose it as the target. Use the arrow to expand subfolders.';

  @override
  String filesMoveMoveHere(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move $count entries here',
      one: 'Move here',
    );
    return '$_temp0';
  }

  @override
  String get filesMoveRoot => 'File storage';

  @override
  String filesMoveSummary(Object ok, Object skipped, Object failed) {
    return '$ok moved, $skipped skipped (already in target), $failed failed.';
  }

  @override
  String filesMoveTarget(Object path) {
    return 'Target: $path';
  }

  @override
  String filesMoveTitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move $count entries',
      one: 'Move',
    );
    return '$_temp0';
  }

  @override
  String get filesMoved => 'Entry moved.';

  @override
  String filesMovedMany(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries moved.',
      one: 'Entry moved.',
    );
    return '$_temp0';
  }

  @override
  String get filesName => 'Name';

  @override
  String get filesNewName => 'New name';

  @override
  String get filesNoAccess => 'You have no access to files.';

  @override
  String get filesNoDeleteRights => 'You may not delete files.';

  @override
  String get filesNoEditRights => 'You may not edit files.';

  @override
  String filesNoHits(Object term) {
    return 'No results for “$term”.';
  }

  @override
  String get filesNoneUploaded => 'No file uploaded.';

  @override
  String get filesOverwrite => 'Overwrite';

  @override
  String filesPlayFailed(Object error) {
    return 'Playback failed: $error';
  }

  @override
  String filesPreviewFailed(Object error) {
    return 'Image preview failed: $error';
  }

  @override
  String get filesRename => 'Rename';

  @override
  String filesRenameFailed(Object error) {
    return 'Renaming failed: $error';
  }

  @override
  String get filesRenameFile => 'Rename file';

  @override
  String get filesRenameFolder => 'Rename folder';

  @override
  String get filesRenamed => 'Entry renamed.';

  @override
  String filesRequestFailed(Object error) {
    return 'Error sending the request: $error';
  }

  @override
  String get filesRequestHint =>
      'The request goes to the Attendix admin, who will get back to you.';

  @override
  String get filesRequestMore => 'Request more storage';

  @override
  String get filesRequestSent =>
      'Your request has been sent. We\'ll get back to you as soon as possible.';

  @override
  String get filesResetSearch => 'Reset search';

  @override
  String get filesRoot => 'Root';

  @override
  String get filesSearch => 'Search';

  @override
  String get filesSearchCombine =>
      'Filters can be combined, e.g. <strong>minutes type:pdf date:2026</strong>.';

  @override
  String get filesSearchDate =>
      '<strong>date:&lt;value&gt;</strong> · Filters by date modified (e.g. <strong>date:2026</strong>, <strong>date:03.2026</strong>, <strong>date:03.03.2026</strong>).';

  @override
  String get filesSearchHelp => 'Free text searches the file/folder name.';

  @override
  String get filesSearchPlaceholder => 'Search files & folders...';

  @override
  String get filesSearchType =>
      '<strong>type:&lt;value&gt;</strong> · Filters by file type or kind (e.g. <strong>type:pdf</strong>, <strong>type:folder</strong>, <strong>type:file</strong>).';

  @override
  String get filesSelect => 'Select';

  @override
  String get filesSelectAll => 'All';

  @override
  String get filesSelectMultiple => 'Select multiple';

  @override
  String get filesSelectNone => 'None';

  @override
  String filesSelectedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '$count selected',
      zero: 'Nothing selected',
    );
    return '$_temp0';
  }

  @override
  String get filesSelectionDone => 'End selection';

  @override
  String get filesSend => 'Send';

  @override
  String get filesSendTelegram => 'Send via Telegram';

  @override
  String get filesSendingTelegram => 'Sending file via Telegram...';

  @override
  String get filesShareLink => 'Share link';

  @override
  String get filesSize => 'File size';

  @override
  String get filesSkip => 'Skip';

  @override
  String filesSortDate(Object dir) {
    return 'Date ($dir)';
  }

  @override
  String filesSortName(Object dir) {
    return 'Name ($dir)';
  }

  @override
  String filesSortSize(Object dir) {
    return 'Size ($dir)';
  }

  @override
  String get filesSorting => 'Sorting';

  @override
  String get filesStorageFull => 'Storage full';

  @override
  String filesStorageFullMessage(Object needed, Object free, Object max) {
    return 'This upload needs $needed, but only $free of $max is free. Delete files you no longer need or request more storage.';
  }

  @override
  String filesStorageUsed(Object used) {
    return 'Storage: $used used';
  }

  @override
  String filesStorageUsedOf(Object used, Object max) {
    return 'Storage: $used of $max used';
  }

  @override
  String filesTelegramFailed(Object error) {
    return 'Sending via Telegram failed: $error';
  }

  @override
  String get filesTitle => 'Files';

  @override
  String get filesUpload => 'Upload files';

  @override
  String filesUploadProgress(Object done, Object total, Object percent) {
    return 'Upload $done/$total ($percent%)';
  }

  @override
  String filesUploadSummary(Object ok, Object skipped, Object failed) {
    return '$ok uploaded, $skipped skipped, $failed failed.';
  }

  @override
  String filesUploadedMany(Object count) {
    return '$count files uploaded.';
  }

  @override
  String get filesUploadedOne => 'File uploaded.';

  @override
  String get folderPickerChoose => 'Choose';

  @override
  String get folderPickerChooseThis => 'Choose this folder';

  @override
  String folderPickerLoadFailed(Object error) {
    return 'Could not load the folders: $error';
  }

  @override
  String get folderPickerNoSubfolders => 'No subfolders.';

  @override
  String get folderPickerParent => 'Parent folder';

  @override
  String get folderPickerTitle => 'Choose folder';

  @override
  String get gemeindeAppChatCard => 'Attendance (card)';

  @override
  String get gemeindeAppChatChooseChat => 'Which chat?';

  @override
  String get gemeindeAppChatFailed => 'Sending to the Gemeinde App failed';

  @override
  String get gemeindeAppChatImage => 'Run sheet (image)';

  @override
  String get gemeindeAppChatNoChats =>
      'You may not write in any chat of the linked group, or your email address does not belong to an account in the Gemeinde App.';

  @override
  String get gemeindeAppChatNotLinked =>
      'This group is not linked to a group in the Gemeinde App.';

  @override
  String get gemeindeAppChatPdf => 'Run sheet (PDF)';

  @override
  String get gemeindeAppChatSendTo => 'Send to the Gemeinde App';

  @override
  String get gemeindeAppChatSending => 'Sending to the Gemeinde App …';

  @override
  String get gemeindeAppChatSent => 'Sent to the Gemeinde App';

  @override
  String get gemeindeAppChatWhat => 'What do you want to send?';

  @override
  String get gemeindeAppConnectAction => 'Connect';

  @override
  String get gemeindeAppConnectAppName => 'Gemeinde App';

  @override
  String get gemeindeAppConnectCodeCopied => 'Code copied';

  @override
  String get gemeindeAppConnectCodeHint =>
      'On a computer? Scan the code with your phone or enter this code in the Gemeinde App under “My profile › Linked accounts”:';

  @override
  String get gemeindeAppConnectConfirmInApp => 'Confirm in the Gemeinde App';

  @override
  String gemeindeAppConnectConnectedAs(Object name) {
    return 'Connected as $name';
  }

  @override
  String get gemeindeAppConnectExpired =>
      'The code has expired. Tap here for a new one.';

  @override
  String get gemeindeAppConnectFailed =>
      'Connecting with the Gemeinde App failed';

  @override
  String get gemeindeAppConnectHint =>
      'This lets the Gemeinde App recognise you when you send something to its chats or print on its printers.';

  @override
  String get gemeindeAppConnectNotConnected => 'Not connected';

  @override
  String get gemeindeAppConnectQrLabel =>
      'QR code to connect with the Gemeinde App';

  @override
  String get gemeindeAppConnectText =>
      'Connect your account in the Gemeinde App once. After that it recognises you when you send something to its chats or print on its printers.';

  @override
  String get gemeindeAppConnectTitle => 'Connect with the Gemeinde App';

  @override
  String get gemeindeAppConnectValid => 'Valid for 10 minutes.';

  @override
  String get gemeindeAppConnectWaiting => 'Waiting for confirmation …';

  @override
  String get gemeindeAppConnectYourAccount => 'Your Attendix account:';

  @override
  String get gemeindeAppPrintAction => 'Print on a church printer';

  @override
  String get gemeindeAppPrintChange => 'Choose another printer';

  @override
  String get gemeindeAppPrintColor => 'Colour';

  @override
  String get gemeindeAppPrintCopies => 'Copies';

  @override
  String get gemeindeAppPrintDuplex => 'Double-sided';

  @override
  String get gemeindeAppPrintFailed => 'Printing failed';

  @override
  String get gemeindeAppPrintFavoriteHint =>
      'The printer with the star is already selected next time.';

  @override
  String gemeindeAppPrintFavoriteRemove(Object name) {
    return 'Remove “$name” as favourite printer';
  }

  @override
  String gemeindeAppPrintFavoriteSet(Object name) {
    return 'Remember “$name” as favourite printer';
  }

  @override
  String get gemeindeAppPrintLayout => 'Format';

  @override
  String get gemeindeAppPrintLess => 'Less';

  @override
  String get gemeindeAppPrintMore => 'More';

  @override
  String get gemeindeAppPrintOffline => 'Offline';

  @override
  String get gemeindeAppPrintOfflineHint =>
      'The printer cannot be reached right now. The job waits until it is back.';

  @override
  String get gemeindeAppPrintOnlyOnSite => 'On site only';

  @override
  String get gemeindeAppPrintOnlyOnSiteHint =>
      'This printer only prints from the church Wi-Fi.';

  @override
  String get gemeindeAppPrintOtherPrinter => 'Other printer (AirPrint …)';

  @override
  String get gemeindeAppPrintPages => 'Pages';

  @override
  String get gemeindeAppPrintPagesPlaceholder => 'All, or e.g. 1-3, 5';

  @override
  String gemeindeAppPrintPrintOn(Object name) {
    return 'Print on $name';
  }

  @override
  String get gemeindeAppPrintPrinter => 'Printer';

  @override
  String get gemeindeAppPrintSending => 'Sending …';

  @override
  String gemeindeAppPrintSent(Object name) {
    return 'Job sent to $name';
  }

  @override
  String get gemeindeAppPrintTitle => 'Print';

  @override
  String get gemeindeAppPrintTooLarge =>
      'The file is too large (25 MB at most).';

  @override
  String get gemeindeAppPrintTray => 'Paper tray';

  @override
  String get gemeindeAppPrintTrayBypass => 'Bypass tray';

  @override
  String get gemeindeAppPrintTrayDefault => 'Automatic';

  @override
  String get gemeindeAppPrintTrayMain => 'Main tray';

  @override
  String get gemeindeAppPrintTrayManual => 'Manual feed';

  @override
  String gemeindeAppPrintTrayN(Object n) {
    return 'Tray $n';
  }

  @override
  String get gemeindeAppPrintWorkList => 'Print works list';

  @override
  String get generalSettingsAbsenceReasons => 'Absence reasons';

  @override
  String get generalSettingsAddReason => 'Add reason';

  @override
  String get generalSettingsAddRule => 'Add rule';

  @override
  String get generalSettingsAllEvents => 'All events visible to members';

  @override
  String get generalSettingsAllEventsHelper =>
      'Enable so members can see all events of the instance on the sign-out page (not just their own). Their own events are highlighted.';

  @override
  String get generalSettingsAllTime => 'Entire history';

  @override
  String get generalSettingsAllTypes => 'All types';

  @override
  String get generalSettingsAllowRegister => 'Allow registration';

  @override
  String get generalSettingsAnd => 'AND (all rules must match)';

  @override
  String get generalSettingsAttTypes => 'Attendance types';

  @override
  String get generalSettingsAttendance => 'Attendance';

  @override
  String get generalSettingsAutoApprove => 'Auto-approval';

  @override
  String get generalSettingsAutoApproveHelper =>
      'Enable to approve new registrations automatically. Otherwise they must be approved manually.';

  @override
  String get generalSettingsBranding => 'Branding';

  @override
  String get generalSettingsCombine => 'Combination';

  @override
  String get generalSettingsCombineHelper =>
      'How this rule is combined with other rules';

  @override
  String get generalSettingsCount => 'Count';

  @override
  String get generalSettingsCriticalRules => 'Problem case rules';

  @override
  String get generalSettingsDays => 'Number of days';

  @override
  String get generalSettingsDaysHelper => 'Number of days checked backwards';

  @override
  String get generalSettingsDeleteRule => 'Delete rule?';

  @override
  String get generalSettingsDeleteRuleMessage =>
      'Do you really want to delete this rule?';

  @override
  String get generalSettingsDutyView => 'Duty roster view for My events';

  @override
  String get generalSettingsDutyViewHelper =>
      '“My events” shows people in a duty team their duties, open duties and numbers instead of the attendance rate first. Other events are collapsed below.';

  @override
  String get generalSettingsFlutterAndHint =>
      'Person is critical if all AND rules apply together';

  @override
  String get generalSettingsFlutterAndShort => 'AND';

  @override
  String get generalSettingsFlutterDaysSuffix => 'days';

  @override
  String generalSettingsFlutterDeleteRuleNamed(Object name) {
    return 'Do you really want to delete the rule \"$name\"?';
  }

  @override
  String get generalSettingsFlutterDisabled => 'Disabled';

  @override
  String get generalSettingsFlutterEditRule => 'Edit rule';

  @override
  String get generalSettingsFlutterExcuses => 'Excuses';

  @override
  String get generalSettingsFlutterExcusesHelper =>
      'Allows \"Excused\" as a status';

  @override
  String generalSettingsFlutterFieldsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fields',
      one: '$count field',
    );
    return '$_temp0';
  }

  @override
  String get generalSettingsFlutterNoHolidays => 'No holidays';

  @override
  String get generalSettingsFlutterNoTypes => 'No event types available';

  @override
  String get generalSettingsFlutterOrHint =>
      'Person is critical if ANY of the rules applies';

  @override
  String get generalSettingsFlutterOrShort => 'OR';

  @override
  String get generalSettingsFlutterRuleAdded => 'Rule added';

  @override
  String get generalSettingsFlutterRuleDeleted => 'Rule deleted';

  @override
  String get generalSettingsFlutterRuleEnabled => 'Rule enabled';

  @override
  String get generalSettingsFlutterRuleEnabledHelper =>
      'Disabled rules are not evaluated';

  @override
  String get generalSettingsFlutterRuleUpdated => 'Rule updated';

  @override
  String get generalSettingsForeignInfo => 'Info text for other events';

  @override
  String get generalSettingsForeignInfoPh => 'You are not part of this event.';

  @override
  String get generalSettingsGeneral => 'General';

  @override
  String get generalSettingsGroupNameEmpty => 'The name must not be empty.';

  @override
  String get generalSettingsHolidayState => 'State for holidays';

  @override
  String get generalSettingsHolidaysHelper =>
      'Enable to highlight school holidays and public holidays when creating attendance (only available for Germany).';

  @override
  String get generalSettingsLastXDays => 'Last X days';

  @override
  String get generalSettingsLateExcusedShort => 'Late (excused)';

  @override
  String get generalSettingsLateReasons => 'Lateness reasons';

  @override
  String get generalSettingsMaintainTeachers => 'Manage teachers';

  @override
  String get generalSettingsMembersList => 'Member list for everyone';

  @override
  String get generalSettingsMembersListHelper =>
      'Enable to show members (members, helpers, section leaders) an overview of all people.';

  @override
  String get generalSettingsNameOptional => 'Name (optional)';

  @override
  String get generalSettingsNeutral => 'Neutral';

  @override
  String get generalSettingsNewRule => 'Add new rule';

  @override
  String get generalSettingsNoGroupsYet =>
      'There are no groups yet. Please create at least one group before enabling registration.';

  @override
  String get generalSettingsNoRules =>
      'No problem case rules yet. Rules define when a person is marked as a problem case.';

  @override
  String get generalSettingsNone => 'None';

  @override
  String get generalSettingsOr => 'OR (one rule must match)';

  @override
  String get generalSettingsOther => 'Other';

  @override
  String get generalSettingsParentsFeature => 'Parents feature';

  @override
  String get generalSettingsParentsHelper =>
      'Enable to let parents see their children\'s attendance and manage absences.';

  @override
  String get generalSettingsPercent => 'Percent';

  @override
  String get generalSettingsPeriodHelper =>
      'Defines the period that is counted';

  @override
  String get generalSettingsPeriodPositive =>
      'The period must be greater than 0.';

  @override
  String get generalSettingsPeriodType => 'Period type';

  @override
  String get generalSettingsReasonPh => 'Enter reason...';

  @override
  String get generalSettingsReasons => 'Absence & lateness reasons';

  @override
  String generalSettingsReasonsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reasons',
      one: '$count reason',
    );
    return '$_temp0 configured';
  }

  @override
  String get generalSettingsRegisterFields => 'Registration fields';

  @override
  String get generalSettingsRegisterFieldsHint =>
      'Choose the fields shown during registration. All selected fields are required.';

  @override
  String get generalSettingsRegisterHelper =>
      'Enable to let new people register in this instance. The link is generated automatically and can be copied after saving.';

  @override
  String get generalSettingsRegisterNoGroups =>
      'Registration cannot be enabled: please create at least one group first.';

  @override
  String get generalSettingsRegistration => 'Registration';

  @override
  String get generalSettingsReload => 'Reload';

  @override
  String get generalSettingsRestoreDefaults => 'Restore defaults';

  @override
  String get generalSettingsRulePh => 'e.g. Lateness warning';

  @override
  String get generalSettingsSaveFailed => 'Error updating the settings';

  @override
  String get generalSettingsSaved => 'Settings saved';

  @override
  String get generalSettingsSavedReload =>
      'The settings were saved. Please reload the page to see the changes.';

  @override
  String get generalSettingsSaving => 'Saving settings...';

  @override
  String get generalSettingsSeasonHelper =>
      'Attendance only counts for people from this date';

  @override
  String get generalSettingsSeasonStart => 'Season start';

  @override
  String get generalSettingsSelectStatus =>
      'Please select at least one status.';

  @override
  String get generalSettingsShareSongs => 'Share pieces publicly';

  @override
  String get generalSettingsShareSongsHelper =>
      'Enable to share pieces via a public link. Anyone with the link can view but not edit them. The link is generated automatically and can be copied after saving.';

  @override
  String get generalSettingsShiftPlans => 'Shift plans';

  @override
  String get generalSettingsShiftPresent => 'Shift/work-related = present';

  @override
  String get generalSettingsShiftPresentHelper =>
      'Enable to count absences excused for shift or work reasons as present in the percentage.';

  @override
  String get generalSettingsShortNameEmpty =>
      'The short name must not be empty.';

  @override
  String get generalSettingsShortNameHelper =>
      'Mainly used as file name for exports';

  @override
  String get generalSettingsShowHolidays => 'Show holidays';

  @override
  String get generalSettingsSinceSeason => 'Since season start';

  @override
  String get generalSettingsSongDb => 'Piece database';

  @override
  String get generalSettingsTeachersHelper =>
      'Enable to manage the members\' teachers.';

  @override
  String get generalSettingsTenantName => 'Instance name';

  @override
  String get generalSettingsTenantShort => 'Instance short name';

  @override
  String get generalSettingsThresholdPositive =>
      'The threshold must be greater than 0.';

  @override
  String get generalSettingsThresholdType => 'Threshold type';

  @override
  String get handoverAddFilter => 'Add filter';

  @override
  String handoverAlreadyThere(Object names) {
    return 'The following people could not be transferred because they already exist in the target instance:\n$names';
  }

  @override
  String get handoverArchiveNote =>
      'The people will be archived in this instance.';

  @override
  String handoverConfirm(Object count, Object tenant, Object note) {
    return 'Do you really want to transfer the $count selected people to the instance “$tenant”? $note';
  }

  @override
  String get handoverFailed => 'Handover failed';

  @override
  String handoverFailedWith(Object error) {
    return 'Handover failed: $error';
  }

  @override
  String get handoverGroupMapping => 'Group mapping';

  @override
  String get handoverInGroupDots => 'Is in group...';

  @override
  String get handoverIntro =>
      'Here you can hand over people within an organisation or copy them to another instance. If the person has an account, they will be informed.';

  @override
  String get handoverKeepHelper =>
      'The person is not archived in the current instance but stays active';

  @override
  String get handoverKeepInTenant => 'Keep people in instance';

  @override
  String get handoverMainGroupHelper =>
      'People in the main group are shown as well';

  @override
  String get handoverNoData => 'No data for the handover.';

  @override
  String get handoverNoOtherTenants =>
      'There are no other instances. Please add more instances to this organisation.';

  @override
  String get handoverNoneSelected => 'No people selected';

  @override
  String get handoverOlderThan => 'Older than';

  @override
  String get handoverOlderThanDots => 'Older than...';

  @override
  String get handoverPersonList => 'Person list';

  @override
  String get handoverRespectMainGroup => 'Consider main group';

  @override
  String get handoverSelectAll => 'Select all';

  @override
  String get handoverSelectGroup => 'Select group';

  @override
  String get handoverSettings => 'Settings';

  @override
  String get handoverStayNote => 'The people stay in this instance.';

  @override
  String get handoverTargetTenant => 'Target instance';

  @override
  String get handoverTitle => 'Person handover';

  @override
  String get handoverTransfer => 'Transfer';

  @override
  String handoverTransferred(Object count) {
    return '$count people were transferred.';
  }

  @override
  String get handoverTransferring => 'Transferring people...';

  @override
  String get handoverYoungerThan => 'Younger than';

  @override
  String get handoverYoungerThanDots => 'Younger than...';

  @override
  String get helpArticleNotFound => 'This article was not found.';

  @override
  String get helpArticles => 'Articles';

  @override
  String get helpGlossary => 'Glossary';

  @override
  String get helpLookup => 'Look up';

  @override
  String helpNoHits(Object term) {
    return 'No results for “$term”.';
  }

  @override
  String get helpNoTerms => 'No terms found.';

  @override
  String get helpSearchPlaceholder => 'Search question or keyword...';

  @override
  String get helpSearchTerm => 'Search term...';

  @override
  String get helpTitle => 'Help';

  @override
  String get helpTopics => 'Topics';

  @override
  String get historyAddSongs => 'Add piece(s)';

  @override
  String get historyDatePlaceholder => 'DD.MM.YYYY';

  @override
  String get historyFlutterEntryDeleted => 'Entry deleted';

  @override
  String get historyFlutterNoTenant => 'No tenant selected';

  @override
  String historyFlutterSongsAdded(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces added',
      one: 'Piece added',
    );
    return '$_temp0';
  }

  @override
  String get historyFlutterUnknownSong => 'Unknown piece';

  @override
  String get historyNoneFound => 'No pieces found';

  @override
  String get historyNoneSelected => 'No pieces selected';

  @override
  String get historyNoneYet => 'No pieces played yet';

  @override
  String historyRehearsals(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rehearsals',
      one: '$count rehearsal',
    );
    return '$_temp0';
  }

  @override
  String get historyRemoveConfirm => 'Do you really want to remove this entry?';

  @override
  String get historySearchSong => 'Search piece...';

  @override
  String get historySelectAtLeastOne => 'Please select at least one piece';

  @override
  String get historySelectSongs => 'Select pieces';

  @override
  String historySelectedCount(Object count) {
    return '$count piece(s) selected';
  }

  @override
  String get historySongs => 'Piece(s)';

  @override
  String get historyTitle => 'Piece history';

  @override
  String get homeDashboardAbsences => 'Absences & pauses';

  @override
  String get homeDashboardAllHidden =>
      'All cards are hidden. Configure the dashboard in the settings.';

  @override
  String get homeDashboardAverage => 'Average';

  @override
  String get homeDashboardBirthdayRange => 'Last and next 14 days';

  @override
  String get homeDashboardBirthdays => 'Birthdays';

  @override
  String get homeDashboardConfigure => 'Configure dashboard';

  @override
  String get homeDashboardCurrent => 'Current';

  @override
  String get homeDashboardCurrentPlan => 'Current run sheet';

  @override
  String get homeDashboardCurrentProblemCases => 'Current problem cases';

  @override
  String get homeDashboardCurrentSongs => 'Current pieces';

  @override
  String homeDashboardDaysAgo(Object count) {
    return '$count days ago';
  }

  @override
  String get homeDashboardEvents => 'Events';

  @override
  String get homeDashboardFlutterExit => 'Left';

  @override
  String get homeDashboardFlutterJoin => 'Joined';

  @override
  String homeDashboardFlutterLoadFailed(Object error) {
    return 'Error while loading: $error';
  }

  @override
  String get homeDashboardFlutterPause => 'Pause';

  @override
  String homeDashboardFlutterTimeRange(Object time) {
    return '$time';
  }

  @override
  String homeDashboardInDays(Object count) {
    return 'in $count days';
  }

  @override
  String get homeDashboardLast4Weeks => 'Last 4 weeks';

  @override
  String get homeDashboardLast60Days => 'Last 60 days';

  @override
  String get homeDashboardLastEvent => 'Last event';

  @override
  String homeDashboardLastSummary(
    Object present,
    Object total,
    Object excused,
  ) {
    return '$present/$total present · $excused excused';
  }

  @override
  String get homeDashboardLateExcusedShort => 'Late (excused)';

  @override
  String get homeDashboardLive => 'Live';

  @override
  String get homeDashboardMemberChanges => 'Member changes';

  @override
  String get homeDashboardNextAndLast => 'Next & last event';

  @override
  String get homeDashboardNoAbsences => 'No absences in this period.';

  @override
  String get homeDashboardNoBirthdays => 'No birthdays in this period.';

  @override
  String get homeDashboardNoChanges => 'No changes in this period.';

  @override
  String get homeDashboardNoEvents => 'No events found.';

  @override
  String get homeDashboardNoPlannedSongs => 'No planned pieces.';

  @override
  String get homeDashboardNoProblemCases => 'No problem cases.';

  @override
  String homeDashboardPlanTimes(Object start, Object end, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$start – $end · $_temp0';
  }

  @override
  String get homeDashboardPlannedSongs => 'Planned pieces';

  @override
  String get homeDashboardProblemCases => 'Problem cases';

  @override
  String get homeDashboardRecently => 'Recently';

  @override
  String get homeDashboardShift => 'Shift';

  @override
  String homeDashboardShiftCount(Object count) {
    return '$count shift';
  }

  @override
  String get homeDashboardSignOuts => 'Sign-outs';

  @override
  String get homeDashboardSignedOut => 'Signed out';

  @override
  String homeDashboardTotalCount(Object count) {
    return '$count total';
  }

  @override
  String homeDashboardTurned(Object age) {
    return 'turned $age';
  }

  @override
  String homeDashboardTurns(Object age) {
    return 'turns $age';
  }

  @override
  String homeDashboardTurnsToday(Object age) {
    return 'turns $age today';
  }

  @override
  String get homeDashboardYesterday => 'Yesterday';

  @override
  String icalMigrationCopyLinkN(Object n) {
    return 'Copy link $n';
  }

  @override
  String get icalMigrationDone => 'Done';

  @override
  String get icalMigrationHeader => 'Set up your calendar subscription again';

  @override
  String icalMigrationMessage(Object link) {
    return 'Attendix has moved to its own server. Your calendar subscription still uses the old address and will soon stop receiving events.\n\nPlease remove the old subscription in your calendar app and subscribe to this link instead:\n\n$link';
  }

  @override
  String icalMigrationMessageMultiple(Object links) {
    return 'Attendix has moved to its own server. Your calendar subscriptions still use the old address and will soon stop receiving events.\n\nPlease remove the old subscriptions in your calendar app and subscribe to these links instead:\n\n$links';
  }

  @override
  String get imageViewerHint => 'Double-tap or pinch to zoom';

  @override
  String get imageViewerLoadFailed => 'Image could not be loaded';

  @override
  String get imageViewerZoomIn => 'Zoom in';

  @override
  String get imageViewerZoomOut => 'Zoom out';

  @override
  String get imageViewerZoomReset => 'Reset zoom';

  @override
  String get instrumentsAddGroup => 'Add group';

  @override
  String get instrumentsCannotDelete =>
      'You cannot delete this instrument because people play (or played) it';

  @override
  String get instrumentsCategories => 'Categories';

  @override
  String get instrumentsCategory => 'Category';

  @override
  String get instrumentsCategoryName => 'Category name';

  @override
  String get instrumentsDeleteCategory =>
      'Really delete the category? All groups in it lose their category.';

  @override
  String get instrumentsDeleteGroup => 'Really delete the group?';

  @override
  String get instrumentsDragCategories =>
      'Drag the categories to change the order. Click the tick to save.';

  @override
  String get instrumentsDragGroups =>
      'Drag the groups to change the order. Click the tick to save.';

  @override
  String get instrumentsEditCategory => 'Edit category';

  @override
  String get instrumentsEnterName => 'Please enter a name';

  @override
  String get instrumentsEs => 'E♭';

  @override
  String get instrumentsFlutterAddFailed => 'Could not add';

  @override
  String instrumentsFlutterClef(Object clef) {
    return '$clef clef';
  }

  @override
  String get instrumentsFlutterClefs => 'Clefs';

  @override
  String get instrumentsFlutterGenerateSynonyms => 'Generate synonyms';

  @override
  String get instrumentsFlutterNoCategories => 'No categories';

  @override
  String get instrumentsFlutterNoCategoriesHint => 'Tap + to create a category';

  @override
  String get instrumentsFlutterShortName => 'Short name';

  @override
  String get instrumentsGeneratingSynonyms => 'Generating synonyms...';

  @override
  String get instrumentsGroupPh => 'e.g. Girls, Trombone, Alto 1, etc.';

  @override
  String instrumentsGroupsCount(Object count) {
    return 'Groups ($count)';
  }

  @override
  String instrumentsMainGroup(Object name) {
    return '$name (main group)';
  }

  @override
  String get instrumentsNameFirst => 'Please enter a name first!';

  @override
  String get instrumentsNameRequired => 'Please enter a name!';

  @override
  String get instrumentsNewCategory => 'New category';

  @override
  String get instrumentsNoCategory => 'No category';

  @override
  String get instrumentsOrderFailed => 'Error saving the order';

  @override
  String get instrumentsRange => 'Range';

  @override
  String get instrumentsSavingOrder => 'Saving order...';

  @override
  String get instrumentsSynonyms => 'Synonyms';

  @override
  String get instrumentsSynonymsFailed => 'Error generating synonyms';

  @override
  String get instrumentsSynonymsGenerated => 'Synonyms generated!';

  @override
  String get instrumentsSynonymsHelper =>
      'Define synonyms so instruments are assigned automatically when adding files to pieces. Separate synonyms with commas.';

  @override
  String get instrumentsTuning => 'Tuning';

  @override
  String get instrumentsUpdate => 'Update';

  @override
  String instrumentsUpdated(Object name) {
    return '$name was updated';
  }

  @override
  String get legalLoadFailed => 'Content could not be loaded.';

  @override
  String get legalTitle => 'Legal notice & privacy';

  @override
  String get linkPersonsFailed => 'Linking failed';

  @override
  String get linkPersonsIgnore => 'Ignore';

  @override
  String get linkPersonsIntro =>
      'Possible matches from different instances. Linked people sync name, birthday, email and phone automatically.';

  @override
  String get linkPersonsLink => 'Link';

  @override
  String linkPersonsLinked(Object count) {
    return '$count people linked';
  }

  @override
  String linkPersonsLinkedCount(Object count) {
    return '$count people were linked.';
  }

  @override
  String get linkPersonsNoMore => 'No more suggestions.';

  @override
  String get linkPersonsReasonFirstNamePrefix => 'First name prefix';

  @override
  String get linkPersonsReasonLastNamePrefix => 'Last name prefix';

  @override
  String get linkPersonsReasonLinked => 'Linked person';

  @override
  String get linkPersonsReasonNearlyIdentical => 'Name nearly identical';

  @override
  String get linkPersonsReasonSameAccount => 'Same account';

  @override
  String get linkPersonsReasonSameBirthday => 'Same birthday';

  @override
  String get linkPersonsReasonSameEmail => 'Same email';

  @override
  String get linkPersonsReasonSameFirstName => 'Same first name';

  @override
  String get linkPersonsReasonSameLastName => 'Same last name';

  @override
  String get linkPersonsReasonSameName => 'Same name';

  @override
  String get linkPersonsReasonSameNameOtherBirthday =>
      'Same name, different birthday';

  @override
  String get linkPersonsReasonSimilarBirthday => 'Similar birthday';

  @override
  String get linkPersonsReasonSimilarName => 'Similar name';

  @override
  String get linkPersonsReasonSwapped => 'First/last name swapped';

  @override
  String get linkPersonsSelectOne => 'Please select at least one match';

  @override
  String get linkPersonsTitle => 'Link people';

  @override
  String get loginEmail => 'Email';

  @override
  String get loginEmailPlaceholder => 'Enter email...';

  @override
  String get loginFailedHeader => 'Sign-in failed';

  @override
  String get loginFailedMessage =>
      'Email or password is incorrect. If you have not set a password, you can sign in with a code by email instead.';

  @override
  String get loginFlutterAccessDenied => 'Access was denied.';

  @override
  String get loginFlutterBackToLogin => 'Back to login';

  @override
  String get loginFlutterCheckSpam => 'Please also check your spam folder.';

  @override
  String get loginFlutterConfirmEmail => 'Confirm email';

  @override
  String loginFlutterConfirmEmailSent(Object email) {
    return 'We sent an email to $email. Please click the link in it to activate your account.';
  }

  @override
  String get loginFlutterEnterPassword => 'Please enter your password';

  @override
  String get loginFlutterLinkFailed => 'The link could not be processed.';

  @override
  String get loginFlutterNewPassword => 'New password';

  @override
  String get loginFlutterOtherEmail => 'Use a different email';

  @override
  String get loginFlutterResetIntro =>
      'Enter your email address and we will send you a reset link.';

  @override
  String loginFlutterResetLinkSent(Object email) {
    return 'We sent a link to reset your password to $email.';
  }

  @override
  String get loginFlutterSendLink => 'Send link';

  @override
  String get loginFlutterToLogin => 'Go to login';

  @override
  String get loginFlutterUnexpectedError =>
      'An unexpected error occurred. Please try again.';

  @override
  String get loginForgotPassword => 'Forgot password?';

  @override
  String get loginInstallUpdate => 'Install update';

  @override
  String get loginLegal => 'Legal notice & privacy';

  @override
  String get loginLinkAndSignIn => 'Link & sign in';

  @override
  String get loginLinkNote =>
      'Link your Attendix account with Microsoft once. Sign in with your Attendix credentials – after that, Teams will sign you in automatically.';

  @override
  String get loginModeOtp => 'Code by email';

  @override
  String get loginModePassword => 'Password';

  @override
  String get loginNoAccountHeader => 'No account found';

  @override
  String get loginNoAccountMessage =>
      'There is no account for this email address yet. Do you want to sign up now?';

  @override
  String get loginNotConfirmedHeader => 'Email not confirmed';

  @override
  String get loginNotConfirmedMessage =>
      'Your email address has not been confirmed yet. Do you want to resend the confirmation email?';

  @override
  String get loginNotConfirmedResend => 'Resend';

  @override
  String get loginOtpLabel => 'Code from the email';

  @override
  String get loginPassword => 'Password';

  @override
  String get loginRegister => 'Sign up';

  @override
  String get loginResendCode => 'Resend code';

  @override
  String loginResendIn(Object seconds) {
    return 'Resend (${seconds}s)';
  }

  @override
  String get loginResetConfirm => 'Reset';

  @override
  String get loginResetHeader => 'Reset password';

  @override
  String get loginSendCode => 'Send code';

  @override
  String get loginShowPassword => 'Show password';

  @override
  String get loginSignIn => 'Sign in';

  @override
  String get loginStartDemo => 'Start demo';

  @override
  String get loginToastEnterEmail => 'Please enter your email address.';

  @override
  String get loginToastInvalidEmail => 'Please enter a valid email address.';

  @override
  String get loginToastMsLinked =>
      'Microsoft account linked. You will be signed in automatically from now on.';

  @override
  String get loginToastRegistered =>
      'Sign-up successful, please confirm your email address.';

  @override
  String loginVersion(Object version) {
    return 'Version $version';
  }

  @override
  String get messagesAllActive => 'All active members';

  @override
  String messagesAllCount(Object count) {
    return 'All $count';
  }

  @override
  String messagesAutoActive(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rules active',
      one: '$count rule active',
      zero: 'No rule active',
    );
    return '$_temp0';
  }

  @override
  String get messagesAutoEntry => 'Automatic messages';

  @override
  String get messagesCountsFailed => 'The recipients could not be loaded.';

  @override
  String get messagesDeleteConfirm => 'Delete message?';

  @override
  String get messagesDeleteFailed => 'Could not delete';

  @override
  String get messagesDeleteHint =>
      'The message also disappears from the app for all recipients. Emails already sent remain.';

  @override
  String get messagesDeleteMessage => 'Delete message';

  @override
  String get messagesEarlier => 'Earlier messages';

  @override
  String get messagesEmail => 'Email';

  @override
  String get messagesEmailBounced => 'Email undeliverable';

  @override
  String messagesEmailCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people have',
      one: '$count person has',
    );
    return '$_temp0 an email address';
  }

  @override
  String get messagesEmailDelivered => 'email delivered';

  @override
  String get messagesEmailDeliveredChip => 'Email delivered';

  @override
  String get messagesEmailFailed => 'Email failed';

  @override
  String messagesEmailOpened(Object time) {
    return 'Email opened $time';
  }

  @override
  String get messagesEmailOpenedApprox => 'email opened (approx.)';

  @override
  String get messagesEmailPending => 'Email pending';

  @override
  String get messagesEmailSent => 'Email sent';

  @override
  String get messagesFlutterHideMessage => 'Hide message';

  @override
  String messagesFlutterProblems(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problems',
      one: '$count problem',
    );
    return '$_temp0';
  }

  @override
  String get messagesFlutterShowMessage => 'Show message';

  @override
  String messagesFrom(Object name, Object date) {
    return 'From $name · $date';
  }

  @override
  String get messagesInclMainGroup => 'incl. main group';

  @override
  String get messagesIsSending => 'Message is being sent';

  @override
  String get messagesListLoadFailed => 'Messages could not be loaded';

  @override
  String get messagesLoadFailed => 'Message could not be loaded';

  @override
  String get messagesMessage => 'Message';

  @override
  String get messagesMessages => 'Messages';

  @override
  String get messagesNewMessage => 'New message';

  @override
  String get messagesNoAccount => 'No app account';

  @override
  String get messagesNoAccountNoEmail => 'No app account, no email';

  @override
  String get messagesNoEmail => 'No email';

  @override
  String get messagesNoPeopleView => 'No people in this view.';

  @override
  String get messagesNone => 'No messages yet';

  @override
  String get messagesNoneHint =>
      'Inform your group with a message and see right away who has read it.';

  @override
  String get messagesNotAvailable =>
      'This message no longer exists or you have no access to it.';

  @override
  String get messagesOnlyGroups => 'Only certain groups';

  @override
  String messagesOpenCount(Object count) {
    return 'Open $count';
  }

  @override
  String get messagesOpenedEstimate =>
      '\"Opened\" for emails is an estimate: some mail apps preload images, others block them.';

  @override
  String get messagesOverview => 'Overview';

  @override
  String messagesProblemsCount(Object count) {
    return 'Problems $count';
  }

  @override
  String get messagesPush => 'Push';

  @override
  String messagesPushCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people have',
      one: '$count person has',
    );
    return '$_temp0 notifications enabled';
  }

  @override
  String get messagesPushDelivered => 'push/Telegram delivered';

  @override
  String get messagesPushFailed => 'Push failed';

  @override
  String get messagesPushOff => 'Push off';

  @override
  String get messagesPushTelegram => 'Push / Telegram';

  @override
  String messagesReadAt(Object time) {
    return '✓ Read $time';
  }

  @override
  String messagesReadCount(Object count) {
    return 'Read $count';
  }

  @override
  String get messagesReadInApp => 'read in the app';

  @override
  String messagesReadOf(Object read, Object total) {
    return '$read of $total read';
  }

  @override
  String get messagesRecipients => 'Recipients';

  @override
  String messagesRecipientsSummary(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return '<strong>$_temp0</strong> will receive this message.';
  }

  @override
  String get messagesRetry => 'Try again';

  @override
  String get messagesSend => 'Send';

  @override
  String get messagesSendConfirm => 'Send message?';

  @override
  String messagesSendConfirmMessage(Object title, num count, Object channels) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return '\"$title\" goes to $_temp0 ($channels). This cannot be undone.';
  }

  @override
  String get messagesSendFailed => 'Sending failed, please try again.';

  @override
  String get messagesSendVia => 'Send via';

  @override
  String get messagesSending => 'Sending …';

  @override
  String get messagesSendingNow => 'Sending …';

  @override
  String get messagesSent => 'Sent';

  @override
  String get messagesStillSending => 'Still sending. Pull down to refresh.';

  @override
  String get messagesTelegram => 'Telegram';

  @override
  String get messagesTitle => 'Title';

  @override
  String get messagesTitlePlaceholder =>
      'e.g. Saturday\'s rehearsal is cancelled';

  @override
  String messagesToPeople(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return 'to $_temp0';
  }

  @override
  String get messagesUnreachable => 'Unreachable';

  @override
  String messagesUnreachableSummary(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people can\'t be reached on any channel and only see',
      one: '$count person can\'t be reached on any channel and only sees',
    );
    return '$_temp0 the message when they open the app.';
  }

  @override
  String get messagesUnread => 'Unread';

  @override
  String messagesViaEmail(Object count) {
    return '$count by email';
  }

  @override
  String messagesViaPush(Object count) {
    return '$count via push/Telegram';
  }

  @override
  String get messagesWriteFirst => 'Write first message';

  @override
  String get navClose => 'Close menu';

  @override
  String get navCollapse => 'Collapse sidebar';

  @override
  String get navExpand => 'Expand sidebar';

  @override
  String get navGroupAccount => 'Account';

  @override
  String get navGroupAdmin => 'Administration';

  @override
  String get navGroupOverview => 'Overview';

  @override
  String get navGroupTeam => 'Team';

  @override
  String navInstances(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instances',
      one: '$count instance',
    );
    return '$_temp0';
  }

  @override
  String get navLabel => 'Main navigation';

  @override
  String get navShortcut => 'Ctrl/⌘ + B';

  @override
  String get notifAnnouncements => 'Announcements';

  @override
  String get notifAnnouncementsHelper =>
      'Messages from admins and responsibles of your instance';

  @override
  String get notifAppUpdates => 'App updates';

  @override
  String get notifAppUpdatesHelper =>
      'Get notified about app updates as soon as they are available';

  @override
  String get notifBirthdays => 'Birthdays';

  @override
  String get notifBirthdaysHelper =>
      'Get a notification every day at 8:00 if someone has a birthday today';

  @override
  String get notifBothChannels => 'Both channels at once';

  @override
  String get notifBothChannelsHelper =>
      'Push and Telegram are sent in parallel, not just as a fallback.';

  @override
  String get notifChecklist => 'Checklist reminders';

  @override
  String get notifChecklistHelper =>
      'Get reminders for due to-dos in your checklist. Only possible if you are responsible for a group.';

  @override
  String get notifConnect => 'Connect';

  @override
  String get notifDisconnect => 'Disconnect';

  @override
  String get notifDisconnectConfirm => 'Do you really want to disconnect?';

  @override
  String get notifDisconnectHint =>
      'The connection can be restored at any time';

  @override
  String get notifDuties => 'Duties';

  @override
  String get notifDutiesHelper =>
      'When you are assigned to a duty, reminded to confirm, or someone is needed to step in. Urgent requests still come through.';

  @override
  String get notifEnable => 'Enable notifications';

  @override
  String get notifEventReminders => 'Event reminders';

  @override
  String get notifFlutterConfigNotFound => 'Configuration not found';

  @override
  String notifFlutterLoadFailed(Object error) {
    return 'Error while loading: $error';
  }

  @override
  String get notifFlutterTelegramLinkFailed =>
      'The Telegram link could not be created. Please try again later.';

  @override
  String get notifFlutterTelegramLinkHint =>
      'Tap “Start” in Telegram. The link is valid for 15 minutes and only once.';

  @override
  String get notifFlutterTelegramLinkOpen => 'Open Telegram';

  @override
  String get notifFlutterTelegramLinkRateLimited =>
      'You just created several Telegram links. Please wait a few minutes.';

  @override
  String get notifFlutterTelegramLinkTitle => 'Connect Telegram';

  @override
  String get notifFlutterTelegramOpenFailed => 'Could not open Telegram';

  @override
  String get notifFlutterUpdateFailed => 'Error updating the configuration';

  @override
  String get notifFlutterUserIdCopied => 'User ID copied';

  @override
  String get notifLinked => 'Account linked';

  @override
  String get notifLiveActivity => 'Running run sheet';

  @override
  String get notifLiveActivityHelper =>
      'Shows the current item of a running run sheet on the lock screen.';

  @override
  String get notifLiveActivityHelperIos =>
      'Shows the current item of a running run sheet on the lock screen and in the Dynamic Island.';

  @override
  String get notifNewProblemCases => 'New problem cases';

  @override
  String get notifNewRegistrations => 'New registrations';

  @override
  String get notifPush => 'Push notifications';

  @override
  String get notifPushPreferred =>
      'Push is preferred. Telegram is only used as a fallback if push cannot be delivered.';

  @override
  String get notifResponsibleOnly =>
      'Only possible if you are responsible for a group.';

  @override
  String get notifSignIns => 'Sign-ups';

  @override
  String get notifSignOuts => 'Sign-outs';

  @override
  String get notifTasks => 'Task reminders';

  @override
  String get notifTasksHelper =>
      'Get reminders 2 days before tasks you are responsible for are due.';

  @override
  String get notifTelegram => 'Telegram link';

  @override
  String get notifTenantSettings => 'Instance settings';

  @override
  String get notifTitle => 'Notifications';

  @override
  String get notifUserId => 'User ID';

  @override
  String get openFileLinkFailed => 'The link could not be opened.';

  @override
  String get openFileNoTenantAccess => 'You have no access to this instance.';

  @override
  String get orgAppearancePlans => 'Appearance & plans';

  @override
  String get orgAreaAllDay => 'All day';

  @override
  String get orgAreaAllEvents => 'All events';

  @override
  String get orgAreaAllGroups => 'All groups';

  @override
  String get orgAreaBackToGroups => 'To my groups';

  @override
  String get orgAreaDayNone => 'No events on this day.';

  @override
  String get orgAreaEventByTypeHidden => 'Like the event type: hidden';

  @override
  String get orgAreaEventByTypeShown => 'Like the event type: shown';

  @override
  String get orgAreaEventOwn => 'Set for this event';

  @override
  String get orgAreaEventSection => 'Organisation';

  @override
  String get orgAreaEventShow => 'Show in the organisation';

  @override
  String orgAreaEventsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
      zero: 'no events',
    );
    return '$_temp0';
  }

  @override
  String orgAreaExportCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events in this period',
      one: '1 event in this period',
      zero: 'No events in this period',
    );
    return '$_temp0';
  }

  @override
  String get orgAreaExportFailed => 'The PDF could not be created.';

  @override
  String get orgAreaExportFormat => 'Format';

  @override
  String get orgAreaExportMonth => 'Month';

  @override
  String get orgAreaExportPrint => 'Print';

  @override
  String get orgAreaExportShare => 'Share PDF';

  @override
  String get orgAreaExportTypes => 'Event types';

  @override
  String get orgAreaExportYear => 'Year';

  @override
  String get orgAreaFormatMonth => 'Month overview';

  @override
  String get orgAreaFormatMonthHint => 'Calendar page, A4 landscape';

  @override
  String get orgAreaFormatYearGrid => 'Year planner as grid';

  @override
  String get orgAreaFormatYearGridHint => '12 months on one page, A3 landscape';

  @override
  String get orgAreaFormatYearList => 'Year planner as list';

  @override
  String get orgAreaFormatYearListHint => 'All events by month, A4 portrait';

  @override
  String get orgAreaGroupNoNext => 'No events planned';

  @override
  String get orgAreaGroupNotShared => 'Shares no events';

  @override
  String get orgAreaGroupRemove => 'Remove from organisation';

  @override
  String get orgAreaGroupRemoveFailed => 'Removing did not work.';

  @override
  String get orgAreaGroupRemoveMessage =>
      'The group then no longer appears in this area or in the year planner. Its leaders can link it to the organisation again later.';

  @override
  String orgAreaGroupRemoveTitle(Object name) {
    return 'Remove $name from the organisation?';
  }

  @override
  String get orgAreaGroupRemoved => 'Group removed';

  @override
  String orgAreaGroupsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return '$_temp0';
  }

  @override
  String get orgAreaGroupsManage => 'Groups of the organisation';

  @override
  String get orgAreaGroupsManageHint => 'Remove groups from the organisation';

  @override
  String get orgAreaGroupsManageIntro =>
      'If you remove a group, it keeps all its data. It just no longer belongs to an organisation.';

  @override
  String orgAreaGroupsSummary(num groups, num persons) {
    String _temp0 = intl.Intl.pluralLogic(
      groups,
      locale: localeName,
      other: '$groups groups',
      one: '1 group',
    );
    String _temp1 = intl.Intl.pluralLogic(
      persons,
      locale: localeName,
      other: '$persons people',
      one: '1 person',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get orgAreaLeads => 'Organisation leads';

  @override
  String get orgAreaLeadsAdd => 'Add';

  @override
  String get orgAreaLeadsAdded => 'Added';

  @override
  String get orgAreaLeadsEmail => 'E-mail address of the account';

  @override
  String get orgAreaLeadsFailed => 'Adding did not work.';

  @override
  String get orgAreaLeadsHint => 'Who may see this area';

  @override
  String get orgAreaLeadsIntro =>
      'Organisation leads see the events, run sheets and members with their attendance of all groups that share with the organisation. They cannot change anything there.';

  @override
  String get orgAreaLeadsInvalidEmail => 'Please enter an e-mail address.';

  @override
  String get orgAreaLeadsManage => 'Organisation leads';

  @override
  String get orgAreaLeadsNotFound =>
      'There is no account with this e-mail address.';

  @override
  String get orgAreaLeadsRemove => 'Remove';

  @override
  String get orgAreaLeadsRemoveFailed =>
      'Removing did not work. One person must remain.';

  @override
  String orgAreaMemberDetailCounts(Object excused, Object absent) {
    return 'Excused $excused · Absent $absent';
  }

  @override
  String get orgAreaMemberDetailHint =>
      'Past events count if their event type counts towards the average.';

  @override
  String orgAreaMemberDetailJoined(Object date) {
    return 'Member since $date';
  }

  @override
  String orgAreaMemberDetailLast(Object date) {
    return 'Last there: $date';
  }

  @override
  String get orgAreaMemberDetailNoEvents =>
      'No counted events in the last 12 months.';

  @override
  String get orgAreaMemberDetailPaused => 'Paused';

  @override
  String get orgAreaMemberDetailPeriod => 'Attendance over the last 12 months';

  @override
  String orgAreaMemberDetailRateOf(Object attended, num total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total events',
      one: '1 event',
    );
    return '$attended of $_temp0';
  }

  @override
  String get orgAreaMemberSearch => 'Search name';

  @override
  String get orgAreaMembers => 'Members';

  @override
  String orgAreaMembersCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String orgAreaMembersMore(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more people: refine the search',
      one: '1 more person: refine the search',
    );
    return '$_temp0';
  }

  @override
  String get orgAreaMembersNone => 'No people found.';

  @override
  String get orgAreaMembersPrivacy =>
      'Shown are name, group, voice or instrument, role and attendance. Contact details stay in the groups.';

  @override
  String get orgAreaMonthNone => 'No events in this month.';

  @override
  String get orgAreaNextDays => 'Next days';

  @override
  String get orgAreaNextMonth => 'Next month';

  @override
  String get orgAreaNextNone => 'No further events in the next two weeks.';

  @override
  String get orgAreaNextPeriod => 'Next';

  @override
  String get orgAreaNoAccess =>
      'Only the organisation leads of this organisation can see this area.';

  @override
  String get orgAreaNoAccessTitle => 'No access';

  @override
  String get orgAreaNoPlan => 'No run sheet';

  @override
  String get orgAreaNoPlanHint =>
      'This event has no run sheet. Only the group itself can change it.';

  @override
  String get orgAreaPdfColDate => 'Date';

  @override
  String get orgAreaPdfColGroup => 'Group';

  @override
  String get orgAreaPdfColPlace => 'Place';

  @override
  String get orgAreaPdfColTime => 'Time';

  @override
  String get orgAreaPdfColTitle => 'Event';

  @override
  String get orgAreaPdfEmpty => 'No events in this period.';

  @override
  String orgAreaPdfFileMonth(Object name, Object month) {
    return '$name events $month';
  }

  @override
  String orgAreaPdfFileYear(Object name, Object year) {
    return '$name year planner $year';
  }

  @override
  String orgAreaPdfMore(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more',
      one: '+1 more',
    );
    return '$_temp0';
  }

  @override
  String orgAreaPdfSubtitle(Object name) {
    return 'Events of all groups of $name';
  }

  @override
  String orgAreaPdfWithout(Object types) {
    return 'without $types';
  }

  @override
  String orgAreaPdfYearTitle(Object year) {
    return 'Year planner $year';
  }

  @override
  String orgAreaPersonsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String orgAreaPlanPoints(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get orgAreaPrevMonth => 'Previous month';

  @override
  String get orgAreaPrevPeriod => 'Back';

  @override
  String get orgAreaShareGroup => 'Show in the organisation';

  @override
  String get orgAreaShareGroupHint =>
      'Events, run sheets and member list of this group';

  @override
  String orgAreaShareIntro(Object org, Object group) {
    return 'Organisation leads of $org see the events, run sheets and members of $group with their attendance, read-only. They do not see single responses, notes or contact details.';
  }

  @override
  String get orgAreaShareRowHint => 'What the organisation leads see';

  @override
  String get orgAreaShareSaveFailed => 'Saving did not work.';

  @override
  String get orgAreaShareTitle => 'Organisation overview';

  @override
  String get orgAreaShareTypeHidden => 'Not shown in the organisation';

  @override
  String get orgAreaShareTypes => 'Event types';

  @override
  String get orgAreaShareTypesHint =>
      'Hide rehearsals, for example, to keep the year planner clear. Switch single events in the event under “Edit”.';

  @override
  String get orgAreaSwitchGroups => 'Groups';

  @override
  String orgAreaSwitchHint(Object name) {
    return 'Organisation $name. Tap to switch to a group.';
  }

  @override
  String get orgAreaSwitchSection => 'Organisation';

  @override
  String orgAreaSwitchSubtitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Overview of $count groups',
      one: 'Overview of 1 group',
    );
    return '$_temp0';
  }

  @override
  String get orgAreaTabEvents => 'Events';

  @override
  String get orgAreaTabExport => 'Export';

  @override
  String get orgAreaTabGroups => 'Groups';

  @override
  String get orgAreaTabToday => 'Today';

  @override
  String orgAreaTodayEyebrow(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Today in the organisation · $count events',
      one: 'Today in the organisation · 1 event',
      zero: 'Today in the organisation',
    );
    return '$_temp0';
  }

  @override
  String get orgAreaTodayNone => 'No group has an event today.';

  @override
  String get orgAreaViewList => 'List';

  @override
  String get orgAreaViewMonth => 'Month';

  @override
  String get orgChoose => 'Select';

  @override
  String get orgCreate => 'Create organisation';

  @override
  String get orgCreateNew => 'Create new organisation';

  @override
  String get orgCreateOrLink => 'Create / link organisation';

  @override
  String get orgCreated => 'The organisation was created.';

  @override
  String get orgDisable => 'Disable';

  @override
  String get orgDisableSync => 'Disable sync?';

  @override
  String get orgDisableSyncMessage =>
      'The pieces of this instance will then be empty until own pieces are created. History entries pointing to pieces of the source instance can no longer be resolved.';

  @override
  String get orgFieldsAddOption => 'Please add at least one option.';

  @override
  String get orgFieldsApplyChanges => 'Apply changes';

  @override
  String get orgFieldsFlutterClearDefault => 'Remove default value';

  @override
  String get orgFieldsFlutterFirstOptionDefault =>
      'The first option is the default value';

  @override
  String get orgFieldsIntro =>
      'These fields and their values are shared for the same person across all instances of the organisation.';

  @override
  String get orgFieldsInvalid => 'Invalid organisation fields.';

  @override
  String get orgFieldsNameExists => 'A field with this name already exists.';

  @override
  String orgFieldsNeedsOptions(Object name) {
    return 'The selection field “$name” needs options.';
  }

  @override
  String get orgFieldsNone =>
      'No organisation-wide fields have been added yet.';

  @override
  String get orgFieldsSaved => 'Organisation fields saved.';

  @override
  String get orgFieldsTitle => 'Person fields';

  @override
  String orgFlutterFieldCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fields',
      one: '$count field',
    );
    return '$_temp0';
  }

  @override
  String get orgFlutterNoFields => 'No fields';

  @override
  String get orgFlutterUnlinkFailed => 'Error while unlinking';

  @override
  String get orgGaBeamerFiles => 'Projector files in the run sheet';

  @override
  String get orgGaBeamerFilesHint =>
      'Shows “Projector file needed” on every item of org plans.';

  @override
  String get orgGaCopied => 'Key copied';

  @override
  String get orgGaCopy => 'Copy';

  @override
  String get orgGaCreateKey => 'Create connection key';

  @override
  String get orgGaHint =>
      'Only for FECG Speyer and FECG Schwegenheim. A new key ends the old connection.';

  @override
  String orgGaKeyActive(Object hint) {
    return 'Key active, ends in …$hint';
  }

  @override
  String get orgGaKeyHeader => 'Connection key';

  @override
  String get orgGaKeyMessage =>
      'Only visible now. Enter it in the Gemeinde App under More › Run sheets.';

  @override
  String get orgGaNoKey => 'Not connected to the Gemeinde App yet';

  @override
  String get orgGaRenewButton => 'Renew';

  @override
  String get orgGaRenewKey => 'Renew key';

  @override
  String get orgGaRenewMessage =>
      'The old key stops working. You need to enter the new one in the Gemeinde App.';

  @override
  String get orgGemeindeApp => 'Gemeinde App';

  @override
  String get orgHandover => 'Handover';

  @override
  String get orgLinkPersonsHint => 'Connect people from different instances';

  @override
  String get orgNamePh => 'Enter name...';

  @override
  String get orgNoneAdminOnly =>
      'This instance is not assigned to an organisation. Only administrators can manage organisations.';

  @override
  String get orgNoneIntro =>
      'Create a new organisation or link this instance to an existing one to connect people across the organisation and share plans.';

  @override
  String get orgNoneLinked => 'No organisation linked';

  @override
  String get orgNoneOwnSongs => 'None (own pieces)';

  @override
  String get orgOrgPlans => 'Org plans';

  @override
  String get orgPersonFields => 'Person fields';

  @override
  String get orgPersonFieldsHint =>
      'Manage fields and values for linked people together';

  @override
  String get orgPersons => 'People';

  @override
  String get orgPleaseSelect => 'Please select an organisation.';

  @override
  String get orgRename => 'Rename organisation';

  @override
  String get orgRenamed => 'Organisation renamed';

  @override
  String get orgSelect => 'Select organisation';

  @override
  String get orgSelected => 'The organisation was selected.';

  @override
  String get orgSongSync => 'Piece sync';

  @override
  String get orgSongSyncIntro =>
      'Use the pieces of another instance. All changes are saved there.';

  @override
  String get orgSongsAlreadyOwn => 'Already yours';

  @override
  String orgSongsCopiedFrom(Object tenant, Object date) {
    return 'Copied from $tenant on $date';
  }

  @override
  String orgSongsCopiedTo(Object name, Object tenant) {
    return '\"$name\" was copied to $tenant.';
  }

  @override
  String get orgSongsCopyAsNew => 'Copy as new piece';

  @override
  String get orgSongsCopyHint =>
      'Files are copied and then belong to the target instance. Missing categories are created. Extra fields are copied if the target has fields with the same name.';

  @override
  String get orgSongsCopyIntoExisting => 'Copy into existing piece';

  @override
  String orgSongsCurrentValue(Object value) {
    return 'In target: $value';
  }

  @override
  String orgSongsDuplicateWarning(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The target already has $count pieces with this name.',
      one: 'The target already has a piece with this name.',
    );
    return '$_temp0';
  }

  @override
  String get orgSongsEntryHint =>
      'Find pieces from other instances and copy them';

  @override
  String get orgSongsExistingSong => 'Piece';

  @override
  String get orgSongsFieldBeamer => 'Projector file';

  @override
  String get orgSongsFieldCategories => 'Categories';

  @override
  String get orgSongsFieldChoirSolo => 'Scoring';

  @override
  String get orgSongsFieldDifficulty => 'Difficulty';

  @override
  String get orgSongsFields => 'Copy fields';

  @override
  String orgSongsFileCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '$count file',
    );
    return '$_temp0';
  }

  @override
  String get orgSongsFileExists =>
      'A file with this name is already in the piece';

  @override
  String orgSongsFiles(Object selected, Object total) {
    return 'Files ($selected of $total)';
  }

  @override
  String orgSongsFromTenant(Object tenant) {
    return 'from $tenant';
  }

  @override
  String get orgSongsMenuEntry => 'Search in organisation';

  @override
  String orgSongsMergedInto(Object name, Object tenant) {
    return '\"$name\" was copied into the existing piece in $tenant.';
  }

  @override
  String get orgSongsModeExisting => 'Copy into existing piece';

  @override
  String get orgSongsModeNew => 'Create as new piece';

  @override
  String get orgSongsNoPermission =>
      'Only admins and responsible persons of an instance linked to an organisation can search pieces across the organisation.';

  @override
  String get orgSongsNoResults => 'No pieces found.';

  @override
  String get orgSongsNoTargets =>
      'You are not admin or responsible in any other instance you could copy this piece into.';

  @override
  String get orgSongsNumber => 'Number';

  @override
  String get orgSongsNumberTaken =>
      'This number is already used in the target.';

  @override
  String get orgSongsOnlyWithFiles => 'Only with files';

  @override
  String get orgSongsOverwriteConfirm => 'Overwrite';

  @override
  String get orgSongsOverwriteHeader => 'Overwrite values?';

  @override
  String orgSongsOverwriteMessage(Object fields) {
    return 'These fields already have a value in the target and will be overwritten: $fields';
  }

  @override
  String get orgSongsPrefix => 'Prefix';

  @override
  String orgSongsResultCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '$count result',
    );
    return '$_temp0';
  }

  @override
  String orgSongsSearchFailed(Object error) {
    return 'Search failed: $error';
  }

  @override
  String get orgSongsSearchPh => 'Name or number';

  @override
  String get orgSongsSection => 'Pieces';

  @override
  String get orgSongsSelectAll => 'All';

  @override
  String get orgSongsSelectNone => 'None';

  @override
  String orgSongsSourceGroup(Object group) {
    return 'There: $group';
  }

  @override
  String orgSongsSyncedTarget(Object tenant, Object library) {
    return '$tenant uses the pieces of $library. The piece will be saved there.';
  }

  @override
  String get orgSongsTarget => 'Target';

  @override
  String get orgSongsTargetGroup => 'Group in target';

  @override
  String orgSongsTargetLoadFailed(Object error) {
    return 'Could not load the target instance: $error';
  }

  @override
  String get orgSongsTargetMissing => 'The target piece was not found.';

  @override
  String get orgSongsTitle => 'Search pieces in the organisation';

  @override
  String orgSongsUseNextFree(Object number) {
    return 'Tap to use the next free number: $number';
  }

  @override
  String get orgSongsWithChoir => 'with choir';

  @override
  String get orgSongsWithSolo => 'with solo';

  @override
  String get orgSourceTenant => 'Source instance';

  @override
  String get orgSyncSaved => 'Piece sync saved.';

  @override
  String get orgTapRename => 'Tap to rename';

  @override
  String get orgTemplatesAddTemplate => 'Add template';

  @override
  String get orgTemplatesDefaultFields => 'Default fields';

  @override
  String get orgTemplatesDefaultFieldsHint =>
      'Default fields appear in the planning menu as quick-add fields for all instances of the organisation.';

  @override
  String orgTemplatesDuration(Object h, Object m) {
    return '$h h $m min';
  }

  @override
  String orgTemplatesDurationH(Object h) {
    return '$h h';
  }

  @override
  String orgTemplatesEndApprox(Object time) {
    return 'Ends approx. $time';
  }

  @override
  String get orgTemplatesEnterFieldName => 'Please enter a field name.';

  @override
  String get orgTemplatesEnterName => 'Please enter a name.';

  @override
  String get orgTemplatesFieldName => 'Field name';

  @override
  String get orgTemplatesFieldNamePh => 'Field name...';

  @override
  String get orgTemplatesMinutes => 'Minutes';

  @override
  String get orgTemplatesNoDefaultFields => 'No default fields yet';

  @override
  String get orgTemplatesNoTemplates => 'No templates yet';

  @override
  String get orgTemplatesPerformerOptPh => 'Performer (optional)...';

  @override
  String get orgTemplatesRenameTemplate => 'Rename template';

  @override
  String get orgTemplatesSongPlaceholder => 'Piece placeholder';

  @override
  String get orgTemplatesTemplateNamePh => 'Template name...';

  @override
  String get orgTemplatesTemplates => 'Templates';

  @override
  String get orgTemplatesTemplatesHint =>
      'Templates can be applied to the programme with one tap while planning; they replace the current run sheet.';

  @override
  String get orgTemplatesTitle => 'Plan templates & fields';

  @override
  String get orgTenants => 'Instances';

  @override
  String get orgThisTenant => 'This instance';

  @override
  String get orgTitle => 'Organisation';

  @override
  String get orgUnlink => 'Unlink organisation from instance?';

  @override
  String get orgUnlinkButton => 'Unlink';

  @override
  String orgUnlinkMessage(Object name) {
    return 'Do you really want to unlink the organisation “$name” from the instance?';
  }

  @override
  String get orgUnlinkTenant => 'Unlink instance';

  @override
  String get orgUnlinked => 'The organisation was unlinked from the instance.';

  @override
  String get orgValidName => 'Please enter a valid name.';

  @override
  String get parentRegisterAddChild => 'Add another child';

  @override
  String get parentRegisterChange => 'Change';

  @override
  String get parentRegisterChild => 'My child';

  @override
  String get parentRegisterChildBirthDateRequired =>
      'Please enter the date of birth for each child.';

  @override
  String get parentRegisterChildHint =>
      'I am a parent, also for several children';

  @override
  String get parentRegisterChildNameRequired =>
      'Please enter first and last name for each child.';

  @override
  String parentRegisterChildOf(Object name) {
    return 'Child of $name';
  }

  @override
  String parentRegisterChildTitle(Object number) {
    return 'Child $number';
  }

  @override
  String parentRegisterFinish(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Register $count children',
      one: 'Register child',
    );
    return '$_temp0';
  }

  @override
  String get parentRegisterForChild => 'Registering: my child';

  @override
  String get parentRegisterForSelf => 'Registering: myself';

  @override
  String get parentRegisterInviteByEmail => 'Invite by email';

  @override
  String parentRegisterMemberBlocked(Object role) {
    return 'You are already in this group with this account ($role). You can\'t register a child with it. Please tell the leaders or register the child with another account.';
  }

  @override
  String get parentRegisterMemberBlockedTitle =>
      'Not possible with this account';

  @override
  String get parentRegisterParentData => 'Your details (parent)';

  @override
  String get parentRegisterRemoveChild => 'Remove child';

  @override
  String get parentRegisterReviewParent => 'Parent';

  @override
  String parentRegisterReviewParentHint(Object name) {
    return 'When you accept, $name gets access as a parent and sees the child\'s events.';
  }

  @override
  String parentRegisterReviewParentMemberHint(Object name, Object role) {
    return '$name is already in this group ($role). One account is not member and parent at once: the child is accepted but not linked to this account.';
  }

  @override
  String get parentRegisterSelf => 'Myself';

  @override
  String get parentRegisterSelfHint => 'I play or sing myself';

  @override
  String get parentRegisterShareButton => 'Share sign-up link';

  @override
  String get parentRegisterSuccessNewPending =>
      'Your account has been created and the registration is waiting for approval by the leaders. Please confirm your email. Once you are approved, you will see your children\'s events in the app and can sign them in and out.';

  @override
  String get parentRegisterSuccessPending =>
      'The registration is waiting for approval by the leaders. Once you are approved, you will see your children\'s events in the app and can sign them in and out.';

  @override
  String get parentRegisterWhoTitle => 'Who would you like to register?';

  @override
  String get peopleActivate => 'Activate';

  @override
  String get peopleActivating => 'Activating...';

  @override
  String get peopleActiveAgain => 'Person active again';

  @override
  String get peopleActivePeople => 'Active people';

  @override
  String peopleAgeShort(Object date, Object age) {
    return '$date ($age yrs)';
  }

  @override
  String peopleAgeYears(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '$count year',
    );
    return '$_temp0';
  }

  @override
  String peopleAndMore(Object count) {
    return '… and $count more';
  }

  @override
  String get peopleArchive => 'Archive';

  @override
  String peopleArchiveTitle(Object name) {
    return 'Archive $name';
  }

  @override
  String get peopleAttendance => 'Attendance';

  @override
  String get peopleAttendanceAsc => 'Attendance ↑';

  @override
  String get peopleAttendanceDesc => 'Attendance ↓';

  @override
  String get peopleBirthday => 'Date of birth';

  @override
  String get peopleBirthdayAsc => 'Date of birth ↑';

  @override
  String get peopleBirthdayDesc => 'Date of birth ↓';

  @override
  String get peopleBirthdayToday => 'Birthday today';

  @override
  String peopleBirthdaysToday(Object count) {
    return '$count birthdays today';
  }

  @override
  String get peopleBulkEdit => 'Bulk edit';

  @override
  String get peopleBulkEditHint =>
      'Choose a field to edit its values for all people.';

  @override
  String get peopleCandidate => 'Candidate';

  @override
  String get peopleCandidates => 'Candidates';

  @override
  String get peopleCannotRemoveSelf => 'You can\'t remove yourself!';

  @override
  String get peopleCannotUndoExcl => 'This action cannot be undone!';

  @override
  String get peopleCheckingData => 'Checking data...';

  @override
  String get peopleChooseField => 'Choose field';

  @override
  String get peopleChooseFieldPlaceholder => 'Choose field...';

  @override
  String get peopleChooseFile => 'Choose file';

  @override
  String get peopleChooseGroupPlaceholder => 'Choose group...';

  @override
  String get peopleChooseInstance => 'Choose instance';

  @override
  String get peopleCreateAccounts => 'Create accounts';

  @override
  String get peopleCreateAccountsHint =>
      'User accounts are created for people with an email address and invitation emails are sent.';

  @override
  String get peopleCurrent => 'Current';

  @override
  String get peopleDemoUnavailable =>
      'This feature is not available in demo mode.';

  @override
  String get peopleDownloadTemplate => 'Download template';

  @override
  String peopleDuplicates(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count duplicates',
      one: '$count duplicate',
    );
    return '$_temp0';
  }

  @override
  String get peopleEmail => 'Email';

  @override
  String get peopleEnterValue => 'Enter value';

  @override
  String peopleErrorAt(Object tenant, Object error) {
    return 'Error at $tenant: $error';
  }

  @override
  String get peopleExtraFields => 'Additional fields';

  @override
  String peopleFailedCount(Object count) {
    return '$count failed.';
  }

  @override
  String peopleFaulty(Object count) {
    return '$count with errors';
  }

  @override
  String get peopleFileEmpty => 'The file contains no data.';

  @override
  String peopleFileRows(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows',
      one: '$count row',
    );
    return '$_temp0';
  }

  @override
  String get peopleFileUnreadable => 'The file could not be read.';

  @override
  String get peopleFilter => 'Filter';

  @override
  String get peopleFiltersNoMatch => 'The active filters have no results.';

  @override
  String get peopleFirstName => 'First name';

  @override
  String get peopleFlutterAgeFrom => 'From';

  @override
  String get peopleFlutterAgeSuffix => 'y';

  @override
  String get peopleFlutterAgeTo => 'To';

  @override
  String get peopleFlutterAttention => 'Attention';

  @override
  String peopleFlutterBulkUpdated(Object count) {
    return '$count person(s) updated';
  }

  @override
  String get peopleFlutterContactCall => 'Call';

  @override
  String get peopleFlutterContactMail => 'Email';

  @override
  String get peopleFlutterContactMailHint => 'Write an email';

  @override
  String get peopleFlutterContactTelegramHint => 'Message on Telegram';

  @override
  String get peopleFlutterContactWhatsAppHint => 'Message on WhatsApp';

  @override
  String get peopleFlutterCreateAnyway => 'Create anyway';

  @override
  String get peopleFlutterDefaultView => 'Default';

  @override
  String get peopleFlutterDeselectAll => 'Clear selection';

  @override
  String peopleFlutterDuplicateMessage(Object name, Object count) {
    return 'A person named \"$name\" already exists (${count}x). Create anyway?';
  }

  @override
  String peopleFlutterErrorWith(Object error) {
    return 'Error: $error';
  }

  @override
  String get peopleFlutterFirstNameRequired => 'First name is required';

  @override
  String get peopleFlutterGroupsLoadFailed => 'Could not load the groups';

  @override
  String peopleFlutterHandoverCopied(Object count) {
    return '$count players copied successfully';
  }

  @override
  String get peopleFlutterHandoverCopy => 'Copy';

  @override
  String peopleFlutterHandoverCopyConfirm(Object count, Object tenant) {
    return 'Copy $count players to \"$tenant\"?';
  }

  @override
  String get peopleFlutterHandoverCopyNote =>
      'The selected players are copied to the target instance. They stay active in this instance. App access has to be linked again in the target instance.';

  @override
  String get peopleFlutterHandoverCopyQuestion => 'Copy players?';

  @override
  String get peopleFlutterHandoverCopyTitle => 'Copy players';

  @override
  String peopleFlutterHandoverCount(Object count, Object total) {
    return '$count of $total players';
  }

  @override
  String get peopleFlutterHandoverMappingHint =>
      'Map the groups of the source instance to the groups of the target instance:';

  @override
  String get peopleFlutterHandoverMode => 'Mode';

  @override
  String get peopleFlutterHandoverModeCopy =>
      'Players are copied (stay active here)';

  @override
  String get peopleFlutterHandoverModeTransfer =>
      'Players are transferred (archived here)';

  @override
  String get peopleFlutterHandoverNoMapping => '-- Do not map --';

  @override
  String get peopleFlutterHandoverNoPermission =>
      'No permission in the target instance';

  @override
  String get peopleFlutterHandoverNoTenants => 'No other instances available';

  @override
  String get peopleFlutterHandoverNoTenantsHint =>
      'You only have access to one instance. To transfer players you need access to at least two instances.';

  @override
  String peopleFlutterHandoverPartialCopied(
    Object success,
    Object duplicate,
    Object error,
  ) {
    return '$success copied, $duplicate already present, $error failed';
  }

  @override
  String peopleFlutterHandoverPartialRequested(
    Object requested,
    Object duplicate,
    Object error,
  ) {
    return '$requested requested, $duplicate already there, $error failed';
  }

  @override
  String peopleFlutterHandoverPartialTransferred(
    Object success,
    Object duplicate,
    Object error,
  ) {
    return '$success transferred, $duplicate already present, $error failed';
  }

  @override
  String get peopleFlutterHandoverPreparing => 'Preparing transfer...';

  @override
  String peopleFlutterHandoverProgress(
    Object name,
    Object current,
    Object total,
  ) {
    return 'Transferring $name ($current/$total)...';
  }

  @override
  String peopleFlutterHandoverRequestFrom(Object tenant) {
    return 'Handover from \"$tenant\"';
  }

  @override
  String peopleFlutterHandoverRequestHint(Object tenant) {
    return '\"$tenant\" would like to hand this person over to you. \"Accept\" gives them access here.';
  }

  @override
  String get peopleFlutterHandoverRequestKeeps =>
      'They stay active there as well.';

  @override
  String get peopleFlutterHandoverRequestMoves =>
      'They move here completely and are archived there.';

  @override
  String peopleFlutterHandoverRequestNoteMove(Object tenant) {
    return 'The leads of \"$tenant\" decide whether to take them in. Only then they are archived here.';
  }

  @override
  String peopleFlutterHandoverRequestNoteStay(Object tenant) {
    return 'The leads of \"$tenant\" decide whether to take them in. Nothing changes here.';
  }

  @override
  String peopleFlutterHandoverRequestSent(num count, Object tenant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count requests sent to \"$tenant\". Its leads decide whether to take them in.',
      one:
          'Request sent to \"$tenant\". Its leads decide whether to take the person in.',
    );
    return '$_temp0';
  }

  @override
  String get peopleFlutterHandoverTargetNotFound => 'Target instance not found';

  @override
  String peopleFlutterHandoverTransferConfirm(Object count, Object tenant) {
    return 'Transfer $count players to \"$tenant\"? The players will be archived in this instance. This cannot be undone.';
  }

  @override
  String get peopleFlutterHandoverTransferNote =>
      'The selected players are transferred to the target instance and archived in this instance. Their account and the events already created stay here.';

  @override
  String get peopleFlutterHandoverTransferQuestion => 'Transfer players?';

  @override
  String get peopleFlutterHandoverTransferTitle => 'Transfer players';

  @override
  String peopleFlutterHandoverTransferred(Object count) {
    return '$count players transferred successfully';
  }

  @override
  String get peopleFlutterHandoverTransferring => 'Transferring...';

  @override
  String get peopleFlutterHint => 'Note';

  @override
  String peopleFlutterImportNotAssigned(Object name, Object error) {
    return '$name: saved, but not added to the events ($error)';
  }

  @override
  String get peopleFlutterLastNameRequired => 'Last name is required';

  @override
  String get peopleFlutterListLoadFailed =>
      'The list of people could not be loaded.';

  @override
  String get peopleFlutterLoadFailed => 'Loading failed';

  @override
  String get peopleFlutterNotesHint => 'Additional information...';

  @override
  String peopleFlutterOptional(Object label) {
    return '$label (optional)';
  }

  @override
  String peopleFlutterPausedToast(Object name) {
    return '$name was paused';
  }

  @override
  String get peopleFlutterPossibleDuplicate => 'Possible duplicate';

  @override
  String get peopleFlutterSaveOrder => 'Save order';

  @override
  String peopleFlutterSelectedCount(Object count) {
    return '$count selected';
  }

  @override
  String peopleFlutterTransferCount(Object count) {
    return 'Transfer $count';
  }

  @override
  String get peopleFlutterTransferPeople => 'Transfer people';

  @override
  String get peopleFromToday => 'From today';

  @override
  String get peopleFullName => 'Name (first and last)';

  @override
  String get peopleGroup => 'Group';

  @override
  String get peopleGroupPlaceholder => 'Group...';

  @override
  String get peopleIgnore => 'Ignore';

  @override
  String peopleImportCount(Object count) {
    return 'Import $count';
  }

  @override
  String get peopleImportIntro =>
      'Import people from an Excel (.xlsx/.xls) or CSV file. The first row must contain column headers. The easiest way is to download the template and fill it in.';

  @override
  String get peopleImportPeople => 'Import people';

  @override
  String peopleImportProgress(Object done, Object total) {
    return '$done / $total imported...';
  }

  @override
  String peopleImportedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people imported.',
      one: '$count person imported.',
    );
    return '$_temp0';
  }

  @override
  String get peopleInstruments => 'Instruments';

  @override
  String get peopleJoinAsc => 'Joining date ↑';

  @override
  String get peopleJoinDesc => 'Joining date ↓';

  @override
  String get peopleJoined => 'Joined';

  @override
  String get peopleLastName => 'Last name';

  @override
  String get peopleLeaveDate => 'Leaving date';

  @override
  String get peopleMapNames => 'Please map columns for first and last name.';

  @override
  String get peopleMappingIntro =>
      'Map the columns of your file to the person fields. First and last name (or a combined name column) are required.';

  @override
  String get peopleMappingMissing =>
      'Please map columns for first and last name (or a combined name column).';

  @override
  String get peopleMembers => 'Members';

  @override
  String get peopleMembersLoadFailed => 'Could not load members.';

  @override
  String get peopleNew => 'New';

  @override
  String get peopleNewPlayers => 'New players';

  @override
  String get peopleNextBirthday => 'Next birthday';

  @override
  String get peopleNoChanges => 'No changes';

  @override
  String get peopleNoEndDate => 'No end date chosen';

  @override
  String get peopleNoGroupAssigned => 'Without group';

  @override
  String get peopleNoMembersFound => 'No members found.';

  @override
  String get peopleNoPeopleFound => 'No people found';

  @override
  String get peopleNoPeopleYet => 'No people have been added yet';

  @override
  String get peopleNoResult => 'No result';

  @override
  String get peopleNoTeacher => 'No teacher';

  @override
  String get peopleNotImported => 'People not imported';

  @override
  String get peopleNote => 'Note';

  @override
  String get peopleNotePlaceholder => 'Note...';

  @override
  String get peopleNotes => 'Notes';

  @override
  String get peopleNothingToImport => 'No people to import.';

  @override
  String get peopleOrderSaveFailed => 'Could not save the order';

  @override
  String get peopleOrderSaved => 'Order saved';

  @override
  String get peopleOtherDuties => 'Other duties';

  @override
  String get peopleOtherInstanceMember => 'Member of another instance';

  @override
  String get peoplePassportPhoto => 'Photo';

  @override
  String get peoplePause => 'Pause';

  @override
  String get peoplePauseHint =>
      'With a start date in the past, the person is also removed from past attendances from that date on. If an end date is given, the person is reactivated automatically.';

  @override
  String get peoplePauseOthers => 'Pause in other instances too?';

  @override
  String peoplePauseOthersMessage(Object name) {
    return '$name is also active in other instances. In which should they be paused too?';
  }

  @override
  String peoplePauseTitle(Object name) {
    return 'Pause $name';
  }

  @override
  String get peoplePaused => 'Paused';

  @override
  String get peoplePausedFrom => 'Paused from (optional)';

  @override
  String get peoplePausing => 'Pausing...';

  @override
  String peoplePeopleCount(Object count) {
    return 'People ($count)';
  }

  @override
  String get peoplePhone => 'Phone';

  @override
  String get peoplePhonePlaceholder => 'Phone...';

  @override
  String get peoplePreviewFailed => 'Preview failed.';

  @override
  String get peopleProblemCase => 'Problem case';

  @override
  String get peopleProblemCases => 'Problem cases';

  @override
  String get peopleRateAllTypes => 'All that count';

  @override
  String peopleRateChip(Object label) {
    return 'Rate: $label';
  }

  @override
  String get peopleRateCustom => 'Custom …';

  @override
  String get peopleRateHint =>
      'The percentages in the list and the sort by attendance use this selection.';

  @override
  String get peopleRatePeriod => 'Period';

  @override
  String get peopleRateSeason => 'Season';

  @override
  String get peopleRateThisYear => 'This year';

  @override
  String get peopleRateThreeMonths => '3 months';

  @override
  String get peopleRateTitle => 'Count attendance';

  @override
  String get peopleRateTwelveMonths => '12 months';

  @override
  String get peopleRateType => 'Event type';

  @override
  String get peopleReactivateConfirm => 'Reactivate this person?';

  @override
  String get peopleReadingFile => 'Reading file...';

  @override
  String peopleReady(Object count) {
    return '$count ready';
  }

  @override
  String get peopleReasonPlaceholder => 'Please give a reason...';

  @override
  String get peopleReasonRequired => 'Reason *';

  @override
  String get peopleRemoveConfirm => 'Really remove this person?';

  @override
  String get peopleRemoved => 'Person removed.';

  @override
  String get peopleRemoving => 'Removing person...';

  @override
  String get peopleReorder => 'Change order';

  @override
  String get peopleResetFilter => 'Reset filters';

  @override
  String peopleSaveChanges(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Save $count changes',
      one: 'Save $count change',
    );
    return '$_temp0';
  }

  @override
  String get peopleSaveFailed => 'Could not save';

  @override
  String get peopleSaving => 'Saving...';

  @override
  String get peopleSavingOrder => 'Saving order...';

  @override
  String get peopleSearchPerson => 'Search person...';

  @override
  String get peopleSetForAll => 'Set for all';

  @override
  String get peopleShowAll => 'Show all';

  @override
  String get peopleSkip => 'Skip';

  @override
  String get peopleStandardFields => 'Standard fields';

  @override
  String get peopleTeacher => 'Teacher';

  @override
  String peopleTeacherName(Object name) {
    return 'Teacher: $name';
  }

  @override
  String get peopleTestResult => 'Test result';

  @override
  String get peopleTestResultMissing => 'Test result missing';

  @override
  String peopleUnresolvedGroups(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people could not be assigned to a group.',
      one: '$count person could not be assigned to a group.',
    );
    return '$_temp0 Please check and adjust the group below. For now the main group is set.';
  }

  @override
  String get peopleVoiceLeader => 'Section leader';

  @override
  String peopleWithHint(Object count) {
    return '$count with notice';
  }

  @override
  String get peopleWithoutAccount => 'Without account';

  @override
  String get peopleWithoutTeacher => 'Without teacher';

  @override
  String get personAbsences => 'Absences';

  @override
  String personAbsencesCount(Object count) {
    return 'Absences ($count)';
  }

  @override
  String get personAccount => 'Account';

  @override
  String get personAccountBadge => 'Account';

  @override
  String get personAccountCreated => 'Account created';

  @override
  String get personAccountHelp =>
      'Once the email address has been entered, an account can be created. The user is notified by email. The password is generated automatically and sent to the email address.';

  @override
  String get personActions => 'Actions';

  @override
  String personActiveSince(Object date) {
    return 'Active again since $date';
  }

  @override
  String get personAddAbsence => 'Add absence';

  @override
  String personAddFailed(Object error) {
    return 'Could not add the person: $error';
  }

  @override
  String get personAdded => 'The person was added';

  @override
  String get personApprovePerson => 'Approve person';

  @override
  String get personApproving => 'Approving person...';

  @override
  String get personArchived => 'The person was archived';

  @override
  String personArchivedAt(Object date) {
    return 'Archived on $date';
  }

  @override
  String get personAssignMyUser => 'Assign my user';

  @override
  String get personAverage => 'Average';

  @override
  String personAverageLate(Object count) {
    return 'Average (${count}x late)';
  }

  @override
  String get personChooseEntry => 'Choose entry';

  @override
  String get personCloseSuggestions => 'Close suggestions';

  @override
  String get personCopied => 'The person was copied';

  @override
  String personCopiedAt(Object date) {
    return 'Copied on $date';
  }

  @override
  String get personCopyConfirm =>
      'Do you really want to copy this person to the other instance?';

  @override
  String personCopyFrom(Object name) {
    return 'Copy $name';
  }

  @override
  String get personCopyNotPossible => 'Copy not possible';

  @override
  String get personCopyOther => 'Copy to another instance';

  @override
  String get personCopyPerson => 'Copy person';

  @override
  String get personCreateAccountNow =>
      'Do you want to create an account for this person right away?';

  @override
  String get personDataTaken => 'The data was taken over';

  @override
  String get personDatePlaceholder => 'DD.MM.YYYY';

  @override
  String get personDecline => 'Decline';

  @override
  String get personDeclinePerson => 'Decline person';

  @override
  String get personDeclining => 'Declining person...';

  @override
  String get personDeleteAbsenceMessage =>
      'Delete this absence? Events already excused in this period are reset to \"Neutral\".';

  @override
  String get personDiscardChanges => 'Discard changes?';

  @override
  String get personDiscardChangesMessage =>
      'Do you really want to discard the unsaved changes?';

  @override
  String get personDone => 'Done';

  @override
  String get personEditName => 'Edit name';

  @override
  String get personEditPerson => 'Edit person';

  @override
  String get personEmailAdded => 'Email address added';

  @override
  String get personEmailTaken => 'Email already in use';

  @override
  String get personEmailUpdated => 'The email address was updated';

  @override
  String personEmailUsedBy(Object name) {
    return 'This email is used by $name in another instance. Take over the data?';
  }

  @override
  String get personEmailUsedMany =>
      'This email is already used in other instances. Whose data should be taken over?';

  @override
  String get personEnableVoiceLeader => 'Enable section leader';

  @override
  String get personEnterAbsence => 'Enter absence';

  @override
  String get personEnterNames => 'Please enter first and last name.';

  @override
  String get personEntryRemoveFailed => 'Could not delete the entry.';

  @override
  String get personEntryRemoved => 'Entry removed.';

  @override
  String get personExistingUserHint =>
      'If a user already exists for this email address, they are automatically added to the instance.';

  @override
  String personExistsWithEmail(Object tenant, Object email) {
    return 'A person with the email address \"$email\" already exists in the instance \"$tenant\".';
  }

  @override
  String personExistsWithName(Object tenant, Object name) {
    return 'A person named \"$name\" already exists in the instance \"$tenant\".';
  }

  @override
  String get personFlutterAbsenceDeleteFailed => 'Absence could not be deleted';

  @override
  String get personFlutterAbsenceSaveFailed => 'Absence could not be saved';

  @override
  String get personFlutterAccountCreatedMail =>
      'Account created. Password email sent.';

  @override
  String get personFlutterAllEntries => 'All entries';

  @override
  String get personFlutterApprove => 'Approve';

  @override
  String personFlutterApproveMessage(Object name) {
    return 'Approve $name as a member?';
  }

  @override
  String get personFlutterApproveQuestion => 'Approve person?';

  @override
  String get personFlutterApproved => 'Person approved';

  @override
  String get personFlutterArchiveReasonHint => 'Why is the person leaving?';

  @override
  String personFlutterAttendanceLate(Object count) {
    return 'Attendance (${count}x late)';
  }

  @override
  String personFlutterChooseLabel(Object label) {
    return 'Choose $label';
  }

  @override
  String get personFlutterChooseRange => 'Choose period';

  @override
  String get personFlutterCreateAccount => 'Create account';

  @override
  String personFlutterCreateAccountFailed(Object name, Object error) {
    return '$name - error creating the account: $error';
  }

  @override
  String personFlutterCreateAccountMessage(Object name, Object email) {
    return 'An account with the email $email will be created for $name. The person receives an email to set the password.';
  }

  @override
  String get personFlutterCreateAccountQuestion => 'Create account?';

  @override
  String get personFlutterCritical => 'Critical';

  @override
  String personFlutterDeclineMessage(Object name) {
    return '$name will be declined and archived.';
  }

  @override
  String get personFlutterDeclineReasonHint => 'Why is the person declined?';

  @override
  String get personFlutterDeclined => 'Person declined';

  @override
  String get personFlutterEmailRequiredForAccount =>
      'An email address is required to create an account.';

  @override
  String get personFlutterFrequentLate => 'Frequent late arrivals';

  @override
  String personFlutterFromSeasonStart(Object date) {
    return 'Since season start ($date)';
  }

  @override
  String get personFlutterInstrumentsHint => 'e.g. piano, guitar';

  @override
  String personFlutterLateCount(Object count, Object threshold) {
    return '$count× late (threshold: $threshold)';
  }

  @override
  String personFlutterLateUnexcusedCount(Object count, Object threshold) {
    return '$count× late without excuse (threshold: $threshold)';
  }

  @override
  String get personFlutterLinked => 'Linked';

  @override
  String get personFlutterMatchFound => 'Person found in another instance?';

  @override
  String get personFlutterMore => 'More';

  @override
  String get personFlutterNoAccountLinked =>
      'No account linked. A conductor can create an account.';

  @override
  String get personFlutterNoEmail => 'No email address';

  @override
  String get personFlutterNoHistory => 'No history';

  @override
  String get personFlutterNoNote => 'No note';

  @override
  String get personFlutterNoNotes => 'No notes';

  @override
  String get personFlutterNoPermissionArchive => 'No permission to archive';

  @override
  String get personFlutterNoPermissionCreateAccount =>
      'No permission to create accounts';

  @override
  String get personFlutterNoPermissionEdit => 'No permission to edit';

  @override
  String get personFlutterNoPermissionPause => 'No permission to pause';

  @override
  String get personFlutterNoPermissionReactivate =>
      'No permission to reactivate';

  @override
  String get personFlutterNoPermissionRoles => 'No permission to change roles';

  @override
  String get personFlutterNoPermissionUnlink =>
      'No permission to unlink accounts';

  @override
  String get personFlutterNoShiftPlan => 'No shift plan';

  @override
  String personFlutterNoneLabel(Object label) {
    return 'No $label';
  }

  @override
  String personFlutterNoneLabelMasc(Object label) {
    return 'No $label';
  }

  @override
  String get personFlutterNotAssigned => 'Not assigned';

  @override
  String get personFlutterNotFound => 'Person not found';

  @override
  String get personFlutterNotSelected => 'Not selected';

  @override
  String get personFlutterNotSpecified => 'Not specified';

  @override
  String get personFlutterNotesHint => 'Notes about the person...';

  @override
  String get personFlutterOtherDutiesHint => 'Other duties...';

  @override
  String personFlutterOtherInstancesCount(Object count) {
    return 'Other instances ($count)';
  }

  @override
  String personFlutterPausedUntil(Object date) {
    return 'Paused until $date';
  }

  @override
  String get personFlutterPending => 'Pending';

  @override
  String get personFlutterProblemSolved => 'Problem case resolved';

  @override
  String get personFlutterRangeHint => 'e.g. C3 - C5';

  @override
  String get personFlutterRemarksHint => 'What was discussed?';

  @override
  String get personFlutterRequired => 'Required';

  @override
  String get personFlutterRoleAdmin => 'Conductor (admin)';

  @override
  String get personFlutterRoleNone => 'No role';

  @override
  String personFlutterRoleUpdateFailed(Object error) {
    return 'Role could not be updated: $error';
  }

  @override
  String get personFlutterSaveOnly => 'Save only';

  @override
  String get personFlutterSearchOtherInstance => 'Search in other instance';

  @override
  String get personFlutterSeasonOnly => 'Season only';

  @override
  String get personFlutterShowAll => 'Show all';

  @override
  String get personFlutterTalkedToHint =>
      'Confirm that the problem was discussed';

  @override
  String get personFlutterTestResultHint => 'Enter result...';

  @override
  String get personFlutterUnlink => 'Unlink';

  @override
  String get personFlutterUnlinkAccount => 'Unlink account';

  @override
  String personFlutterUnlinkMessage(Object name) {
    return 'The account link for $name will be removed. The person can then no longer sign in to the app.';
  }

  @override
  String get personFlutterUnlinkQuestion => 'Unlink account?';

  @override
  String get personFlutterUnlinked => 'Account unlinked';

  @override
  String personFlutterUploadFailedWith(Object error) {
    return 'Upload failed: $error';
  }

  @override
  String get personFlutterUploadingPhoto => 'Uploading photo...';

  @override
  String get personFromRequired => 'From *';

  @override
  String get personGiveReasonShort => 'Give a reason.';

  @override
  String get personHelp => 'Help';

  @override
  String get personHistory => 'History';

  @override
  String get personInvalidEmail => 'Please enter a valid email address...';

  @override
  String get personJoinedOn => 'Joined on';

  @override
  String get personLateCounterReset => 'Late counter reset';

  @override
  String personLateExcusedExtra(Object count) {
    return 'Additionally late ${count}x with excuse.';
  }

  @override
  String personLateWarning(Object count) {
    return 'This person was late <strong>${count}x</strong> without excuse.';
  }

  @override
  String get personLateWarningTitle => '🕐 Frequent late arrivals';

  @override
  String get personLongAbsenceHint =>
      'For longer absences, use the pause function so the person does not appear in new events.';

  @override
  String get personMerge => 'Merge';

  @override
  String get personMergeFailed => 'Could not merge the people';

  @override
  String personMergeMessage(Object name, Object candidate) {
    return '$name will be merged with the existing person $candidate. Their attendance data is kept and the newly registered account is assigned to $candidate. This cannot be undone.';
  }

  @override
  String get personMergePeople => 'Merge people';

  @override
  String get personMerged => 'The people were merged';

  @override
  String get personMerging => 'Merging people...';

  @override
  String get personNoAbsences => 'No absences entered';

  @override
  String get personNoChurchFound => 'No church found.';

  @override
  String get personNoComment => 'No comment';

  @override
  String get personNoDateChosen => 'No date chosen';

  @override
  String get personNoMatchOther =>
      'No matching person was found in another instance';

  @override
  String get personNoShift => 'No shift assigned';

  @override
  String get personNotAvailable => 'Not available';

  @override
  String get personNotListed => 'Not listed';

  @override
  String get personNotSet => 'Not set';

  @override
  String get personNoteChanged => 'Note changed';

  @override
  String personNoteChangedAt(Object date) {
    return 'Note changed on $date';
  }

  @override
  String personOldNote(Object note) {
    return 'Old note: $note';
  }

  @override
  String get personOtherInstances => 'Other instances';

  @override
  String get personOtherOrchestras => 'Other orchestras';

  @override
  String get personParents => 'Parents';

  @override
  String get personPauseHintAuto =>
      'With a start date in the past, the person is also removed from past attendances from that date on. If an end date is given, the person is reactivated automatically afterwards.';

  @override
  String get personPauseReasonPlaceholder => 'Give a reason for the pause...';

  @override
  String personPauseTitle(Object name) {
    return 'Pause $name';
  }

  @override
  String personPausedAt(Object date) {
    return 'Paused on $date';
  }

  @override
  String get personPhoneNumber => 'Phone/mobile number';

  @override
  String get personPhotoChangeFailed =>
      'Could not change the photo, please try again later';

  @override
  String get personPhotoLoadFailed => 'Could not load the photo';

  @override
  String get personPhotoRemoved => 'The photo was removed';

  @override
  String get personPhotoTooLarge => 'The picture can be at most 2 MB.';

  @override
  String get personPlaysSince => 'Plays the instrument since';

  @override
  String get personPlaysWithTeacher => 'Plays with teacher';

  @override
  String get personPleaseChoose => 'Please choose';

  @override
  String get personReactivate => 'Reactivate';

  @override
  String get personReactivateConfirm =>
      'Do you really want to reactivate this person?';

  @override
  String get personReactivatePerson => 'Reactivate person';

  @override
  String get personReactivated => 'The person was reactivated';

  @override
  String personReactivatedAt(Object date) {
    return 'Reactivated on $date';
  }

  @override
  String get personRemarks => 'Remarks';

  @override
  String get personRemoveAccount => 'Remove account';

  @override
  String get personRemoveAccountMessage =>
      'Do you really want to remove the account from this instance? The person\'s data is kept.';

  @override
  String get personRemoveEntry => 'Remove entry permanently?';

  @override
  String get personRemovePersonMessage =>
      'Do you really want to remove this person? All related data (absences, notes, etc.) will be lost!';

  @override
  String get personRemovePhoto => 'Remove photo';

  @override
  String get personRemovePhotoMessage =>
      'Do you really want to remove the photo?';

  @override
  String get personRemoved => 'The person was removed';

  @override
  String get personReplace => 'Replace';

  @override
  String get personResetFailed => 'Reset failed';

  @override
  String get personResetTalked => 'Reset (talk held)';

  @override
  String get personResetting => 'Resetting...';

  @override
  String get personRole => 'Role';

  @override
  String get personRoleUpdated => 'The role was updated.';

  @override
  String get personSaveWithRole => 'Save with role';

  @override
  String get personSearchChurch => 'Search church';

  @override
  String get personShift => 'Shift';

  @override
  String get personShiftPlan => 'Shift plan';

  @override
  String get personSimilarExists => 'Similar person already exists';

  @override
  String get personStartDate => 'Start date';

  @override
  String get personTalkedTo => 'Talked to person';

  @override
  String personTalkedToAt(Object date) {
    return 'Talked to person ($date)';
  }

  @override
  String get personTargetGroup => 'Target group';

  @override
  String get personTargetInstance => 'Target instance';

  @override
  String get personTransferConfirm =>
      'Do you really want to transfer this person to the other instance? All related data (absences, notes, etc.) will be lost!';

  @override
  String personTransferFrom(Object name) {
    return 'Transfer $name';
  }

  @override
  String get personTransferNotPossible => 'Transfer not possible';

  @override
  String get personTransferOther => 'Transfer to another instance';

  @override
  String get personTransferPerson => 'Transfer person';

  @override
  String get personTransferred => 'The person was transferred';

  @override
  String personTransferredAt(Object date) {
    return 'Transferred on $date';
  }

  @override
  String get personUntilRequired => 'Until *';

  @override
  String personUpcomingEvents(Object count) {
    return 'Upcoming events ($count)';
  }

  @override
  String get personUpdateFailed => 'Could not update the person';

  @override
  String personUpdateFailedWith(Object error) {
    return 'Could not update the person: $error';
  }

  @override
  String get personUpdated => 'The person\'s data was updated.';

  @override
  String get personUserAssigned => 'User assigned';

  @override
  String get personUserRemoveFailed => 'Could not remove the user';

  @override
  String get personUserRemoved => 'The user was removed';

  @override
  String get personVocalRange => 'Vocal range';

  @override
  String personVoiceLeaderMessage(Object name) {
    return 'With the section leader role, $name can see the contact details and upcoming events of everyone in the section. Assign the role?';
  }

  @override
  String get personVoiceLeaderStatusOnly => 'Section leader status only';

  @override
  String get planViewerOpenScores => 'Open sheet music';

  @override
  String get planningAddAgain => 'Add again';

  @override
  String get planningAddAnotherPlan => 'Add another run sheet';

  @override
  String get planningAddAnotherPlanMessage =>
      'Should the new plan copy the current run sheet or start empty?';

  @override
  String get planningAddBlock => 'Add program block';

  @override
  String get planningAddCurrentSongs => 'Add current pieces';

  @override
  String get planningAddField => 'Add field';

  @override
  String get planningAddNoteField => 'Add note field';

  @override
  String get planningAddSong => 'Add piece';

  @override
  String get planningAddSubItem => 'Add sub-item';

  @override
  String get planningAgenda => 'Agenda';

  @override
  String get planningAgendaExists => 'An agenda placeholder already exists';

  @override
  String get planningAgendaInsertPos => 'Agenda insert position';

  @override
  String planningAllPlans(Object count) {
    return 'All $count plans';
  }

  @override
  String get planningAlto => 'Alto';

  @override
  String planningAsOf(Object date) {
    return 'As of: $date';
  }

  @override
  String get planningAssignDay => 'Assign day';

  @override
  String get planningAssignOtherDay => 'Assign to another day';

  @override
  String get planningAttendanceNotes => 'Attendance notes';

  @override
  String get planningBass => 'Bass';

  @override
  String get planningBeamer => 'Projector';

  @override
  String get planningBeamerAutoHint =>
      'On automatically for pieces and when the title contains “Lied” or “Gedicht”. If you switch it by hand, it stays that way.';

  @override
  String get planningBeamerAutoSong => 'On automatically: piece';

  @override
  String planningBeamerAutoWord(Object word) {
    return 'On automatically: title contains “$word”';
  }

  @override
  String get planningBeamerChangeInApp =>
      'You can change the file in the Gemeinde App.';

  @override
  String get planningBeamerLinkInApp =>
      'You can link the file in the Gemeinde App.';

  @override
  String get planningBeamerMissing => 'Projector file missing';

  @override
  String get planningBeamerNeeded => 'Projector file needed';

  @override
  String get planningBeamerNoFile => 'No file linked yet';

  @override
  String get planningBlockDurationHint =>
      'The duration is the sum of the sub-items.';

  @override
  String planningBlockHasItems(Object name, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sub-items',
      one: '$count sub-item',
    );
    return '\"$name\" has $_temp0.';
  }

  @override
  String get planningBlockNamePlaceholder => 'Name, e.g. youth choir program';

  @override
  String planningBlockSubHeader(num count, Object min) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sub-items',
      one: '$count sub-item',
    );
    return '$_temp0 · $min min';
  }

  @override
  String get planningBlocks => 'Program blocks';

  @override
  String get planningChooseEventFirst => 'Please choose an event first.';

  @override
  String get planningChooseFieldMin => 'Please choose at least one field.';

  @override
  String get planningChooseSong => 'Choose piece';

  @override
  String get planningCollapseBlock => 'Collapse block';

  @override
  String get planningConductors => 'Conductors';

  @override
  String get planningCopy => 'Copy';

  @override
  String get planningCreateRunSheetFirst =>
      'Create a run sheet for this plan first.';

  @override
  String get planningCreateSectionalPlan => 'Create sectional rehearsal plan';

  @override
  String get planningCurrent => 'Current';

  @override
  String get planningCurrentSongsAlreadyAddedHeader => 'Already added';

  @override
  String get planningCurrentSongsAlreadyAddedMessage =>
      'All current pieces are already in this run sheet. Do you want to add them again?';

  @override
  String get planningDefaultTitle => 'Use default title';

  @override
  String get planningDefaultWord => 'Word ';

  @override
  String get planningDeleteAll => 'Delete all';

  @override
  String get planningDeleteBlockConfirm => 'Delete block?';

  @override
  String get planningDeleteBlockWithItems => 'Delete block with sub-items';

  @override
  String get planningDeletePlan => 'Delete plan';

  @override
  String get planningDeletePlanConfirm => 'Delete plan?';

  @override
  String planningDeletePlanMessage(Object label) {
    return 'The plan \"$label\" will be deleted.';
  }

  @override
  String get planningDeleteTemplate => 'Delete template';

  @override
  String get planningDeleteTemplateConfirm => 'Delete template?';

  @override
  String planningDeleteTemplateMessage(Object name) {
    return 'The template \"$name\" will be deleted. Existing plans stay unchanged.';
  }

  @override
  String get planningDissolveBlock => 'Dissolve block';

  @override
  String get planningEditBlock => 'Edit block';

  @override
  String get planningEditField => 'Edit field';

  @override
  String get planningEditLink => 'Edit link';

  @override
  String get planningEmpty => 'Empty';

  @override
  String get planningEnterFreeText => 'Enter free text...';

  @override
  String get planningEnterItem => 'Enter item...';

  @override
  String get planningEnterItemPlease => 'Please enter an item.';

  @override
  String get planningEnterNamePlease => 'Please enter a name.';

  @override
  String get planningEnterNote => 'Enter note...';

  @override
  String get planningEnterPerformer => 'Enter performer...';

  @override
  String get planningExpandBlock => 'Expand block';

  @override
  String get planningExport => 'Export';

  @override
  String get planningExportPdf => 'Export PDF';

  @override
  String get planningExportPdfA5 => 'Export PDF (2x A5)';

  @override
  String get planningExportPdfAll => 'Export PDF (all plans)';

  @override
  String get planningFields => 'Fields';

  @override
  String get planningFillRequired => 'Please fill in all required fields.';

  @override
  String get planningFirstEvent => 'This is currently the first event';

  @override
  String get planningFlutterBeamerRememberedForSong =>
      'Saved for this work, applies in every plan. You can change it in the Gemeinde App.';

  @override
  String get planningFlutterBeamerRememberedShort => 'saved for the work';

  @override
  String planningFlutterBlockEntry(Object name, Object min) {
    return 'Programme block: $name ($min min)';
  }

  @override
  String get planningFlutterConflictDraftApply => 'Apply draft';

  @override
  String get planningFlutterConflictDraftDiscard => 'Discard';

  @override
  String get planningFlutterConflictDraftMessage =>
      'An older draft was not applied because of a conflict.';

  @override
  String get planningFlutterConflictDraftTitle => 'Draft not applied';

  @override
  String get planningFlutterDraftLost =>
      'Run sheet could not be saved – changes are lost';

  @override
  String get planningFlutterDraftRestored => 'Unsaved changes restored';

  @override
  String get planningFlutterDraftSavedLocally =>
      'Run sheet could not be saved – draft kept on this device';

  @override
  String planningFlutterErrorWith(Object error) {
    return 'Error: $error';
  }

  @override
  String get planningFlutterExportA5 => 'Export (PDF A5)';

  @override
  String planningFlutterExportFailed(Object error) {
    return 'Export failed: $error';
  }

  @override
  String get planningFlutterExportPdfA5 => 'Export PDF (A5)';

  @override
  String get planningFlutterExportTechInfo => 'Include info for tech team';

  @override
  String get planningFlutterExportTechInfoHint =>
      'Shown under the item in the PDF and picture';

  @override
  String get planningFlutterExportTechInfoPrefix => 'Tech';

  @override
  String planningFlutterFieldEntry(Object name, Object min) {
    return 'Field: $name ($min min)';
  }

  @override
  String get planningFlutterGemeindeAppCard => 'Run sheet (card)';

  @override
  String get planningFlutterLive => 'Live';

  @override
  String get planningFlutterLiveMode => 'Live mode';

  @override
  String get planningFlutterLiveModeEnd => 'End live mode';

  @override
  String get planningFlutterNoEvents => 'No events available';

  @override
  String get planningFlutterNoItems => 'No programme items';

  @override
  String get planningFlutterPdf2xA5 => 'PDF (2x A5)';

  @override
  String get planningFlutterPdfA4 => 'PDF (A4)';

  @override
  String get planningFlutterPdfA5 => 'PDF (A5)';

  @override
  String get planningFlutterPlanChanged =>
      'The plan was changed in the meantime';

  @override
  String get planningFlutterPlanChangedDraftLost =>
      'The plan was changed in the meantime – changes are lost';

  @override
  String get planningFlutterPlanChangedDraftSaved =>
      'The plan was changed in the meantime – changes kept as a draft';

  @override
  String get planningFlutterPlanDeleted =>
      'The plan was deleted in the meantime';

  @override
  String get planningFlutterPlanDeletedDraftLost =>
      'The plan was deleted in the meantime – changes are lost';

  @override
  String get planningFlutterPlanDeletedDraftSaved =>
      'The plan was deleted in the meantime – changes kept as a draft';

  @override
  String planningFlutterPlanPosition(Object index, Object total) {
    return '$index of $total';
  }

  @override
  String planningFlutterSaveFailedWith(Object error) {
    return 'Error while saving: $error';
  }

  @override
  String planningFlutterShareFailedWith(Object error) {
    return 'Error while sharing: $error';
  }

  @override
  String get planningFlutterTechInfo => 'Info for tech team';

  @override
  String get planningFlutterTechInfoHint =>
      'Mixing desk, projector … (tech team only)';

  @override
  String get planningFlutterTelegramNotConfigured =>
      'Telegram is not configured';

  @override
  String get planningFlutterTelegramPdf2x => 'Send via Telegram (PDF 2x A5)';

  @override
  String get planningFlutterUnpublishedHint =>
      'This plan is unpublished in the Gemeinde App and kept private. Attendix neither shows nor changes it.';

  @override
  String get planningFlutterUnshareAction => 'Stop sharing';

  @override
  String get planningFlutterUpdatedElsewhere =>
      'The plan was just changed elsewhere and has been updated.';

  @override
  String get planningGroupName => 'Group name';

  @override
  String get planningGroups => 'Groups';

  @override
  String get planningHeadingLabel => 'Run sheet heading';

  @override
  String get planningIncludeBranding => 'Include branding';

  @override
  String get planningIndent => 'Indent';

  @override
  String get planningInfo => 'Info';

  @override
  String get planningInfoOptional => 'Info text (optional)';

  @override
  String get planningInfoOptionalEllipsis => 'Info text (optional)...';

  @override
  String get planningInsertAgenda => 'Insert agenda';

  @override
  String get planningItem => 'Item';

  @override
  String get planningLastEvent => 'This is currently the last event';

  @override
  String get planningLinkCopied => 'Link copied to clipboard';

  @override
  String get planningMinPlaceholder => 'min';

  @override
  String planningMinShort(Object min) {
    return '$min min';
  }

  @override
  String get planningMinutes => 'Minutes';

  @override
  String get planningMoveLeft => 'Move left';

  @override
  String get planningMoveRight => 'Move right';

  @override
  String get planningName => 'Name';

  @override
  String get planningNext => 'Next';

  @override
  String get planningNoCurrentSongs => 'No current pieces available';

  @override
  String get planningNoPlan => 'No plan available';

  @override
  String get planningNoPlanAvailable => 'No run sheet available.';

  @override
  String get planningNoScoresInstrument => 'No scores for your instrument';

  @override
  String get planningNote => 'Note';

  @override
  String get planningOnlyDissolve => 'Only dissolve block';

  @override
  String planningOnlyLabel(Object label) {
    return 'Only $label';
  }

  @override
  String get planningOrgPlan => 'Organization plan';

  @override
  String get planningOutdent => 'Outdent';

  @override
  String get planningPerformance => 'Performed by';

  @override
  String get planningPerformanceOptional => 'Performed by (optional)';

  @override
  String get planningPerformer => 'Performer';

  @override
  String planningPlanHeader(Object label) {
    return 'Plan \"$label\"';
  }

  @override
  String get planningPlanOptions => 'Plan options';

  @override
  String get planningPrevious => 'Previous';

  @override
  String get planningReadOnlyLink => 'Read-only link';

  @override
  String get planningRelatedAttendance => 'Related attendance';

  @override
  String get planningRename => 'Rename';

  @override
  String get planningRenameHint => 'Leave empty for the automatic name.';

  @override
  String get planningRenamePlan => 'Rename plan';

  @override
  String get planningResetPlan => 'Reset plan';

  @override
  String get planningResetPlanMessage =>
      'Do you really want to reset the plan for this event? All changes will be lost.';

  @override
  String get planningRunSheet => 'Run sheet';

  @override
  String get planningSaveAsTemplate => 'Save as template';

  @override
  String get planningSectionalPlan => 'Sectional rehearsal plan';

  @override
  String planningSectionalPlanTitle(Object tenant) {
    return '$tenant sectional rehearsal plan';
  }

  @override
  String get planningSendingTelegram => 'Sending plan via Telegram...';

  @override
  String get planningShareLink => 'Share link';

  @override
  String get planningShareWithMembers => 'Share plan with members';

  @override
  String get planningSoprano => 'Soprano';

  @override
  String get planningStrings => 'Strings';

  @override
  String get planningSubItemInfoPlaceholder =>
      'Info text (optional), e.g. song title';

  @override
  String get planningSubItemPlaceholder => 'Item, e.g. group song';

  @override
  String get planningTelegramImageShort => 'Via Telegram (image)';

  @override
  String get planningTelegramPdfShort => 'Via Telegram (PDF)';

  @override
  String get planningTemplateSaveFailed => 'The template could not be saved.';

  @override
  String planningTemplateSaved(Object name) {
    return '\"$name\" saved as template';
  }

  @override
  String get planningTemplates => 'Templates';

  @override
  String get planningTenor => 'Tenor';

  @override
  String get planningTimeMinutes => 'Time in minutes';

  @override
  String get planningToday => '· today';

  @override
  String get planningUnshare => 'Stop sharing';

  @override
  String get planningUnshareConfirm => 'Stop sharing?';

  @override
  String get planningUnshareMessage =>
      'The public link will stop working. Continue?';

  @override
  String get planningUnshared => 'Sharing stopped';

  @override
  String get planningUpdate => 'Update';

  @override
  String get planningUpdateTemplate => 'Update template';

  @override
  String get planningWoodwinds => 'Woodwinds';

  @override
  String get plansAddFieldMin => 'Please add at least one field.';

  @override
  String get plansAddOrgFailed => 'Could not add to the organization';

  @override
  String get plansAddToOrg => 'Add to organization';

  @override
  String plansAddedToOrg(Object org) {
    return 'Plan added to the organization \"$org\"';
  }

  @override
  String get plansApplyTemplate => 'Apply template';

  @override
  String get plansBranding => 'Branding';

  @override
  String plansCalendarLinkMessage(Object link) {
    return 'Copy the following link into your calendar app:\n\n$link';
  }

  @override
  String get plansCopyLink => 'Copy link';

  @override
  String get plansDate => 'Date';

  @override
  String get plansDeleteFailed => 'Could not delete';

  @override
  String plansDeletePlanForever(Object title) {
    return 'Delete \"$title\" permanently?';
  }

  @override
  String get plansDetailedCalendar => 'Detailed (per item)';

  @override
  String get plansDiscardNew =>
      'Discard the current plan and create a new one?';

  @override
  String get plansDurationMin => 'Duration (min)';

  @override
  String get plansEditStartTime => 'Edit start time';

  @override
  String get plansEditTitle => 'Edit title';

  @override
  String get plansEnterNotePlease => 'Please enter a note.';

  @override
  String get plansFillDurations => 'Please fill in all durations.';

  @override
  String get plansFlutterAddToOrg => 'Add to organisation';

  @override
  String plansFlutterFieldsCount(Object count) {
    return '$count fields';
  }

  @override
  String get plansFlutterHideTab => 'Hide tab';

  @override
  String plansFlutterInOrg(Object name) {
    return 'In organisation \"$name\"';
  }

  @override
  String get plansFlutterOrgPlansTitle => 'Organisation plans';

  @override
  String get plansFlutterShowAsTab => 'Show as tab';

  @override
  String get plansImageA4 => 'Image (A4)';

  @override
  String plansInOrg(Object org) {
    return 'In organization \"$org\"';
  }

  @override
  String get plansLinkCopied => 'Link copied';

  @override
  String get plansLinkCreated => 'Link created and copied';

  @override
  String get plansLinkFailed => 'Could not create the link';

  @override
  String get plansLinkInvalid => 'Link invalid or expired.';

  @override
  String get plansManage => 'Manage';

  @override
  String get plansMyPlans => 'My plans';

  @override
  String get plansNewPlan => 'New plan';

  @override
  String get plansNoOrg => 'This instance is not assigned to an organization.';

  @override
  String get plansNoPlans => 'No plans yet.';

  @override
  String get plansNoTemplate => 'No template chosen.';

  @override
  String get plansNoUpcomingOrgPlans =>
      'No upcoming org plans. Plans can be added to the organization via run sheet planning.';

  @override
  String get plansNoUpcomingPlans => 'No upcoming org plans.';

  @override
  String get plansNotFound =>
      'Plan not found. The link may have expired or be invalid.';

  @override
  String get plansOpenGuide => 'Open guide';

  @override
  String get plansOpenPlanning => 'Open run sheet planning';

  @override
  String get plansOrgPlan => 'Org plan';

  @override
  String get plansOrgPlans => 'Org plans';

  @override
  String plansOrgSuffix(Object title) {
    return '$title (org)';
  }

  @override
  String get plansOrgTemplates => '── Org templates ──';

  @override
  String get plansPastPlans => 'Past plans';

  @override
  String get plansPerformerOptional => 'Performer (optional)';

  @override
  String get plansPlan => 'Plan';

  @override
  String get plansPlanning => 'Run sheet planning';

  @override
  String plansPoints(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get plansPublicLink => 'Public link';

  @override
  String get plansPublicLinkActive =>
      'Public link active. All org plans can be viewed by anyone with the link.';

  @override
  String get plansRemoveOrgFailed => 'Could not remove from the organization';

  @override
  String get plansRemovedFromOrg => 'Plan removed from organization';

  @override
  String get plansReplaceWithTemplate =>
      'Replace the current run sheet with the template?';

  @override
  String get plansRestore => 'Restore';

  @override
  String get plansRestoreTemplate => 'Restore template';

  @override
  String plansRestoreTemplateMessage(Object name) {
    return 'Discard all changes and restore the defaults of the template \"$name\"?';
  }

  @override
  String get plansRevokeLink => 'Revoke link';

  @override
  String get plansRunSheet => 'Run sheet';

  @override
  String get plansSaveFailed => 'Could not save';

  @override
  String get plansSavePlanFailed => 'Could not save the plan';

  @override
  String get plansShareExport => 'Share & export';

  @override
  String get plansSimpleCalendar => 'Simple (1 event per plan)';

  @override
  String get plansSubscribeCalendar => 'Subscribe to calendar';

  @override
  String get plansTemplate => 'Template';

  @override
  String get plansTitle => 'Title';

  @override
  String get practiceAccent => 'Accent the first beat';

  @override
  String practiceBackToSongTempo(Object bpm) {
    return 'Back to $bpm';
  }

  @override
  String get practiceBeatDottedQuarter => 'Dotted quarter';

  @override
  String get practiceBeatEighth => 'Eighth note';

  @override
  String get practiceBeatHalf => 'Half note';

  @override
  String practiceBeatOf(Object beat, Object count) {
    return 'Beat $beat of $count';
  }

  @override
  String get practiceBeatQuarter => 'Quarter note';

  @override
  String get practiceBeatUnit => 'Beat';

  @override
  String get practiceBpm => 'BPM';

  @override
  String get practiceEditBeatReference => 'Tempo counts';

  @override
  String get practiceEditBpmHint => 'e.g. 92';

  @override
  String practiceEditBpmRange(Object min, Object max) {
    return 'Tempo between $min and $max BPM';
  }

  @override
  String get practiceEditHint =>
      'Members see the tempo on the piece and can start the metronome there. Leave empty if there is no fixed tempo.';

  @override
  String get practiceEditListen => 'Listen';

  @override
  String get practiceEditSection => 'Tempo & time signature';

  @override
  String get practiceFaster => 'Faster';

  @override
  String get practiceMeter => 'Time signature';

  @override
  String get practiceMeterNone => 'None';

  @override
  String get practiceMetronome => 'Metronome';

  @override
  String practiceMetronomeLast(Object bpm, Object meter) {
    return 'Last $bpm BPM · $meter';
  }

  @override
  String get practiceModeAuto => 'Automatic';

  @override
  String get practiceModeAutoHintNot =>
      'Appears as soon as you play an instrument in one of your groups.';

  @override
  String get practiceModeAutoHintPlays =>
      'Shown because you play an instrument in one of your groups.';

  @override
  String get practiceModeHide => 'Hide';

  @override
  String get practiceModeHideHint =>
      'Never show, even if you play an instrument.';

  @override
  String get practiceModeShow => 'Show';

  @override
  String get practiceModeShowHint =>
      'Always in the “More” tab, in all your groups.';

  @override
  String get practiceSection => 'Practice';

  @override
  String get practiceSetting => 'Metronome & tuner';

  @override
  String get practiceSlower => 'Slower';

  @override
  String get practiceSlowerPractice => 'Practise slower';

  @override
  String get practiceSongBackToWork => 'Piece';

  @override
  String get practiceSongOpenLarge => 'Open large metronome';

  @override
  String get practiceSongSessionHint =>
      'Opened from the piece: changes apply only now. Your own metronome under “More” keeps its setting.';

  @override
  String get practiceSongStart => 'Start metronome at the piece\'s tempo';

  @override
  String get practiceSongStop => 'Stop metronome';

  @override
  String practiceSongTempo(Object tempo) {
    return 'Piece tempo $tempo';
  }

  @override
  String get practiceSound => 'Sound';

  @override
  String get practiceSoundBeep => 'Beep';

  @override
  String get practiceSoundClick => 'Click';

  @override
  String get practiceSoundWood => 'Wood block';

  @override
  String get practiceStart => 'Start';

  @override
  String get practiceStartError => 'The metronome could not start.';

  @override
  String get practiceStop => 'Stop';

  @override
  String get practiceSubEighth => 'Eighths';

  @override
  String get practiceSubQuarter => 'Quarters';

  @override
  String get practiceSubSixteenth => '16ths';

  @override
  String get practiceSubTriplet => 'Triplets';

  @override
  String get practiceSubdivision => 'Subdivision';

  @override
  String get practiceTap => 'Tap';

  @override
  String get practiceTapHint => 'Tap several times in tempo';

  @override
  String get practiceTempo => 'Tempo';

  @override
  String practiceTempoLabel(Object bpm, Object meter) {
    return '$bpm BPM · $meter';
  }

  @override
  String practiceTempoLabelBeat(Object bpm, Object beat, Object meter) {
    return '$bpm BPM ($beat) · $meter';
  }

  @override
  String practiceTempoOnly(Object bpm) {
    return '$bpm BPM';
  }

  @override
  String practiceTempoOnlyBeat(Object bpm, Object beat) {
    return '$bpm BPM ($beat)';
  }

  @override
  String get practiceTimeSignature => 'Time signature';

  @override
  String get practiceTuner => 'Tuner';

  @override
  String get practiceTunerA4 => 'Concert pitch A4';

  @override
  String get practiceTunerA4Hint =>
      'Used by the tuner and the reference tone, on this device only.';

  @override
  String get practiceTunerAutoString => 'Auto';

  @override
  String get practiceTunerBandBb => 'Band B♭';

  @override
  String practiceTunerCents(Object cents) {
    return '$cents cents';
  }

  @override
  String get practiceTunerChromatic => 'Chromatic';

  @override
  String get practiceTunerChromaticHint =>
      'Detects any note, also for voice and piano';

  @override
  String get practiceTunerGauge => 'Tuning meter';

  @override
  String get practiceTunerGroupOther => 'Everything else';

  @override
  String get practiceTunerGroupPlucked => 'Plucked strings';

  @override
  String get practiceTunerGroupStrings => 'Strings';

  @override
  String get practiceTunerGroupWind => 'Wind instruments';

  @override
  String practiceTunerHz(Object hz) {
    return '$hz Hz';
  }

  @override
  String practiceTunerInKey(Object key) {
    return 'in $key';
  }

  @override
  String get practiceTunerInTune => 'In tune';

  @override
  String get practiceTunerInstrument => 'Instrument';

  @override
  String practiceTunerLast(Object instrument, Object hz) {
    return '$instrument · A4 = $hz Hz';
  }

  @override
  String get practiceTunerListen => 'Play a note';

  @override
  String get practiceTunerLoosen => 'Loosen the string a little';

  @override
  String get practiceTunerMicDenied =>
      'The tuner needs the microphone. Allow it in your device settings.';

  @override
  String get practiceTunerMicUnavailable =>
      'No microphone is available on this device.';

  @override
  String get practiceTunerMine => 'Your instrument';

  @override
  String get practiceTunerOrchestraA => 'Orchestra A';

  @override
  String practiceTunerPlayNote(Object note) {
    return 'Play $note';
  }

  @override
  String get practiceTunerPrivacy =>
      'The sound is analysed on the device only, nothing is recorded.';

  @override
  String get practiceTunerPullOut => 'Pull out a little';

  @override
  String get practiceTunerPushIn => 'Push in a little';

  @override
  String get practiceTunerRetry => 'Try again';

  @override
  String get practiceTunerSounding => 'Concert';

  @override
  String practiceTunerSoundsAs(Object note) {
    return 'sounds $note';
  }

  @override
  String get practiceTunerStandardTuning => 'Standard';

  @override
  String get practiceTunerStopTone => 'Tone off';

  @override
  String get practiceTunerStringTuned => 'tuned';

  @override
  String get practiceTunerTighten => 'Tighten the string a little';

  @override
  String practiceTunerToneNote(Object note) {
    return 'Note $note';
  }

  @override
  String get practiceTunerTooHigh => 'Too high';

  @override
  String get practiceTunerTooLow => 'Too low';

  @override
  String practiceTunerTuneString(Object note) {
    return 'Tune string $note';
  }

  @override
  String get practiceTunerTuning => 'Tuning';

  @override
  String get practiceTunerWritten => 'Written';

  @override
  String practiceTunerWrittenAs(Object note) {
    return 'written $note';
  }

  @override
  String practiceTunerYouPlay(Object written, Object sounding) {
    return 'You play $written · sounds $sounding';
  }

  @override
  String get protocolAdd => 'Add';

  @override
  String get protocolAddPoint => 'Add item';

  @override
  String get protocolAgenda => 'Agenda';

  @override
  String get protocolAgendaItem => 'Agenda item';

  @override
  String get protocolAlwaysVisible => 'Always visible, regardless of the item';

  @override
  String get protocolAutoSaved => 'Saved automatically';

  @override
  String protocolAutoSavedAt(Object time) {
    return 'Saved automatically · $time';
  }

  @override
  String get protocolChangesAutoSaved => 'Changes are saved automatically';

  @override
  String get protocolCloseFailed => 'Not all topics could be marked as done';

  @override
  String get protocolCloseTopics => 'Mark topics as done';

  @override
  String get protocolCreateFailed => 'Minutes could not be created';

  @override
  String protocolDecidedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count topics',
      one: '$count topic',
    );
    return '$_temp0 decided';
  }

  @override
  String protocolDiscussedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count topics',
      one: '$count topic',
    );
    return '$_temp0 discussed';
  }

  @override
  String get protocolDragResize =>
      'Drag to adjust the width (double-click resets)';

  @override
  String protocolDueShort(Object date) {
    return 'due $date';
  }

  @override
  String get protocolDurationMinutes => 'Duration in minutes';

  @override
  String get protocolEarlierItem => 'Earlier run sheet item';

  @override
  String get protocolEditAfterPublish =>
      'The leadership can still edit the minutes after publishing. Changes are shown with their date.';

  @override
  String protocolExcusedCount(Object count) {
    return '$count excused · ';
  }

  @override
  String protocolExcusedList(Object count) {
    return 'Excused ($count)';
  }

  @override
  String protocolFileName(Object title, Object date) {
    return 'Minutes $title $date';
  }

  @override
  String get protocolFlutterChooseLeft => 'Choose an item on the left.';

  @override
  String get protocolFlutterDoneLower => 'done';

  @override
  String get protocolFlutterKeepDraft => 'Keep as draft';

  @override
  String get protocolFlutterPlanEmptyShort => 'The run sheet is still empty.';

  @override
  String get protocolFlutterPublishNotify => 'Publish & notify';

  @override
  String get protocolFlutterRepublishNotify => 'Publish again & notify';

  @override
  String protocolForNames(Object names) {
    return 'for $names';
  }

  @override
  String get protocolFromAttendance => 'from attendance';

  @override
  String get protocolFurtherTasks => 'Further tasks';

  @override
  String get protocolGeneral => 'General';

  @override
  String get protocolGeneralNotes => 'General notes';

  @override
  String get protocolGeneralTask => 'Task for the general notes';

  @override
  String get protocolHasNotes => 'Contains notes';

  @override
  String get protocolListFromAttendance =>
      'The list comes from the event\'s attendance.';

  @override
  String get protocolLoadFailed => 'Minutes could not be loaded.';

  @override
  String get protocolMayRead => 'Who may read';

  @override
  String get protocolMoreNotes => 'Further notes';

  @override
  String get protocolMoreNotesHint =>
      'Notes on items that are no longer in the run sheet.';

  @override
  String protocolMoreNotesTitle(Object title) {
    return 'Further notes · $title';
  }

  @override
  String get protocolMoreTasks => 'Other tasks of this meeting';

  @override
  String get protocolNextPoint => 'Next item';

  @override
  String get protocolNoNotes => 'No notes';

  @override
  String get protocolNoTasksYet =>
      'No tasks yet. Create them directly at an item.';

  @override
  String get protocolNobodyPresent => 'Nobody marked as present';

  @override
  String get protocolNotInPlan =>
      'This item is no longer in the run sheet. The notes are kept.';

  @override
  String get protocolNotPublished =>
      'These minutes have not been published yet.';

  @override
  String get protocolNotPublishedHint =>
      'As soon as the leadership publishes them, you can read them here.';

  @override
  String get protocolNoted => 'Noted';

  @override
  String get protocolNotes => 'Notes';

  @override
  String get protocolNotesSaveFailed =>
      'Notes could not be saved. Check your connection.';

  @override
  String get protocolNotified => 'Who is notified';

  @override
  String get protocolOpen => 'Open';

  @override
  String protocolOthersList(Object count) {
    return 'Absent / open ($count)';
  }

  @override
  String get protocolOutcome => 'Outcome';

  @override
  String get protocolOutcomeSaveFailed => 'Outcome could not be saved';

  @override
  String protocolPage(Object i, Object n) {
    return 'Page $i of $n';
  }

  @override
  String get protocolParticipants => 'Participants';

  @override
  String get protocolPdfFailed => 'PDF could not be created';

  @override
  String get protocolPdfFailedNotify =>
      'PDF could not be created, the notification is sent without PDF';

  @override
  String protocolPdfTitle(Object title) {
    return 'Minutes · $title';
  }

  @override
  String get protocolPlanEmpty =>
      'The run sheet is still empty. Add an item or write in the notes.';

  @override
  String get protocolPoint => 'Item';

  @override
  String get protocolPointFailed => 'Item could not be added';

  @override
  String get protocolPointNotes => 'Notes on the item';

  @override
  String protocolPostponedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count topics',
      one: '$count topic',
    );
    return '$_temp0 postponed';
  }

  @override
  String get protocolPresent => 'Present';

  @override
  String protocolPresentCount(Object count) {
    return '$count present';
  }

  @override
  String protocolPresentList(Object count) {
    return 'Present ($count)';
  }

  @override
  String get protocolPublish => 'Publish minutes';

  @override
  String get protocolPublishFailed => 'Minutes could not be published';

  @override
  String get protocolPublishShort => 'Publish';

  @override
  String get protocolPublished => 'Minutes published';

  @override
  String protocolReadAll(Object type) {
    return 'all members (event type “$type” has no groups)';
  }

  @override
  String protocolReadGroups(Object type) {
    return 'the groups of the event type “$type”';
  }

  @override
  String protocolRecipients(Object count) {
    return '$count present';
  }

  @override
  String get protocolRepublish => 'Publish again';

  @override
  String get protocolResizeAgenda => 'Adjust agenda width';

  @override
  String get protocolResizeGeneral => 'Adjust width of general notes';

  @override
  String protocolResponsible(Object name) {
    return 'Responsible: $name';
  }

  @override
  String get protocolRetry => 'Try again';

  @override
  String get protocolRunSheet => 'Run sheet';

  @override
  String protocolRunning(Object name, Object min) {
    return 'Running: $name · $min min left';
  }

  @override
  String get protocolSaving => 'Saving …';

  @override
  String get protocolSendPdf => 'Attach minutes as PDF';

  @override
  String protocolSessionTasks(Object count) {
    return 'Tasks of this meeting · $count';
  }

  @override
  String get protocolSharePdf => 'Share as PDF';

  @override
  String get protocolShortcutNext => '⌘/Ctrl ↓';

  @override
  String get protocolSpontaneous => 'Spontaneous item';

  @override
  String get protocolSpontaneousHint =>
      'Will be created as a new topic and added to the run sheet.';

  @override
  String get protocolSuggestNext => ' · will be suggested at the next event';

  @override
  String get protocolSummary => 'Summary';

  @override
  String protocolTaskCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '$count task',
    );
    return '$_temp0';
  }

  @override
  String protocolTaskOwners(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return ' · $_temp0 with tasks';
  }

  @override
  String protocolTaskRef(Object title) {
    return 'Task: $title';
  }

  @override
  String get protocolTitle => 'Minutes';

  @override
  String protocolTop(Object n) {
    return 'Item $n';
  }

  @override
  String protocolTopicRef(Object title) {
    return 'Topic: $title';
  }

  @override
  String get protocolViaTelegram => 'Via Telegram as a document';

  @override
  String get protocolVisibility => 'Visibility';

  @override
  String get protocolWholeMeeting =>
      'Applies to the whole meeting, regardless of the item.';

  @override
  String protocolWithoutNotes(Object count) {
    return 'No notes yet: $count';
  }

  @override
  String protocolWithoutOutcome(Object count) {
    return 'Without outcome: $count';
  }

  @override
  String get rdAdminAdHoc => 'Run sheet without event';

  @override
  String get rdAdminAdHocHint =>
      'For occasions outside the event list, shareable by link';

  @override
  String get rdAdminAdmins => 'Admins';

  @override
  String get rdAdminAdminsHint => 'May do everything in this group';

  @override
  String get rdAdminArchiveHint => 'Former members, can be restored any time';

  @override
  String get rdAdminAreaAccess => 'Access and permissions';

  @override
  String get rdAdminAreaData => 'Statistics and messages';

  @override
  String get rdAdminAreaEvents => 'Events';

  @override
  String get rdAdminAreaGroup => 'Group and organisation';

  @override
  String get rdAdminAreaMembers => 'Members';

  @override
  String rdAdminBulkHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Instrument',
      'choir': 'Voice',
      'other': 'Subgroup',
    });
    return '$_temp0, status and more for many at once';
  }

  @override
  String get rdAdminCertificates => 'Certificates';

  @override
  String get rdAdminCertificatesHint => 'Participation certificates as PDF';

  @override
  String get rdAdminCounting => 'What counts towards the attendance rate';

  @override
  String get rdAdminCritical => 'Problem cases';

  @override
  String rdAdminCriticalCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rules',
      one: '1 rule',
    );
    return '$_temp0';
  }

  @override
  String get rdAdminCriticalHint => 'When someone counts as a problem case';

  @override
  String get rdAdminCriticalIntro =>
      'Whoever stands out by one of these rules is a problem case and shows up under Today and in Members.';

  @override
  String get rdAdminData => 'Data';

  @override
  String get rdAdminExportHint => 'Member list or attendance as a file';

  @override
  String get rdAdminExtraFields => 'Custom fields';

  @override
  String get rdAdminExtraFieldsHint =>
      'Additional details for people and works';

  @override
  String get rdAdminFiles => 'Files';

  @override
  String rdAdminFormerly(Object name) {
    return 'formerly “$name”';
  }

  @override
  String rdAdminGroupsHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'How members and parts are divided, with their sections',
      'choir': 'How members and parts are divided',
      'other': 'How the members are divided',
    });
    return '$_temp0';
  }

  @override
  String rdAdminHeroMembers(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get rdAdminHolidays => 'Holidays';

  @override
  String get rdAdminHolidaysHint => 'Highlighted when planning events';

  @override
  String get rdAdminHolidaysIntro =>
      'School and public holidays of your state are highlighted when creating events.';

  @override
  String get rdAdminHomeEvent => 'In the event under “Program”';

  @override
  String get rdAdminHomeMe => 'Under More';

  @override
  String get rdAdminHomeMembers => 'In the Members tab';

  @override
  String get rdAdminHomeOrganisation => 'In Organisation';

  @override
  String get rdAdminHomeRoles => 'In “Roles and rights”';

  @override
  String get rdAdminHomeStats => 'In Statistics';

  @override
  String get rdAdminHomeWorks => 'In the Works tab under •••';

  @override
  String get rdAdminHomeWorksCategories => 'In the Works tab under •••';

  @override
  String rdAdminManageGroups(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'Manage $_temp0';
  }

  @override
  String get rdAdminManageTypes => 'Manage event types';

  @override
  String get rdAdminMissing => 'Create accounts';

  @override
  String rdAdminMissingBanner(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members have an e-mail address but no app account yet.',
      one: '1 member has an e-mail address but no app account yet.',
    );
    return '$_temp0';
  }

  @override
  String get rdAdminName => 'Name and short name';

  @override
  String get rdAdminNameHint =>
      'What the group is called, short name for file names';

  @override
  String get rdAdminOff => 'Off';

  @override
  String get rdAdminOn => 'On';

  @override
  String get rdAdminOrganisationHint =>
      'Across groups: people, branding, templates, org plans';

  @override
  String get rdAdminOverview => 'Overview';

  @override
  String get rdAdminParentsHint => 'See their children and excuse them';

  @override
  String rdAdminPendingBadge(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests waiting for approval',
      one: '1 request waiting for approval',
    );
    return '$_temp0';
  }

  @override
  String get rdAdminPickHint => 'Pick an entry on the left, it opens here.';

  @override
  String get rdAdminQuickMessagesHint => 'Send message';

  @override
  String get rdAdminQuickStatsHint => 'Statistics & export';

  @override
  String get rdAdminReasons => 'Reasons';

  @override
  String get rdAdminReasonsHint => 'Choices when someone is absent or late';

  @override
  String get rdAdminReasonsIntro =>
      'These reasons can be picked when someone signs off or is late.';

  @override
  String get rdAdminRegistration => 'Sign-up by link';

  @override
  String get rdAdminRegistrationHint => 'New members sign up themselves';

  @override
  String get rdAdminRegistrationIntro =>
      'Whoever opens the link signs up with you. You can also share it when inviting in the Members tab.';

  @override
  String get rdAdminRoles => 'Roles and permissions';

  @override
  String get rdAdminRolesHint => 'What each role may do and see';

  @override
  String rdAdminSearch(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'Search, e.g. season, parents, $_temp0';
  }

  @override
  String get rdAdminSharing => 'Share works publicly';

  @override
  String get rdAdminSharingHint => 'Work list by link, without signing in';

  @override
  String get rdAdminShiftsHint =>
      'Whoever has a shift is excused automatically';

  @override
  String get rdAdminShowHolidays => 'Show holidays';

  @override
  String get rdAdminStatsHint => 'Statistics, season, counting and export';

  @override
  String get rdAdminStatsHintCertificates =>
      'Statistics, season, counting, export and certificates';

  @override
  String rdAdminSwitchesFrom(Object name) {
    return 'Switches from “$name”';
  }

  @override
  String get rdAdminTeachersHint => 'Who teaches which player';

  @override
  String get rdAdminTeam => 'Team';

  @override
  String get rdAdminTeamHint => 'Meetings, topics & tasks of this group';

  @override
  String get rdAdminTypes => 'Event types';

  @override
  String rdAdminTypesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count types',
      one: '1 type',
    );
    return '$_temp0';
  }

  @override
  String get rdAdminTypesHint =>
      'Defaults for new events such as time and status';

  @override
  String get rdAdminUnused => 'Not used yet';

  @override
  String get rdAdminUnusedNote =>
      'What is not used yet is listed here with one sentence on what it is good for. Once used or switched on, it moves to its section.';

  @override
  String get rdAdminUnusedParents =>
      'Parents see their children\'s events and attendance and excuse them.';

  @override
  String get rdAdminUnusedSharing =>
      'A link shows your list of works, no sign-in needed.';

  @override
  String get rdAdminUnusedTeachers =>
      'Who teaches which player, with a list of students per teacher.';

  @override
  String get rdAdminViewersHint => 'See everything, change nothing';

  @override
  String get rdAdminVisibility => 'What members see';

  @override
  String get rdAdminWorkHistory => 'Played works';

  @override
  String get rdCreateFormAllDayHint =>
      'All day, as configured for this event type.';

  @override
  String get rdCreateFormCustomTimes => 'Your adjusted times are kept.';

  @override
  String rdCreateFormInvited(Object circle) {
    return 'Invited: $circle';
  }

  @override
  String get rdCreateFormNoDates =>
      'No dates selected. Check the recurrence and skipped holidays.';

  @override
  String get rdCreateFormNoEventTypes =>
      'No event type has been set up for this section yet.';

  @override
  String get rdCreateFormOptions => 'More options';

  @override
  String get rdCreateFormPlaceHint => 'Add a location · optional';

  @override
  String get rdCreateFormRepeat => 'Repeat';

  @override
  String get rdCreateFormScopeChanged =>
      'The group or account has changed. Reopen the form to create an event there.';

  @override
  String get rdCreateFormTitleHint => 'Add a title';

  @override
  String get rdCreateFormTypeDefaults => 'Times taken from the event type.';

  @override
  String get rdCreateFormWhat => 'What is happening?';

  @override
  String get rdCreateFormWhen => 'When?';

  @override
  String get rdCreateMenuClose => 'Close choices';

  @override
  String rdCreateMenuEvent(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Orchestra event',
      'choir': 'Choir event',
      'other': 'Event',
    });
    return '$_temp0';
  }

  @override
  String get rdCreateMenuEventHint => 'Event with attendance';

  @override
  String get rdCreateMenuMeetingHint => 'Agenda and minutes';

  @override
  String get rdCriticalAddAnd => 'and also …';

  @override
  String rdCriticalAlsoRule(Object rule) {
    return 'also “$rule”';
  }

  @override
  String get rdCriticalAnd => 'and';

  @override
  String rdCriticalAndElsewhere(Object name) {
    return 'Combining with “and” works in the rule “$name”.';
  }

  @override
  String get rdCriticalAtLeast => 'At least';

  @override
  String get rdCriticalChange => 'Change';

  @override
  String get rdCriticalDays => 'Days';

  @override
  String rdCriticalHitCount(num count, Object what) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$what $count times',
      one: '$what once',
    );
    return '$_temp0';
  }

  @override
  String rdCriticalHitPercent(Object percent, Object what) {
    return '$what at $percent % of Termine';
  }

  @override
  String get rdCriticalListFoot =>
      'Checked every morning and after every change. After “Talked to person” a person starts counting again from zero.';

  @override
  String rdCriticalListNow(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problem cases right now',
      one: '1 problem case right now',
      zero: 'No problem case right now',
    );
    return '$_temp0';
  }

  @override
  String get rdCriticalListShow => 'Show people';

  @override
  String get rdCriticalMembersEmpty => 'Nobody is a problem case right now.';

  @override
  String get rdCriticalMembersIntro =>
      'Who currently matches a rule, with the reason. Tap to open the person.';

  @override
  String get rdCriticalMembersIntroLead =>
      'Who currently matches a rule, with the reason. After a conversation, log it here and the person starts counting again from zero.';

  @override
  String get rdCriticalMembersTitle => 'Current problem cases';

  @override
  String get rdCriticalModeCount => 'Count';

  @override
  String get rdCriticalModePercent => 'Share';

  @override
  String get rdCriticalMore => 'More settings';

  @override
  String get rdCriticalName => 'Name';

  @override
  String get rdCriticalNamePh => 'e.g. Often absent';

  @override
  String rdCriticalNames(Object names, Object count) {
    return '$names and $count more';
  }

  @override
  String get rdCriticalNoRuleNow => 'No rule matches any more';

  @override
  String get rdCriticalOr => ' or ';

  @override
  String get rdCriticalOwnRule => 'Own rule';

  @override
  String get rdCriticalPeriodAll => 'overall';

  @override
  String rdCriticalPeriodDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in the last $count days',
      one: 'in the last day',
    );
    return '$_temp0';
  }

  @override
  String get rdCriticalPeriodOther => 'Other number of days …';

  @override
  String get rdCriticalPeriodSeason => 'since the season started';

  @override
  String rdCriticalPeriodSince(Object types) {
    return 'since the last “$types” event';
  }

  @override
  String get rdCriticalPeriodSinceAny =>
      'since the last event of the chosen type';

  @override
  String get rdCriticalPeriodSinceOption => 'Since the last event of a type …';

  @override
  String get rdCriticalPresentWarning =>
      '“Present” counts as a problem here too. Is that intended?';

  @override
  String get rdCriticalPresetAbsent => 'Often absent';

  @override
  String get rdCriticalPresetLate => 'Often late';

  @override
  String get rdCriticalPresetRarely => 'Rarely there';

  @override
  String get rdCriticalPreviewError =>
      'The preview is not available right now.';

  @override
  String rdCriticalPreviewLast(Object date) {
    return 'last $date';
  }

  @override
  String get rdCriticalPreviewLoading => 'Calculating preview …';

  @override
  String rdCriticalPreviewMore(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more people',
      one: 'and 1 more person',
    );
    return '$_temp0';
  }

  @override
  String rdCriticalPreviewOf(Object matching, Object total) {
    return '$matching of $total Termine';
  }

  @override
  String get rdCriticalPreviewSolveHint =>
      'After a conversation, a person only counts from that day on.';

  @override
  String rdCriticalPreviewTimes(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: 'once',
    );
    return '$_temp0';
  }

  @override
  String rdCriticalPreviewTitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hits $count people right now',
      one: 'Hits 1 person right now',
      zero: 'Hits nobody right now',
    );
    return '$_temp0';
  }

  @override
  String rdCriticalReasonDetail(Object period, Object rule) {
    return '$period · rule “$rule”';
  }

  @override
  String get rdCriticalRemoveAnd => 'Remove condition';

  @override
  String get rdCriticalRulesEdit => 'Edit rules';

  @override
  String get rdCriticalSentenceLead => 'A problem case is anyone who';

  @override
  String get rdCriticalSentenceTypes => ', at';

  @override
  String get rdCriticalSheetPeriod => 'Period';

  @override
  String get rdCriticalSheetSinceTypes => 'Since the last event of which type?';

  @override
  String get rdCriticalSheetThreshold => 'How often?';

  @override
  String get rdCriticalSheetTypes => 'Which Termine?';

  @override
  String get rdCriticalSheetWhat => 'What counts?';

  @override
  String get rdCriticalSinceTypesHint =>
      'Counting starts after the most recent past event of this type and restarts on its own after the next one.';

  @override
  String get rdCriticalSinceTypesRequired =>
      'Please select at least one event type.';

  @override
  String rdCriticalSolveHint(Object name) {
    return 'After saving, $name starts counting again from zero.';
  }

  @override
  String rdCriticalSummary(Object threshold, Object what, Object period) {
    return '$what $threshold $period';
  }

  @override
  String get rdCriticalTalk => 'Log conversation';

  @override
  String rdCriticalTalkFor(Object name) {
    return 'Log conversation with $name';
  }

  @override
  String rdCriticalTalkHint(Object name) {
    return 'From today on, $name starts counting again from zero. The note appears in the history.';
  }

  @override
  String get rdCriticalTalkNote => 'Note (optional)';

  @override
  String get rdCriticalTalkNoteHint => 'What was discussed?';

  @override
  String rdCriticalTalkSaved(Object name) {
    return 'Conversation with $name logged';
  }

  @override
  String rdCriticalTalkTitle(Object name) {
    return 'Talked to $name';
  }

  @override
  String rdCriticalThresholdCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'at least $count times',
      one: 'at least once',
    );
    return '$_temp0';
  }

  @override
  String rdCriticalThresholdCountText(Object count) {
    return 'at least $count times';
  }

  @override
  String rdCriticalThresholdPercent(Object percent) {
    return 'at $percent % of Termine or more';
  }

  @override
  String get rdCriticalTypesAll => 'all Termine';

  @override
  String get rdCriticalVerbHad => '';

  @override
  String get rdCriticalVerbHas => '';

  @override
  String get rdCriticalVerbIs => '';

  @override
  String get rdCriticalWhatAbsent => 'missed without excuse';

  @override
  String get rdCriticalWhatAbsentAll => 'missed (excused too)';

  @override
  String rdCriticalWhatCustom(Object statuses) {
    return 'status $statuses';
  }

  @override
  String get rdCriticalWhatLate => 'came late';

  @override
  String get rdCriticalWhatPick => 'Own selection …';

  @override
  String get rdCriticalWhatPickHint =>
      'These statuses count. Choose at least one.';

  @override
  String get rdDataAddColumn => 'Add column';

  @override
  String get rdDataAddOwn => 'Add own column';

  @override
  String get rdDataAttendance => 'Attendance';

  @override
  String get rdDataBack => 'Statistics & data';

  @override
  String get rdDataCertificates => 'Certificates';

  @override
  String rdDataCertificatesCreate(Object count) {
    return 'Create certificates for $count people';
  }

  @override
  String rdDataCertificatesFor(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'For which $_temp0 should certificates be created?';
  }

  @override
  String get rdDataColumns => 'Columns';

  @override
  String rdDataColumnsCount(Object count) {
    return '$count columns';
  }

  @override
  String get rdDataColumnsHint =>
      'Drag to sort. Own columns stay empty, e.g. to fill in on paper.';

  @override
  String get rdDataExportTitle => 'Export';

  @override
  String rdDataFile(Object name) {
    return 'File: $name';
  }

  @override
  String get rdDataFormat => 'Format';

  @override
  String rdDataGroupCount(Object count) {
    return '$count people';
  }

  @override
  String get rdDataMembers => 'Member list';

  @override
  String get rdDataOwnEmpty => 'Own column, stays empty';

  @override
  String get rdDataSort => 'Sort by';

  @override
  String get rdDataWhat => 'What';

  @override
  String get rdHelperFormHint =>
      'Helpers are only added to events up to this day, never count as a problem case and are archived automatically afterwards.';

  @override
  String get rdHelperLastDay => 'Last day';

  @override
  String get rdHelperPersonHint =>
      'Only added to events up to this day and archived automatically afterwards.';

  @override
  String get rdHelperSwitchHint =>
      'Only joins for a while, e.g. for one concert';

  @override
  String get rdHelperTitle => 'Helper';

  @override
  String rdHelperUntil(Object date) {
    return 'Helper until $date';
  }

  @override
  String get rdOrgArchiveNote =>
      'The members are archived here. People with an account get a message.';

  @override
  String get rdOrgBack => 'Organisation';

  @override
  String get rdOrgBadge => 'ORG';

  @override
  String get rdOrgBadgeAdHoc => 'ORG plan';

  @override
  String rdOrgBadgeGroup(Object group) {
    return 'ORG · $group';
  }

  @override
  String get rdOrgCreate => 'Create or link organisation';

  @override
  String get rdOrgEventsTabPlans => 'Run sheets';

  @override
  String get rdOrgFieldDelete => 'Delete field';

  @override
  String get rdOrgFieldDeleteHint =>
      'The values of all persons of the organisation are deleted too.';

  @override
  String get rdOrgFieldEdit => 'Field';

  @override
  String get rdOrgFieldNew => 'New field';

  @override
  String get rdOrgFieldSharedHint =>
      'Shared across all groups in your organisation';

  @override
  String get rdOrgFieldTypeFixed =>
      'The type cannot be changed after the field was created.';

  @override
  String get rdOrgFieldsAdd => 'Add field';

  @override
  String get rdOrgFieldsEmpty => 'No shared custom fields yet.';

  @override
  String get rdOrgFieldsSaving => 'Saving change …';

  @override
  String get rdOrgFilter => 'Filter';

  @override
  String rdOrgFilterGroup(Object group) {
    return 'In $group';
  }

  @override
  String rdOrgFilterOlder(Object date) {
    return 'Older than $date';
  }

  @override
  String rdOrgFilterYounger(Object date) {
    return 'Younger than $date';
  }

  @override
  String get rdOrgGaKey => 'Connection key';

  @override
  String rdOrgGaKeyActive(Object hint) {
    return 'Active, ends in …$hint';
  }

  @override
  String get rdOrgGaNoKey => 'Not connected yet';

  @override
  String get rdOrgGroupsManageOrg => 'Manage organisation';

  @override
  String get rdOrgGroupsOtherSection => 'Other groups';

  @override
  String get rdOrgHandover => 'Transfer members';

  @override
  String get rdOrgHandoverAssignAll => 'Assign all';

  @override
  String get rdOrgHandoverBackMembers => 'Members';

  @override
  String get rdOrgHandoverBackStep1 => 'Target & mode';

  @override
  String get rdOrgHandoverChange => 'Change';

  @override
  String rdOrgHandoverConfirm(num count, Object tenant, Object note) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return 'Do you really want to transfer $_temp0 to “$tenant”? $note';
  }

  @override
  String get rdOrgHandoverContinue => 'Next';

  @override
  String get rdOrgHandoverDeselectAll => 'Deselect all';

  @override
  String get rdOrgHandoverIntro =>
      'Choose a target group and decide whether the members stay here too or move completely.';

  @override
  String get rdOrgHandoverModeMoveShort => 'Move completely';

  @override
  String get rdOrgHandoverModeStayShort => 'Stay here too';

  @override
  String get rdOrgHandoverSearchHint => 'Search member…';

  @override
  String get rdOrgHandoverSelectMembers => 'Select members';

  @override
  String rdOrgHandoverSelectedCount(Object count) {
    return '$count selected';
  }

  @override
  String get rdOrgHandoverTarget => 'Target group';

  @override
  String get rdOrgHandoverToGroup => 'To group';

  @override
  String rdOrgHere(Object group) {
    return 'Here: $group';
  }

  @override
  String rdOrgInOrgSubtitle(Object org) {
    return 'in $org';
  }

  @override
  String get rdOrgInfoButtonTooltip => 'What is an organisation?';

  @override
  String get rdOrgInfoGroupBoundary =>
      'Events, attendance, messages and team tasks always belong to your individual group.';

  @override
  String get rdOrgInfoPeopleBody =>
      'Linked people and ORG custom fields stay in sync across all groups.';

  @override
  String get rdOrgInfoPeopleTitle => 'People & ORG fields';

  @override
  String get rdOrgInfoPlansBody =>
      'Published schedules for leads of all groups and the public link. Members of other groups do not see them.';

  @override
  String get rdOrgInfoPlansTitle => 'Org plans';

  @override
  String get rdOrgInfoSharedLabel => 'Shared across the organisation';

  @override
  String rdOrgInfoSubtitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count connected groups',
      one: '1 connected group',
    );
    return '$_temp0';
  }

  @override
  String get rdOrgInfoWorksBody =>
      'Shared plan templates, PDF logo and cross-group work search.';

  @override
  String get rdOrgInfoWorksTitle => 'Works, templates & branding';

  @override
  String get rdOrgKeepMove => 'No, they move completely';

  @override
  String get rdOrgKeepMoveHint => 'Archived here after the transfer.';

  @override
  String rdOrgKeepMoveHintRequest(Object tenant) {
    return 'Archived here once $tenant confirms.';
  }

  @override
  String rdOrgKeepQuestion(Object source) {
    return 'Do the members stay in $source?';
  }

  @override
  String get rdOrgKeepQuestionFallbackGroup => 'this group';

  @override
  String get rdOrgKeepStay => 'Yes, they stay here too';

  @override
  String get rdOrgKeepStayHint => 'Active in both groups afterwards.';

  @override
  String get rdOrgLinkIntro =>
      'Linked people keep name, birthday, email and phone in sync across all groups.';

  @override
  String get rdOrgLinkPersonsHint => 'The same person in several groups';

  @override
  String get rdOrgLiveActivityOrgPlans => 'ORG plans of other groups';

  @override
  String get rdOrgLiveActivityOrgPlansHint =>
      'Shows running org plans of other groups in your organisation on this device (even if you are not scheduled there).';

  @override
  String get rdOrgName => 'Name';

  @override
  String get rdOrgNoOtherGroups => 'The organisation has no other group.';

  @override
  String get rdOrgNoneAdminOnly =>
      'This group is not in an organisation. Only admins can manage organisations.';

  @override
  String get rdOrgNoneIntro =>
      'Create an organisation or link this group to an existing one. Then you can connect people across all groups and share plans.';

  @override
  String get rdOrgNoneTitle => 'No organisation';

  @override
  String rdOrgOrgIntro(Object org, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return '$org connects $_temp0. Settings here apply across all groups — events, attendance and team tasks stay in your group.';
  }

  @override
  String rdOrgPeopleCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String get rdOrgPersonFields => 'Shared custom fields';

  @override
  String get rdOrgPlanBackClose => 'Close';

  @override
  String get rdOrgPlanBackPlans => 'Run sheets';

  @override
  String rdOrgPlanSwitchGroup(Object group) {
    return 'Open in “$group”';
  }

  @override
  String rdOrgPlanToggleHint(Object org) {
    return 'Visible to leads of all groups in $org (and via the org plan link) — not to members of other groups.';
  }

  @override
  String get rdOrgPlansCreateAction => 'New run sheet';

  @override
  String get rdOrgPlansEmptyAll =>
      'No run sheets yet. Tap “+” to create a free plan for services or external events.';

  @override
  String get rdOrgPlansFreeBadge => 'Free plan';

  @override
  String get rdOrgPlansFreeSection => 'Free & external plans';

  @override
  String get rdOrgPlansNoDate => 'No date';

  @override
  String rdOrgPlansOrgSection(Object org) {
    return 'Org plans · $org';
  }

  @override
  String get rdOrgPlansPastRow => 'Past run sheets';

  @override
  String get rdOrgPlansShareableBadge => 'Shareable link';

  @override
  String rdOrgRequest(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Send $count requests',
      one: 'Send 1 request',
    );
    return '$_temp0';
  }

  @override
  String rdOrgRequestNote(Object tenant) {
    return 'You are not a lead of “$tenant”. Your selection is sent there as a request first.';
  }

  @override
  String get rdOrgSectionGroups => 'Groups';

  @override
  String get rdOrgSectionPlansWorks => 'Plans and works';

  @override
  String get rdOrgSongSource => 'Works from';

  @override
  String get rdOrgSongSyncIntro =>
      'Use the works of another group. All changes are saved there.';

  @override
  String get rdOrgStayNote => 'The members stay active here.';

  @override
  String rdOrgStep2Sub(num count, Object tenant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return 'For $_temp0 in $tenant. Pre-assigned automatically — tap to change.';
  }

  @override
  String rdOrgStep2Title(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Assign instruments',
      'choir': 'Assign voices',
      'other': 'Assign subgroups',
    });
    return '$_temp0';
  }

  @override
  String rdOrgStep3SummaryMoveDirect(num count, Object source) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count members are',
      one: 'The member is',
    );
    return 'Full transfer: $_temp0 archived in $source after the transfer.';
  }

  @override
  String rdOrgStep3SummaryMoveRequest(num count, Object source, Object tenant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count members are',
      one: 'The member is',
    );
    return 'Full transfer: $_temp0 archived in $source once $tenant confirms.';
  }

  @override
  String rdOrgStep3SummaryStayDirect(num count, Object source) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count members stay',
      one: 'The member stays',
    );
    return '$_temp0 active in $source too.';
  }

  @override
  String rdOrgStep3SummaryStayRequest(Object tenant, num count, Object source) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count members stay',
      one: 'The member stays',
    );
    return 'Request to $tenant: $_temp0 active in $source too.';
  }

  @override
  String rdOrgStepOf(Object step, Object total) {
    return 'Step $step of $total';
  }

  @override
  String get rdOrgTakeOver => 'Take over';

  @override
  String get rdOrgThisGroup => 'This group';

  @override
  String get rdOrgTodayEyebrow => 'Today in the organisation';

  @override
  String get rdOrgTodayFreeEyebrow => 'Today · Run sheet';

  @override
  String get rdOrgTodayFreeLiveEyebrow => 'Live now · Run sheet';

  @override
  String get rdOrgTodayLiveEyebrow => 'Live now · ORG plan';

  @override
  String rdOrgTransfer(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Transfer $count members',
      one: 'Transfer 1 member',
    );
    return '$_temp0';
  }

  @override
  String get rdOrgUnlink => 'Leave organisation';

  @override
  String get rdOrgWorks => 'Works of the organisation';

  @override
  String get rdOrgWorksHint => 'Find and take over works of other groups';

  @override
  String get rdOrgWorksNoPermission =>
      'Only admins and leads of a group in an organisation can search works across the organisation.';

  @override
  String rdOrgWorksSearchInOrg(Object org) {
    return 'Search in $org';
  }

  @override
  String get rdOrgWorksSearchInOrgHint =>
      'No match in this group. You can search across the other groups of your organisation.';

  @override
  String get rdPeopleGroupSwitched =>
      'The group was switched. Nothing was saved.';

  @override
  String get rdPeoplePauseFrom => 'From';

  @override
  String get rdPeoplePauseHint =>
      'A start in the past also removes the person from the events from that day. With an end date they become active again automatically.';

  @override
  String get rdPeoplePauseNoEnd => 'No end';

  @override
  String rdPeoplePauseOthersHint(Object name) {
    return '$name is also in these groups. Choose where the pause should apply as well.';
  }

  @override
  String get rdPeoplePauseOthersTitle => 'Also pause in other groups?';

  @override
  String get rdPeoplePauseReasonHint => 'Enter a reason';

  @override
  String get rdPeoplePauseSelfHint =>
      'While you are paused you are not part of any new event. With an end date you are back automatically afterwards.';

  @override
  String rdPeoplePauseTitle(Object name) {
    return 'Pause $name';
  }

  @override
  String get rdPeoplePauseToday => 'Today';

  @override
  String get rdPeoplePauseUntil => 'Until';

  @override
  String get rdPeopleReviewApprove => 'Accept';

  @override
  String get rdPeopleReviewDetails => 'Details';

  @override
  String get rdPeopleReviewDone => 'This request has already been handled.';

  @override
  String get rdPeopleReviewDuplicateHint =>
      'This person may already exist here. Merging moves the registration into the existing person.';

  @override
  String get rdPeopleReviewDuplicateTitle => 'Possible duplicate';

  @override
  String rdPeopleReviewRequestedOn(Object date) {
    return 'Request from $date';
  }

  @override
  String get rdPeopleReviewTitle => 'Review request';

  @override
  String get rdPeopleRoleOwnAdmin =>
      'You cannot remove your own admin role. Please ask another admin to do it.';

  @override
  String get rdPeopleRuleHintOther =>
      'New events on these days are automatically marked as excused. This person will not be assigned to duties then.';

  @override
  String get rdPeopleTeacherAdd => 'New teacher';

  @override
  String rdPeopleTeacherNone(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'There is no teacher for this $_temp0 yet.';
  }

  @override
  String get rdPeopleTransferChoose => 'Choose';

  @override
  String rdPeopleTransferNoGroups(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'No $_temp0';
  }

  @override
  String get rdPeopleTransferNoTargets =>
      'There are no other groups in your organisation.';

  @override
  String get rdPeopleTransferTarget => 'Target group';

  @override
  String rdPeopleTransferTitle(Object name) {
    return 'Transfer $name';
  }

  @override
  String get rdPersonAccount => 'Account';

  @override
  String rdPersonAccountSheetHint(Object email) {
    return 'Signs in with $email.';
  }

  @override
  String get rdPersonDelete => 'Delete person';

  @override
  String get rdPersonDeleteConfirm => 'Delete for good';

  @override
  String get rdPersonDeleteInsteadLeave => 'Record leaving instead';

  @override
  String get rdPersonDeleteMessage =>
      'Everything about this person is lost: history, attendance, notes and absences. This cannot be undone.\n\nDeleting is for persons created twice or by mistake. Anyone who leaves the group gets a leaving record.';

  @override
  String rdPersonDeleteTitle(Object name) {
    return 'Delete $name for good?';
  }

  @override
  String get rdPersonDeleted => 'The person was deleted.';

  @override
  String get rdPersonEditInGroup => 'In the group';

  @override
  String get rdPersonEditNotesLabel => 'Note · leads only';

  @override
  String get rdPersonEditPersonal => 'Personal';

  @override
  String rdPersonHistoryShowAll(Object count) {
    return 'Show all $count entries';
  }

  @override
  String get rdPersonHistoryShowLess => 'Show less';

  @override
  String get rdPersonLeave => 'Record leaving';

  @override
  String get rdPersonLeaveHint => 'Leaves the group, stays in the archive';

  @override
  String get rdPersonLeaveSheetHint =>
      'The person disappears from the list and upcoming events and can no longer sign in here. History and attendance stay. You can restore them any time under Members › ••• › Archive.';

  @override
  String rdPersonLeaveTitle(Object name) {
    return 'Record that $name left';
  }

  @override
  String get rdPersonLeft => 'Leaving was recorded.';

  @override
  String get rdPersonMenuDeleteHint =>
      '“Delete person” is at the bottom of “Edit”.';

  @override
  String get rdPersonPauseHint =>
      'Not counted for a while, e.g. parental leave';

  @override
  String get rdPersonResumeHint => 'Is added to new events again';

  @override
  String get rdPersonTransferHere => 'And here?';

  @override
  String get rdPersonTransferHint => 'Stay here too or move completely';

  @override
  String rdPersonTransferMove(Object name) {
    return '$name moves completely';
  }

  @override
  String get rdPersonTransferMoveHint => 'Leaving is recorded here';

  @override
  String rdPersonTransferStay(Object name) {
    return '$name stays here too';
  }

  @override
  String get rdPersonTransferStayHint => 'Member of both groups';

  @override
  String get rdRolesAdjustable => 'Adjustable';

  @override
  String get rdRolesAlways => 'May always';

  @override
  String get rdRolesAssignNote =>
      'You change a person’s role at the person under “Account” › “Role”.';

  @override
  String rdRolesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
      zero: 'Nobody yet',
    );
    return '$_temp0';
  }

  @override
  String get rdRolesFixedAll => 'Everything in this group';

  @override
  String get rdRolesFixedAllHint => 'Also add and remove admins';

  @override
  String get rdRolesFixedAttendance => 'Record the attendance of an event';

  @override
  String get rdRolesFixedManage => 'Manage members and events';

  @override
  String get rdRolesFixedManageWorks => 'Manage works and sheet music';

  @override
  String get rdRolesFixedMyVoice => 'See “My section”';

  @override
  String rdRolesFixedMyVoiceHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'the own instrument',
      'choir': 'the own voice',
      'other': 'the own subgroup',
    });
    return 'Contact and absences of $_temp0';
  }

  @override
  String get rdRolesFixedOwnRole => 'Everything the own role may do';

  @override
  String get rdRolesFixedOwnRoleHint => 'Member or helper';

  @override
  String get rdRolesFixedSettings => 'Change settings and roles';

  @override
  String get rdRolesFixedSignup => 'Sign in and out of events';

  @override
  String get rdRolesFixedWorks => 'See works and sheet music';

  @override
  String get rdRolesForAll => 'For everyone in the group';

  @override
  String get rdRolesHelperHint => 'Record the attendance';

  @override
  String get rdRolesIntro => 'Choose a role to see what it may do.';

  @override
  String get rdRolesLeaderAddOn => 'An add-on to member or helper.';

  @override
  String get rdRolesLeaderHint => 'See “My section”';

  @override
  String get rdRolesLeaderNote =>
      'Who is a section leader is set at the person.';

  @override
  String rdRolesLeaderOwnAlready(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'their own instrument',
      'choir': 'their own voice',
      'other': 'their own subgroup',
    });
    return 'Helpers already record only the attendance of $_temp0. That also applies to section leaders.';
  }

  @override
  String get rdRolesLeads => 'Leadership';

  @override
  String get rdRolesMemberHint => 'Sign in and out';

  @override
  String get rdRolesMembersHelpers => 'Members and helpers';

  @override
  String get rdRolesNever => 'May never';

  @override
  String get rdRolesNeverAdmins => 'Add or remove admins';

  @override
  String get rdRolesNeverAdminsHint => 'Admins only';

  @override
  String get rdRolesNeverAttendance => 'Record the attendance of others';

  @override
  String get rdRolesNeverAttendanceHint =>
      'Helpers, admins and persons in charge only';

  @override
  String get rdRolesNeverLead => 'Manage members, change settings';

  @override
  String get rdRolesNeverLeadHint => 'Admins and persons in charge only';

  @override
  String get rdRolesNoPeople => 'Nobody has this role yet.';

  @override
  String rdRolesOtherAccounts(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more accounts',
      one: '1 more account',
    );
    return '$_temp0 without a person in this group.';
  }

  @override
  String get rdRolesOthers => 'Other access';

  @override
  String get rdRolesPeople => 'People';

  @override
  String get rdRolesResponsible => 'Persons in charge';

  @override
  String get rdRolesResponsibleHint => 'Lead the group';

  @override
  String get rdRolesSavedHint => 'Every switch is saved right away.';

  @override
  String get rdRolesSees => 'Sees';

  @override
  String get rdSettingsAddRule => 'Add rule';

  @override
  String get rdSettingsAllEvents => 'Show all events';

  @override
  String get rdSettingsAllEventsHint =>
      'Members also see events they are not invited to';

  @override
  String get rdSettingsAllowRegister => 'Allow self sign-up';

  @override
  String get rdSettingsAllowRegisterHint => 'New persons sign up via a link';

  @override
  String get rdSettingsAutoApprove => 'Approve new ones automatically';

  @override
  String get rdSettingsAutoApproveHint =>
      'Otherwise you review every sign-up before the person joins';

  @override
  String get rdSettingsBack => 'Group';

  @override
  String get rdSettingsBrandingIntro =>
      'Logo and text appear subtly on exported plans and lists. Applies to all groups of the organisation.';

  @override
  String get rdSettingsBrandingLogoHint => 'Image file, at most 2 MB';

  @override
  String get rdSettingsBrandingLogoRemoved => 'Logo removed';

  @override
  String get rdSettingsBrandingLogoSaved => 'Logo saved';

  @override
  String get rdSettingsBrandingNoOrg =>
      'Branding is only available for groups in an organisation. This group is not in one.';

  @override
  String get rdSettingsBrandingNoText => 'No text';

  @override
  String get rdSettingsBrandingRemoveLogo => 'Remove logo?';

  @override
  String get rdSettingsBrandingTitle => 'Branding';

  @override
  String get rdSettingsBrandingToOrg => 'To the organisation';

  @override
  String get rdSettingsCopyRegisterLink => 'Copy sign-up link';

  @override
  String get rdSettingsCopyWorksLink => 'Copy works link';

  @override
  String get rdSettingsCriticalHint =>
      'Rules decide when a person counts as a problem case.';

  @override
  String get rdSettingsEmptyValue => 'Please enter a value.';

  @override
  String get rdSettingsFilesForAll => 'File storage readable for everyone';

  @override
  String get rdSettingsFilesForAllHint =>
      'Otherwise only admins, responsibles and helpers. Only admins and responsibles can upload.';

  @override
  String get rdSettingsHolidays => 'Show holidays';

  @override
  String get rdSettingsHolidaysHint =>
      'Highlighted when creating events (Germany only)';

  @override
  String get rdSettingsInfoText => 'Note for those not invited';

  @override
  String get rdSettingsMembersList => 'Members tab for everyone';

  @override
  String rdSettingsMembersListHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra':
          'Members, helpers and section leaders also see who plays which instrument',
      'choir':
          'Members, helpers and section leaders also see who sings which voice',
      'other':
          'Members, helpers and section leaders also see who is in which subgroup',
    });
    return '$_temp0';
  }

  @override
  String get rdSettingsName => 'Name';

  @override
  String get rdSettingsPermAbsence => 'Enter own absence';

  @override
  String get rdSettingsPermAbsenceHint =>
      'Excuse themselves for a period, e.g. for holidays';

  @override
  String rdSettingsPermAllGroups(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'Record all $_temp0';
  }

  @override
  String rdSettingsPermAllGroupsHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Off: only the attendance of their own $_temp0';
  }

  @override
  String get rdSettingsPermChecklist => 'See the event checklist';

  @override
  String get rdSettingsPermChecklistHint =>
      'The tasks to be done before an event';

  @override
  String get rdSettingsPermCreate => 'Create events';

  @override
  String get rdSettingsPermCreateHint => 'Off: cannot create new events';

  @override
  String get rdSettingsPermHelperNote =>
      'Also applies to helpers who are section leaders. They always see notes and the checklist.';

  @override
  String get rdSettingsPermLeaderDiffers =>
      'Still set differently for section leaders, toggle once to align.';

  @override
  String get rdSettingsPermLeaderOwnOnly =>
      'Section leaders only their section';

  @override
  String get rdSettingsPermLeaderOwnOnlyHint =>
      'Helpers who are section leaders only record the attendance of their own section';

  @override
  String get rdSettingsPermMemberNote =>
      'Also applies to members who are section leaders.';

  @override
  String get rdSettingsPermNotes => 'See notes on persons';

  @override
  String get rdSettingsPermNotesHint => 'In an event\'s attendance';

  @override
  String get rdSettingsPermPause => 'Pause themselves';

  @override
  String get rdSettingsPermPauseHint =>
      'Pause and come back under “More”. Applies to everyone with an own profile, helpers too.';

  @override
  String get rdSettingsRegion => 'State';

  @override
  String get rdSettingsRegisterFields => 'Fields on sign-up';

  @override
  String rdSettingsRegisterFieldsHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'All selected fields are required. First name, last name and $_temp0 are always included.';
  }

  @override
  String get rdSettingsRegisterOffConfirm => 'Turn off';

  @override
  String get rdSettingsRegisterOffMessage =>
      'The sign-up link you handed out stops working. Turning it on again later creates a new link.';

  @override
  String get rdSettingsRegisterOffTitle => 'Turn off self sign-up?';

  @override
  String get rdSettingsRuleAnd => 'And';

  @override
  String get rdSettingsRuleCounts => 'What counts';

  @override
  String get rdSettingsRuleDays => 'Days';

  @override
  String get rdSettingsRuleEditTitle => 'Rule';

  @override
  String get rdSettingsRuleName => 'Name';

  @override
  String get rdSettingsRuleNewTitle => 'New rule';

  @override
  String get rdSettingsRuleOr => 'Or';

  @override
  String get rdSettingsRulePeriod => 'Period';

  @override
  String get rdSettingsRulePeriodAll => 'Always';

  @override
  String get rdSettingsRulePeriodAllHint => 'The whole history is counted.';

  @override
  String get rdSettingsRulePeriodDays => 'Last days';

  @override
  String get rdSettingsRulePeriodSeason => 'Season';

  @override
  String get rdSettingsRulePeriodSeasonHint =>
      'Counted from the start of the season.';

  @override
  String get rdSettingsRuleStatusHint =>
      'These statuses count. Choose at least one.';

  @override
  String get rdSettingsRuleThreshold => 'Critical from';

  @override
  String get rdSettingsRuleTypes => 'Event types';

  @override
  String get rdSettingsRuleValueInvalid =>
      'Please enter a number greater than 0.';

  @override
  String get rdSettingsSaveFailed => 'Could not be saved. Please try again.';

  @override
  String get rdSettingsSeasonHint =>
      'The attendance rate counts from this date';

  @override
  String rdSettingsSeasonSaved(Object date) {
    return 'Season start: $date';
  }

  @override
  String get rdSettingsSeasonStart => 'Season start';

  @override
  String get rdSettingsShareWorksHint =>
      'Anyone with the link can view the works';

  @override
  String get rdSettingsShiftPresent => 'Work and shifts count as present';

  @override
  String get rdSettingsShiftPresentHint =>
      'Applies when someone is excused for work or a shift';

  @override
  String get rdSettingsShortName => 'Short name';

  @override
  String get rdSettingsShortNameHint =>
      'Short form for tight spots and export file names';

  @override
  String get rdSettingsTeachers => 'Track teachers';

  @override
  String get rdSettingsTeachersHint =>
      'Record for each person who teaches them';

  @override
  String get rdSettingsUndo => 'Undo';

  @override
  String rdSidebarGroupsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return '$_temp0';
  }

  @override
  String get rdSidebarLead => 'Leadership';

  @override
  String get rdSidebarOverview => 'Overview';

  @override
  String get rdSidebarPersonal => 'Personal';

  @override
  String get rdStatsAge => 'Age';

  @override
  String rdStatsAgeAvgGroup(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Average age per $_temp0';
  }

  @override
  String rdStatsAgeBucket(Object from, Object to) {
    return '$from–$to years';
  }

  @override
  String get rdStatsAgeHint => 'Active members with a birthday';

  @override
  String get rdStatsAgeNone =>
      'None of the active members has a birthday entered.';

  @override
  String rdStatsAgeYears(Object years) {
    return '$years y';
  }

  @override
  String get rdStatsAllThere => 'All there';

  @override
  String rdStatsAvgLine(Object percent) {
    return 'Line = avg $percent';
  }

  @override
  String rdStatsBar(Object day, Object title, Object percent) {
    return '$day · $title: $percent %';
  }

  @override
  String rdStatsBarsHint(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The last $count events, tap to see who was missing',
      one: '1 event, tap to see who was missing',
    );
    return '$_temp0';
  }

  @override
  String get rdStatsByType => 'Events by type';

  @override
  String get rdStatsByTypeHint => 'Tap to show only this type.';

  @override
  String get rdStatsColAbsent => 'Abs.';

  @override
  String get rdStatsColDate => 'Date';

  @override
  String get rdStatsColEvent => 'Event';

  @override
  String get rdStatsColEvents => 'Events';

  @override
  String get rdStatsColExcused => 'Exc.';

  @override
  String get rdStatsColLate => 'Late';

  @override
  String get rdStatsColName => 'Name';

  @override
  String get rdStatsColPresent => 'Pres.';

  @override
  String get rdStatsColQuote => 'Rate';

  @override
  String rdStatsCountAbsent(Object count) {
    return '$count absent';
  }

  @override
  String rdStatsCountExcused(Object count) {
    return '$count excused';
  }

  @override
  String rdStatsCountLate(Object count) {
    return '$count late';
  }

  @override
  String rdStatsCountOpen(Object count) {
    return '$count neutral';
  }

  @override
  String get rdStatsCountedTypes => 'Counts towards the attendance rate';

  @override
  String get rdStatsCountedTypesHint =>
      'Events of these types count for the members, on “Today” and in the statistics. Turn off e.g. for parties or optional events.';

  @override
  String get rdStatsCountedTypesNone => 'No event type';

  @override
  String get rdStatsCountedTypesRow => 'Event types';

  @override
  String rdStatsDeltaDown(Object points) {
    return '−$points vs. before';
  }

  @override
  String rdStatsDeltaDownLong(Object points) {
    return '$points percentage points less than the period before';
  }

  @override
  String get rdStatsDeltaSame => 'same as before';

  @override
  String get rdStatsDeltaSameLong => 'Same as the period before';

  @override
  String rdStatsDeltaUp(Object points) {
    return '+$points vs. before';
  }

  @override
  String rdStatsDeltaUpLong(Object points) {
    return '$points percentage points more than the period before';
  }

  @override
  String get rdStatsEventAllThere => 'Everybody was there.';

  @override
  String get rdStatsEventEmpty => 'There are no entries for this event.';

  @override
  String rdStatsEventGroup(Object label, Object count) {
    return '$label ($count)';
  }

  @override
  String get rdStatsEventOpen => 'Open event';

  @override
  String rdStatsEvents(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String get rdStatsFields => 'Custom fields';

  @override
  String get rdStatsFieldsPaused => 'Include paused';

  @override
  String rdStatsFilterRemove(Object label) {
    return 'Remove filter “$label”';
  }

  @override
  String rdStatsFilterShow(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count events',
      one: 'Show 1 event',
      zero: 'No events',
    );
    return '$_temp0';
  }

  @override
  String get rdStatsFilterTypes => 'Event types';

  @override
  String get rdStatsFilterTypesHint =>
      'Only for this view. Preselected are the types that count towards the attendance rate.';

  @override
  String rdStatsGroupHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Curve: rate per month. Tap to see the people of the $_temp0.';
  }

  @override
  String get rdStatsMembers => 'Members';

  @override
  String get rdStatsMembersActive => 'Active';

  @override
  String get rdStatsMembersLeft => 'Left';

  @override
  String get rdStatsMembersPaused => 'Paused';

  @override
  String get rdStatsMembersTotal => 'Total';

  @override
  String get rdStatsNotable => 'Worth a look';

  @override
  String get rdStatsNotableBest => 'Best event';

  @override
  String rdStatsNotableDrop(Object name) {
    return '$name is slipping';
  }

  @override
  String rdStatsNotableDropDetail(Object now, Object before) {
    return '$now instead of $before in the period before';
  }

  @override
  String rdStatsNotableWeakGroup(String kind, Object name) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Weakest $_temp0: $name';
  }

  @override
  String get rdStatsNotableWeakest => 'Weakest event';

  @override
  String get rdStatsOrgGroups => 'Groups';

  @override
  String rdStatsOrgGroupsAll(Object count) {
    return 'All ($count)';
  }

  @override
  String get rdStatsOrgGroupsHint =>
      'Counts only the people of the chosen groups. The same person in several groups counts once.';

  @override
  String get rdStatsOrgPeople => 'People in all groups';

  @override
  String get rdStatsPersonAllThere => 'Was at every event.';

  @override
  String rdStatsPersonDots(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events, oldest left',
      one: '1 event, oldest left',
    );
    return '$_temp0';
  }

  @override
  String rdStatsPersonLate(Object count) {
    return 'Late ($count)';
  }

  @override
  String rdStatsPersonMissed(Object count) {
    return 'Missed ($count)';
  }

  @override
  String get rdStatsPersonOpen => 'Open person';

  @override
  String get rdStatsPersonSortAbsent => 'Often absent';

  @override
  String get rdStatsPersonSortFewest => 'Fewest first';

  @override
  String get rdStatsPersonSortLate => 'Often late';

  @override
  String get rdStatsPersonSortMost => 'Most first';

  @override
  String get rdStatsPersonSortName => 'Name';

  @override
  String rdStatsPersonSub(
    Object group,
    Object percent,
    Object attended,
    Object total,
  ) {
    return '$group · $percent ($attended of $total)';
  }

  @override
  String get rdStatsRangeCustom => 'Custom …';

  @override
  String get rdStatsRangeFrom => 'From';

  @override
  String get rdStatsRangeSelectTitle => 'Period';

  @override
  String get rdStatsRangeShow => 'Show';

  @override
  String get rdStatsRangeTitle => 'Custom period';

  @override
  String get rdStatsRangeTo => 'To';

  @override
  String get rdStatsSearchEmpty => 'No person matches the search.';

  @override
  String get rdStatsSortBest => 'Best first';

  @override
  String rdStatsSortBy(Object column) {
    return 'Sort by $column';
  }

  @override
  String get rdStatsSortNewest => 'Newest first';

  @override
  String get rdStatsSortOldest => 'Oldest first';

  @override
  String get rdStatsSortWeakest => 'Weakest first';

  @override
  String get rdStatsSplit => 'Status split';

  @override
  String get rdStatsStructure => 'Structure, age & fields';

  @override
  String rdStatsStructureSummary(Object active, Object paused) {
    return '$active active · $paused paused';
  }

  @override
  String get rdStatsTabEvents => 'Events';

  @override
  String get rdStatsTabOverview => 'Overview';

  @override
  String get rdStatsTabPeople => 'People';

  @override
  String get rdStatsTabsLabel => 'Statistics view';

  @override
  String get rdTeacherNewCreate => 'Create';

  @override
  String rdTeacherNewDone(Object name) {
    return '$name created';
  }

  @override
  String get rdTeacherNewHint =>
      'Add contact, notes and private teacher afterwards on the teacher.';

  @override
  String get rdTeacherNewInstruments => 'Teaches';

  @override
  String get rdTeacherNewName => 'Name';

  @override
  String get rdTeacherNewNameShort =>
      'Please enter a name with at least 3 characters.';

  @override
  String rdTeacherNewNoGroups(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'There are no $_temp0 to choose from yet.';
  }

  @override
  String get rdTeacherNewNoInstrument => 'Choose at least one instrument.';

  @override
  String get rdTeacherNewTitle => 'New teacher';

  @override
  String get rdTeamAccept => 'Accept';

  @override
  String get rdTeamAcceptedLater => 'Noted for later';

  @override
  String get rdTeamAcceptedNotPlanned =>
      'Accepted, but not on the agenda yet. Add it with “Add topic”.';

  @override
  String get rdTeamAcceptedToMeeting => 'Added to the agenda';

  @override
  String get rdTeamAddTopic => 'Add topic';

  @override
  String get rdTeamAddTopicHint => 'New or from the open topics';

  @override
  String get rdTeamAgenda => 'Agenda';

  @override
  String rdTeamChipTeam(Object count) {
    return 'Team · $count';
  }

  @override
  String get rdTeamCircleAppliesToType =>
      'This applies to all meetings of this kind.';

  @override
  String get rdTeamCircleChoose => 'Choose';

  @override
  String get rdTeamCircleEveryone => 'All members';

  @override
  String get rdTeamCircleLeadersHint => 'The leadership always takes part.';

  @override
  String get rdTeamCirclePersons => 'Single persons';

  @override
  String rdTeamCirclePersonsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count persons',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get rdTeamCircleSearch => 'Search person';

  @override
  String get rdTeamEmptyLeader =>
      'Create the first one with +. Collect topics beforehand, record results and tasks in the minutes.';

  @override
  String get rdTeamEmptyMember =>
      'As soon as the leaders plan a meeting, it shows up here.';

  @override
  String get rdTeamEmptyTeamTasks => 'Nothing is open in the team right now.';

  @override
  String get rdTeamEmptyTitle => 'No meeting yet';

  @override
  String get rdTeamFinishMeeting => 'Finish';

  @override
  String get rdTeamHideDone => 'Hide discussed topics';

  @override
  String get rdTeamLater => 'Later';

  @override
  String get rdTeamLoadFailed => 'Meetings could not be loaded';

  @override
  String get rdTeamMeetingDay => 'Day';

  @override
  String get rdTeamMeetingGone => 'This meeting is no longer planned.';

  @override
  String get rdTeamMeetingKind => 'Kind';

  @override
  String get rdTeamMeetingPlanned => 'Meeting · planned';

  @override
  String get rdTeamMeetingTypeName => 'Meeting';

  @override
  String get rdTeamNewMeeting => 'New meeting';

  @override
  String rdTeamNewSuggestions(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new suggestions',
      one: '1 new suggestion',
    );
    return '$_temp0';
  }

  @override
  String get rdTeamNoProtocol => 'no minutes';

  @override
  String get rdTeamNoTopicsYet => 'no topics yet';

  @override
  String get rdTeamOpenEvent => 'Open event';

  @override
  String get rdTeamOpenEventHint => 'Attendance and schedule';

  @override
  String get rdTeamOpenTopics => 'Open topics';

  @override
  String rdTeamOpenTopicsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count are waiting for a meeting',
      one: '1 is waiting for a meeting',
    );
    return '$_temp0';
  }

  @override
  String get rdTeamOpenTopicsIntro =>
      'Everything that still needs discussing: suggestions, postponed items and your own ideas.';

  @override
  String get rdTeamPast => 'Past';

  @override
  String get rdTeamPlanMeeting => 'Plan a meeting';

  @override
  String get rdTeamPlanMeetingHint => 'With agenda and minutes';

  @override
  String get rdTeamPlanned => 'Planned';

  @override
  String get rdTeamPlannedGroup => 'Planned';

  @override
  String get rdTeamPrepareProtocol => 'Prepare minutes';

  @override
  String get rdTeamPrepareProtocolHint => 'Notes, results and tasks per topic';

  @override
  String get rdTeamProtocolAbout => 'About this meeting';

  @override
  String rdTeamProtocolAttendeesBoth(Object present, Object excused) {
    return '$present present · $excused excused';
  }

  @override
  String get rdTeamProtocolCtrlDown => 'Ctrl ↓';

  @override
  String get rdTeamProtocolEmpty => 'Still empty';

  @override
  String get rdTeamProtocolMoreFormat => 'More formatting';

  @override
  String get rdTeamProtocolPublished => 'Minutes published';

  @override
  String get rdTeamProtocolRead => 'Read minutes';

  @override
  String get rdTeamProtocolSlashHint => 'Type / for a heading or a task';

  @override
  String get rdTeamProtocolTasksDone => 'All done';

  @override
  String get rdTeamProtocolTasksNone => 'None yet';

  @override
  String rdTeamProtocolTasksOpen(Object count) {
    return '$count open';
  }

  @override
  String rdTeamShowDone(Object count) {
    return 'Show discussed topics ($count)';
  }

  @override
  String get rdTeamStartMeeting => 'Start meeting';

  @override
  String get rdTeamSuggestHint => 'Your suggestions and what became of them';

  @override
  String rdTeamSuggestedBy(Object name, Object when) {
    return '$name · $when';
  }

  @override
  String get rdTeamSuggestions => 'Suggestions';

  @override
  String get rdTeamTabMeetings => 'Meetings';

  @override
  String get rdTeamTaskDelete => 'Delete task';

  @override
  String get rdTeamTaskYou => 'You';

  @override
  String get rdTeamTitle => 'Team';

  @override
  String get rdTeamTopics => 'Topics';

  @override
  String rdTeamTopicsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count topics',
      one: '1 topic',
    );
    return '$_temp0';
  }

  @override
  String get rdTeamTopicsHint => 'Collect what should be discussed';

  @override
  String get rdTeamUnplannedGroup => 'Not yet in a meeting';

  @override
  String get rdTeamWhoIsIn => 'Who takes part?';

  @override
  String get rdTeamWhoIsInHint =>
      'Everyone taking part is invited and sees the agenda, the minutes and the tasks.';

  @override
  String get rdTextCalendarAllEvents =>
      'You subscribe to all events of the group.';

  @override
  String get rdTextCategoryDeleteMessage =>
      'The works stay. They have no category afterwards.';

  @override
  String rdTextCategoryDeleteTitle(Object name) {
    return 'Delete category “$name”?';
  }

  @override
  String rdTextCollectionPrefixWhy(Object prefix, Object first) {
    return 'Prefix “$prefix” because “$first” is already taken. You can change it in the collection.';
  }

  @override
  String get rdTextDeleteAccountMemberships =>
      'Your memberships in all your groups';

  @override
  String rdTextExportMembersFile(Object name, Object date) {
    return '${name}_Members_as_of_$date';
  }

  @override
  String get rdTextGroupsManageShort => 'Manage';

  @override
  String rdTextHelperUntil(Object date) {
    return 'until $date';
  }

  @override
  String get rdTextImportNotDrive =>
      'This is not a link to a Google Drive folder.';

  @override
  String get rdTextJoinIncomplete =>
      'The link is incomplete. Please copy all of it.';

  @override
  String get rdTextLoggingOut => 'Signing you out …';

  @override
  String rdTextMeAttendanceGroupCount(num count, Object attended) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$attended of $count events',
      one: '$attended of 1 event',
    );
    return '$_temp0';
  }

  @override
  String get rdTextMeAttendanceGroupNone => 'No events that count yet';

  @override
  String get rdTextMeAttendanceOtherGroupsAlone =>
      'Your attendance in other groups';

  @override
  String get rdTextMeAttendanceOtherGroupsEmpty =>
      'You are not listed as a member in your other groups.';

  @override
  String get rdTextMeAttendanceOtherGroupsFailed =>
      'Your other groups could not be loaded.';

  @override
  String get rdTextMeAttendanceOtherGroupsHide => 'Hide other groups';

  @override
  String get rdTextMeAttendanceOtherGroupsShow => 'Show other groups';

  @override
  String get rdTextMeAttendanceSeason => 'Your attendance this season';

  @override
  String get rdTextNextWeek => 'Next week';

  @override
  String get rdTextNoRegion => 'No state';

  @override
  String rdTextNumberTaken(Object number, Object name) {
    return 'Number $number is already taken (“$name”).';
  }

  @override
  String rdTextPendingAccepted(Object name) {
    return '$name added';
  }

  @override
  String get rdTextPendingDeclined => 'Request declined';

  @override
  String get rdTextPersonGroupFirst =>
      'Choose where the person belongs. Only then can they be created.';

  @override
  String rdTextPlanCopyCount(Object count) {
    return 'Copy $count';
  }

  @override
  String rdTextPlanCopyFrom(Object date) {
    return 'Like the event on $date';
  }

  @override
  String rdTextRestoreDone(Object name) {
    return '$name was restored';
  }

  @override
  String get rdTextRestoreMessage =>
      'The person is back in the members list afterwards.';

  @override
  String rdTextRestoreTitle(Object name) {
    return 'Restore $name?';
  }

  @override
  String rdTextTeacherStudents(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students',
      one: '1 student',
    );
    return '$_temp0';
  }

  @override
  String rdTextTypeDeleteMessage(Object name) {
    return 'The event type “$name” will be deleted. This cannot be undone.';
  }

  @override
  String get rdTextTypeDeleteTitle => 'Delete event type?';

  @override
  String get rdTextWorkDeleteMessage =>
      'The work and its files will be deleted. This cannot be undone.';

  @override
  String rdTextWorkDeleteSyncedMessage(Object names) {
    return 'The works are shared with $names. The work is deleted there too, including the history of all groups involved. This cannot be undone.';
  }

  @override
  String rdTextWorkDeleteTitle(Object name) {
    return 'Delete “$name”?';
  }

  @override
  String get rdTextWorkListIntro =>
      'From an Excel or CSV file. The first row holds the column headings. The easiest way is to fill in the template.';

  @override
  String get rdTextWorksNoFilterMatch => 'No work matches the filter.';

  @override
  String rdTextWorksSelected(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works selected',
      one: '1 work selected',
    );
    return '$_temp0';
  }

  @override
  String rdTextWorksSelectedOne(Object name) {
    return '1 work selected: $name';
  }

  @override
  String get rdTextYouAnswer => 'Answer';

  @override
  String get rdTextYouNoAnswer => 'No answer yet';

  @override
  String get rdTextYourAnswer => 'Your answer';

  @override
  String get rdTodayLayoutAbsences => 'Absences';

  @override
  String get rdTodayLayoutAbsent => 'Absent';

  @override
  String get rdTodayLayoutAllHidden => 'Everything on “Today” is hidden.';

  @override
  String get rdTodayLayoutAttention => 'Needs your attention';

  @override
  String get rdTodayLayoutBirthdays => 'Birthdays';

  @override
  String get rdTodayLayoutCurrentSongs => 'Current pieces';

  @override
  String get rdTodayLayoutCustomize => 'Customize Today';

  @override
  String get rdTodayLayoutHint =>
      'Switch on what you want to see on “Today” and drag the rows into your order. This applies to you in this group on all devices.';

  @override
  String get rdTodayLayoutHintDesktop =>
      'Switch on what you want to see on “Today”. On a computer the two columns stay, the order applies on the phone. This applies to you in this group on all devices.';

  @override
  String get rdTodayLayoutJoined => 'New';

  @override
  String get rdTodayLayoutLast4Weeks => 'last 4 weeks';

  @override
  String get rdTodayLayoutLast60Days => 'last 60 days';

  @override
  String get rdTodayLayoutLeft => 'Left';

  @override
  String get rdTodayLayoutMemberChanges => 'Joined and left';

  @override
  String get rdTodayLayoutMove => 'Move';

  @override
  String get rdTodayLayoutMyTasks => 'My tasks';

  @override
  String get rdTodayLayoutNextEvent => 'Next event';

  @override
  String get rdTodayLayoutNextPlan => 'Schedule of the next event';

  @override
  String get rdTodayLayoutNoAbsences => 'No absences in the last 4 weeks.';

  @override
  String get rdTodayLayoutNoCurrentSongs =>
      'No pieces planned for the coming events yet.';

  @override
  String get rdTodayLayoutNoMemberChanges =>
      'Nobody joined or left in the last 60 days.';

  @override
  String get rdTodayLayoutPaused => 'Paused';

  @override
  String get rdTodayLayoutReset => 'Reset';

  @override
  String get rdTodayLayoutSaveFailed => 'The change could not be saved.';

  @override
  String get rdTypeAdd => 'Add';

  @override
  String get rdTypeAddHint =>
      'What you pick is given to all new events of this type.';

  @override
  String get rdTypeAllDay => 'All day';

  @override
  String get rdTypeAttendance => 'Attendance';

  @override
  String rdTypeAttendanceValue(Object status, Object count) {
    return 'Preset to $status · $count statuses';
  }

  @override
  String get rdTypeAutomatic => 'New events of this type automatically get';

  @override
  String get rdTypeAutomaticHint =>
      'Only what is switched on is listed here. Location and pieces are added right on the event.';

  @override
  String get rdTypeChecklist => 'Checklist';

  @override
  String get rdTypeChecklistHint =>
      'Tasks before the event, e.g. set up chairs';

  @override
  String rdTypeChecklistValue(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
      zero: 'on',
    );
    return '$_temp0';
  }

  @override
  String get rdTypeCountsForQuota => 'Counts towards the attendance rate';

  @override
  String get rdTypeCountsForQuotaHint =>
      'Off e.g. for parties or optional events';

  @override
  String get rdTypeDefaultStatus => 'Preset to';

  @override
  String rdTypeDeleteUsedMessage(Object name, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count existing events',
      one: 'one existing event',
    );
    return '“$name” is used by $_temp0. They keep the type, but it is no longer offered for new events.';
  }

  @override
  String get rdTypeDeleted =>
      'Deleted: no longer offered for new events. Existing events keep it.';

  @override
  String get rdTypeDeletedSection => 'Deleted, only on existing events';

  @override
  String get rdTypeDuty => 'Assign duties';

  @override
  String get rdTypeDutyHint => 'Who does tech, coffee and so on';

  @override
  String get rdTypeEveryEvent => 'Every event of this type';

  @override
  String get rdTypeFlagsFailed =>
      'Event created. The event type could not be updated, so the old app may not show the location or pieces.';

  @override
  String get rdTypeInvited => 'Planned';

  @override
  String get rdTypeInvitedAll => 'All';

  @override
  String get rdTypeInvitedHint => 'Who belongs to these events';

  @override
  String get rdTypeLook => 'Appearance';

  @override
  String get rdTypeLookHideName => 'Hide name in the list';

  @override
  String get rdTypeLookHideNameHint =>
      'Events without their own title then show the date instead of the type name (parents).';

  @override
  String get rdTypeLookHighlightHint =>
      'The type is highlighted in the event list.';

  @override
  String get rdTypeLookHint => 'Colour, highlight, title in the list';

  @override
  String get rdTypeNewCreate => 'Create';

  @override
  String get rdTypeNewEmpty => 'Empty';

  @override
  String get rdTypeNewEmptyHint => 'Attendance only, nothing else';

  @override
  String get rdTypeNewName => 'Name';

  @override
  String get rdTypeNewNameHint => 'e.g. Sectional rehearsal';

  @override
  String get rdTypeNewStartsLike => 'Starts like';

  @override
  String get rdTypeNewStartsLikeHint =>
      'Copies time, statuses, schedule and everything switched on. You can change everything afterwards.';

  @override
  String get rdTypeNewTitle => 'New event type';

  @override
  String get rdTypeOn => 'on';

  @override
  String get rdTypePlan => 'Schedule';

  @override
  String get rdTypePlanHint => 'Programme items with times';

  @override
  String rdTypePlanValue(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get rdTypeProtocol => 'Minutes and agenda';

  @override
  String get rdTypeProtocolHint => 'Collect topics and take notes';

  @override
  String get rdTypeReminders => 'Reminders';

  @override
  String get rdTypeRemindersHint => 'Push message before the start';

  @override
  String rdTypeRemindersValue(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders',
      one: '1 reminder',
      zero: 'on',
    );
    return '$_temp0';
  }

  @override
  String get rdTypeRestore => 'Restore';

  @override
  String get rdTypeRestoreHint => 'Offer for new events again';

  @override
  String get rdTypeRestored => 'Event type restored';

  @override
  String get rdTypeSignup => 'Sign-up questions';

  @override
  String get rdTypeSignupHint => 'e.g. \"Are you bringing food?\"';

  @override
  String rdTypeSignupValue(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
    );
    return '$_temp0';
  }

  @override
  String get rdTypeStatuses => 'Possible statuses';

  @override
  String get rdTypeTakeOverPlan => 'Use for new events of this type';

  @override
  String rdTypeTakeOverPlanConfirm(Object type) {
    return 'New \"$type\" events will then get this schedule. Existing events stay as they are.';
  }

  @override
  String rdTypeTakeOverPlanDone(Object type) {
    return 'New \"$type\" events now get this schedule';
  }

  @override
  String get rdTypeTakeOverPlanFailed => 'The schedule could not be applied.';

  @override
  String rdTypeTakeOverPlanHint(Object type) {
    return 'New \"$type\" events get this schedule';
  }

  @override
  String get rdTypeTime => 'Time';

  @override
  String get rdTypeTimeHint => 'Suggestion, can be changed per event';

  @override
  String rdTypeUsage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'the $count existing events',
      one: 'the existing event',
    );
    return 'Changes also apply to $_temp0.';
  }

  @override
  String get rdWmCategoriesIntro =>
      'Categories sort the works, e.g. by occasion or church year.';

  @override
  String rdWmCategoryRemove(Object name) {
    return 'Remove category “$name”';
  }

  @override
  String get rdWmHistoryIntro =>
      'Which works were played when. Tap an entry to remove it.';

  @override
  String get rdWmListPdf => 'Works list as PDF';

  @override
  String get rdWmManageCategories => 'Manage categories';

  @override
  String get rdWmShareEnable => 'Create link';

  @override
  String get rdWmSharedEditable => 'Changes apply there too.';

  @override
  String rdWmSharedFrom(Object name) {
    return 'This group uses the works of “$name”.';
  }

  @override
  String get rdWmSharedFromOther =>
      'This group uses the works of another group.';

  @override
  String get rdWmSharedLocked => 'Only the leaders there can change them.';

  @override
  String rdWmWorksCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works',
      one: '$count work',
    );
    return '$_temp0';
  }

  @override
  String rdWordsCategories(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Sections',
      'choir': 'Categories',
      'other': 'Categories',
    });
    return '$_temp0';
  }

  @override
  String rdWordsCategory(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Section',
      'choir': 'Category',
      'other': 'Category',
    });
    return '$_temp0';
  }

  @override
  String rdWordsCopyVoiceLeaders(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Section leaders (only their $_temp0)';
  }

  @override
  String rdWordsGroup(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Instrument',
      'choir': 'Voice',
      'other': 'Subgroup',
    });
    return '$_temp0';
  }

  @override
  String rdWordsGroupCount(String kind, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instruments',
      one: '1 instrument',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voices',
      one: '1 voice',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subgroups',
      one: '1 subgroup',
    );
    String _temp3 = intl.Intl.selectLogic(kind, {
      'orchestra': '$_temp0',
      'choir': '$_temp1',
      'other': '$_temp2',
    });
    return '$_temp3';
  }

  @override
  String rdWordsGroupFilter(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Plays the instrument...',
      'choir': 'Sings in the voice...',
      'other': 'Is in the subgroup...',
    });
    return '$_temp0';
  }

  @override
  String rdWordsGroups(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Instruments',
      'choir': 'Voices',
      'other': 'Subgroups',
    });
    return '$_temp0';
  }

  @override
  String rdWordsGroupsAll(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'Nothing selected: applies to all $_temp0.';
  }

  @override
  String rdWordsGroupsSome(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'Applies only to people from the selected $_temp0.';
  }

  @override
  String rdWordsMyGroup(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'My orchestra',
      'choir': 'My choir',
      'other': 'My group',
    });
    return '$_temp0';
  }

  @override
  String rdWordsNewGroup(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'New $_temp0';
  }

  @override
  String rdWordsNewGroupFailed(String kind, Object name) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'The $_temp0 \"$name\" could not be created';
  }

  @override
  String rdWordsNoCategory(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'No section',
      'choir': 'No category',
      'other': 'No category',
    });
    return '$_temp0';
  }

  @override
  String rdWordsNoGroup(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'No instrument',
      'choir': 'No voice',
      'other': 'No subgroup',
    });
    return '$_temp0';
  }

  @override
  String rdWordsNoGroupsYet(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'There are no $_temp0 yet. Add at least one before you turn on sign-up.';
  }

  @override
  String rdWordsPrintGroupPdfs(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Print PDFs per $_temp0';
  }

  @override
  String rdWordsSeveralGroups(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'Goes to each of these $_temp0';
  }

  @override
  String redesignAbsenceAffects(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This affects $count events',
      one: 'This affects 1 event',
      zero: 'You have no events in this period.',
    );
    return '$_temp0';
  }

  @override
  String redesignAbsenceAffectsOther(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This affects $count events',
      one: 'This affects 1 event',
      zero: 'There are no events in this period.',
    );
    return '$_temp0';
  }

  @override
  String get redesignAbsenceChooseEnd => 'Tap the last day.';

  @override
  String get redesignAbsenceChooseStart => 'Tap the first day.';

  @override
  String redesignAbsenceForOther(Object name) {
    return 'Absence for $name';
  }

  @override
  String get redesignAbsenceNextMonth => 'Next month';

  @override
  String get redesignAbsencePause => 'Pause';

  @override
  String get redesignAbsencePauseButton => 'Pause …';

  @override
  String get redesignAbsencePauseHint =>
      'If you can\'t come for a longer time, you can pause yourself. The leaders then see that you are currently not taking part.';

  @override
  String get redesignAbsencePeriod => 'Period';

  @override
  String get redesignAbsencePrevMonth => 'Previous month';

  @override
  String get redesignAbsenceRange => 'Away for a period';

  @override
  String get redesignAbsenceReason => 'Reason';

  @override
  String get redesignAbsenceReasonHint => 'e.g. holiday';

  @override
  String get redesignAbsenceReset => 'Reset period';

  @override
  String get redesignAbsenceSubmit => 'Enter absence';

  @override
  String get redesignAbsenceTitle => 'Absence';

  @override
  String get redesignAccountsAdd => 'Add account';

  @override
  String get redesignAccountsAddHint =>
      'Sign in with another account. Afterwards you can switch between your accounts without a password.';

  @override
  String get redesignAccountsAddTitle => 'Add account';

  @override
  String get redesignAccountsAlreadyActive =>
      'You are already signed in with this account.';

  @override
  String redesignAccountsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '1 account',
    );
    return '$_temp0';
  }

  @override
  String get redesignAccountsCurrent => 'Signed in';

  @override
  String get redesignAccountsEmail => 'Email';

  @override
  String get redesignAccountsFailed => 'Switching failed. Please try again.';

  @override
  String get redesignAccountsFooter =>
      'Accounts are only stored on this device. Logging out removes the signed-in account from the list.';

  @override
  String redesignAccountsLoginAgainHint(Object email) {
    return 'The saved sign-in of $email is no longer valid, for example after a password change. Please sign in once more.';
  }

  @override
  String get redesignAccountsLoginAgainTitle => 'Sign in again';

  @override
  String get redesignAccountsLoginOr => 'or sign in with another account';

  @override
  String get redesignAccountsLoginSaved => 'Saved accounts';

  @override
  String redesignAccountsMore(Object name) {
    return 'Options for $name';
  }

  @override
  String get redesignAccountsNeedsLogin => 'Please sign in again';

  @override
  String get redesignAccountsOffline => 'No connection. Please try again.';

  @override
  String get redesignAccountsPassword => 'Password';

  @override
  String get redesignAccountsRemove => 'Remove from this device';

  @override
  String redesignAccountsRemoveBody(Object email) {
    return '$email will be removed from this device and signed out there. To switch back you will need the password again.';
  }

  @override
  String get redesignAccountsRemoveConfirm => 'Remove';

  @override
  String get redesignAccountsRemoveFailed =>
      'The account could not be removed. Please try again.';

  @override
  String get redesignAccountsRemoveTitle => 'Remove account?';

  @override
  String get redesignAccountsSignIn => 'Sign in';

  @override
  String redesignAccountsSwitched(Object name) {
    return 'Signed in as $name';
  }

  @override
  String get redesignAccountsTitle => 'Switch account';

  @override
  String get redesignAdminLimitGb => 'Maximum (GB)';

  @override
  String get redesignAdminTitle => 'Administration';

  @override
  String get redesignAdminsListAdd => 'Add admin';

  @override
  String get redesignAdminsListEmpty => 'No admins yet.';

  @override
  String get redesignAdminsListIntro =>
      'Admins have all rights in this group and can also delete it.';

  @override
  String get redesignAdminsListRemove => 'Remove admin';

  @override
  String get redesignAdminsListYou => 'That\'s you';

  @override
  String get redesignAppearanceAppIcon => 'App icon';

  @override
  String get redesignAppearanceAutoHint =>
      'Automatic follows your device setting.';

  @override
  String get redesignAppearanceBrightness => 'Light or dark';

  @override
  String get redesignAppearanceDeviceOnly =>
      'These settings apply to this device only.';

  @override
  String get redesignAppearanceModeAuto => 'Automatic';

  @override
  String get redesignAppearanceModeDark => 'Dark';

  @override
  String get redesignAppearanceModeLight => 'Light';

  @override
  String get redesignAppearancePreview => 'Preview of the chosen colour theme';

  @override
  String get redesignAppearancePreviewTitle => 'Rehearsal';

  @override
  String get redesignAppearanceStageAlwaysDark => 'Stage is always dark.';

  @override
  String get redesignAppearanceTitle => 'Appearance';

  @override
  String get redesignAppearanceWorld => 'Colour theme';

  @override
  String get redesignAppearanceWorldClear => 'Clear';

  @override
  String get redesignAppearanceWorldClearHint =>
      'Black on white, highest contrast';

  @override
  String get redesignAppearanceWorldConcertHall => 'Concert hall';

  @override
  String get redesignAppearanceWorldConcertHallHint =>
      'Warm, with serif headings';

  @override
  String get redesignAppearanceWorldNightBlue => 'Night blue';

  @override
  String get redesignAppearanceWorldNightBlueHint => 'Bold and round';

  @override
  String get redesignAppearanceWorldPetrol => 'Petrol';

  @override
  String get redesignAppearanceWorldPetrolHint => 'Calm and clear (default)';

  @override
  String get redesignAppearanceWorldStage => 'Stage';

  @override
  String get redesignAppearanceWorldStageHint =>
      'Always dark, for evenings and rehearsals';

  @override
  String get redesignApplicantOtherGroup => 'Join another group';

  @override
  String get redesignApplicantTitle => 'Application';

  @override
  String get redesignApplicantWaiting => 'Your registration is being reviewed';

  @override
  String redesignApplicantWaitingFor(Object group) {
    return 'Your registration with $group is being reviewed';
  }

  @override
  String get redesignArchiveListEmpty => 'No archived people.';

  @override
  String get redesignArchiveListIntro =>
      'People who have left. Tap a person to view them.';

  @override
  String get redesignArchiveListRestore => 'Restore';

  @override
  String get redesignBellByParents => 'reported by the parents';

  @override
  String get redesignBellDoneAccepted => 'Done: you accepted';

  @override
  String get redesignBellDoneDeclined => 'Done: you declined';

  @override
  String get redesignBellEvent => 'Event';

  @override
  String redesignBellLate(Object name) {
    return '$name is running late';
  }

  @override
  String redesignBellNote(Object name) {
    return '$name changed the note';
  }

  @override
  String redesignBellOnTime(Object name) {
    return '$name is on time after all';
  }

  @override
  String get redesignBellOpenAttendance => 'Open attendance';

  @override
  String get redesignBellOpenEvent => 'Open event';

  @override
  String redesignBellReports(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count updates',
      one: '1 update',
    );
    return '$_temp0';
  }

  @override
  String redesignBellSignin(Object name) {
    return '$name signed in';
  }

  @override
  String redesignBellSignout(Object name) {
    return '$name signed out';
  }

  @override
  String get redesignBellToday => 'Today';

  @override
  String get redesignBellTomorrow => 'Tomorrow';

  @override
  String get redesignBellYesterday => 'Yesterday';

  @override
  String get redesignBulkActionArchive => 'Archive';

  @override
  String redesignBulkActionChangeGroup(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Change instrument',
      'choir': 'Change voice',
      'other': 'Change subgroup',
    });
    return '$_temp0';
  }

  @override
  String get redesignBulkActionField => 'Field';

  @override
  String get redesignBulkActionPause => 'Pause';

  @override
  String get redesignBulkActionTransfer => 'Transfer';

  @override
  String get redesignBulkAllPaused =>
      'The selected members are already paused.';

  @override
  String redesignBulkArchiveConfirm(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Archive $count people?',
      one: 'Archive 1 person?',
    );
    return '$_temp0';
  }

  @override
  String get redesignBulkArchiveHint =>
      'Archived members are listed under Archive.';

  @override
  String get redesignBulkClear => 'Clear selection';

  @override
  String redesignBulkDone(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people changed',
      one: '1 person changed',
    );
    return '$_temp0';
  }

  @override
  String redesignBulkFailed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes failed',
      one: '1 change failed',
    );
    return '$_temp0';
  }

  @override
  String get redesignBulkFieldApply => 'Set';

  @override
  String redesignBulkFieldConfirm(Object name, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return 'Set $name for $_temp0?';
  }

  @override
  String redesignBulkFieldConfirmHint(Object value) {
    return 'New value: $value. The current value is overwritten.';
  }

  @override
  String get redesignBulkFieldEmpty => 'empty';

  @override
  String get redesignBulkHint => 'Tap members, then choose an action below.';

  @override
  String get redesignBulkPauseReason => 'Reason for the pause';

  @override
  String get redesignBulkPickField => 'Set field';

  @override
  String get redesignBulkSearch => 'Search member';

  @override
  String get redesignBulkSelect => 'Select';

  @override
  String get redesignBulkSelectAll => 'Select all';

  @override
  String redesignBulkSelectGroup(Object group) {
    return 'All in $group';
  }

  @override
  String redesignBulkSelected(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
      zero: 'Nothing selected',
    );
    return '$_temp0';
  }

  @override
  String redesignBulkSelectedShort(Object count) {
    return '$count selected';
  }

  @override
  String get redesignBulkTitle => 'Select several';

  @override
  String get redesignCommonAll => 'All';

  @override
  String get redesignCommonCancel => 'Cancel';

  @override
  String get redesignCommonDone => 'Done';

  @override
  String get redesignCommonRetry => 'Try again';

  @override
  String get redesignComposeBody => 'Text';

  @override
  String redesignComposeGroups(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'Choose $_temp0';
  }

  @override
  String get redesignComposeHint =>
      'The message appears for all recipients under Messages.';

  @override
  String get redesignComposeMissing =>
      'Subject, text and at least one channel are still missing.';

  @override
  String redesignComposeNoRecipients(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'This selection reaches nobody yet. Choose other $_temp0 or channels.';
  }

  @override
  String get redesignComposeSend => 'Send';

  @override
  String get redesignComposeSubject => 'Subject';

  @override
  String get redesignComposeTitle => 'Write message';

  @override
  String get redesignComposeTo => 'To whom?';

  @override
  String get redesignCountersAbsent => 'absent';

  @override
  String get redesignCountersExcused => 'excused';

  @override
  String get redesignCountersExcusedShort => 'exc.';

  @override
  String get redesignCountersHere => 'present';

  @override
  String get redesignCountersLate => 'late';

  @override
  String get redesignCountersLater => 'later';

  @override
  String get redesignCountersNoAnswer => 'no answer';

  @override
  String get redesignCountersOpen => 'open';

  @override
  String get redesignCountersRemind => 'Remind';

  @override
  String get redesignCountersYes => 'attending';

  @override
  String get redesignCreateChooseType => 'Choose type';

  @override
  String get redesignCreateDate => 'Date';

  @override
  String redesignCreateDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get redesignCreateDeadline => 'Reply by';

  @override
  String get redesignCreateDeadline24h => '24 h before';

  @override
  String get redesignCreateDeadline2d => '2 days before';

  @override
  String get redesignCreateDeadlineCustom => 'Custom date …';

  @override
  String redesignCreateDeadlineCustomDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String redesignCreateDeadlineCustomEach(Object offset) {
    return '$offset before each event';
  }

  @override
  String get redesignCreateDeadlineCustomEachHint =>
      'With several events the same lead time applies to each one.';

  @override
  String redesignCreateDeadlineCustomHours(Object count) {
    return '$count h';
  }

  @override
  String get redesignCreateDeadlineCustomLabel => 'Custom date';

  @override
  String redesignCreateDeadlineCustomMinutes(Object count) {
    return '$count min';
  }

  @override
  String get redesignCreateDeadlineCustomTooLate =>
      '“Reply by” must be before the first event.';

  @override
  String get redesignCreateDeadlineHint =>
      'After that, members can no longer accept; declining still works.';

  @override
  String get redesignCreateDeadlineNone => 'None';

  @override
  String redesignCreateDeadlinePassed(Object date) {
    return '“Reply by” would already be over for $date. Pick a shorter deadline or “None”.';
  }

  @override
  String get redesignCreateDeadlineWeek => '1 week before';

  @override
  String get redesignCreateDiscard => 'Discard';

  @override
  String get redesignCreateDiscardBody => 'Your input will be lost.';

  @override
  String get redesignCreateDiscardTitle => 'Discard event?';

  @override
  String get redesignCreateDuration => 'Duration';

  @override
  String redesignCreateDuty(Object weekday) {
    return 'Needed on $weekday';
  }

  @override
  String redesignCreateDutyCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String get redesignCreateEnd => 'End';

  @override
  String get redesignCreateEndBeforeStart =>
      'The end cannot be before the start.';

  @override
  String get redesignCreateFewer => 'Fewer';

  @override
  String get redesignCreateFewerDays => 'One day less';

  @override
  String redesignCreateHolidayHits(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events fall on holidays',
      one: '1 event falls on a holiday',
    );
    return '$_temp0';
  }

  @override
  String get redesignCreateInvited => 'Who is invited?';

  @override
  String redesignCreateInvitedAll(Object count) {
    return 'Everyone · $count';
  }

  @override
  String redesignCreateInvitedGroups(Object groups, Object count) {
    return '$groups · $count';
  }

  @override
  String get redesignCreateInvitedHint => 'Set by the type';

  @override
  String get redesignCreateKeepEditing => 'Keep editing';

  @override
  String get redesignCreateLaterHint =>
      'Edit info text, attachment, checklist and schedule in the event afterwards.';

  @override
  String get redesignCreateMore => 'More';

  @override
  String get redesignCreateMoreDates => 'More dates';

  @override
  String get redesignCreateMoreDatesNone => 'None';

  @override
  String get redesignCreateMoreDays => 'One day more';

  @override
  String get redesignCreateNoPermission => 'You may not create events.';

  @override
  String get redesignCreateNoTypes =>
      'There is no event type yet. Create one in the settings first.';

  @override
  String get redesignCreatePlace => 'Place';

  @override
  String get redesignCreatePlaceHint => 'e.g. rehearsal room, 1 Main St';

  @override
  String redesignCreateRepeatAdded(Object count) {
    return '$count added';
  }

  @override
  String redesignCreateRepeatBiweekly(Object date) {
    return 'Every 2 weeks until $date';
  }

  @override
  String get redesignCreateRepeatBiweeklyOption => 'Every 2 weeks';

  @override
  String get redesignCreateRepeatChipRestore => 'bring back';

  @override
  String get redesignCreateRepeatChipSkip => 'skip';

  @override
  String redesignCreateRepeatCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String redesignCreateRepeatCustom(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more days',
      one: '1 more day',
    );
    return '$_temp0';
  }

  @override
  String get redesignCreateRepeatCustomOption => 'Single days';

  @override
  String get redesignCreateRepeatHoliday => 'Holiday';

  @override
  String redesignCreateRepeatMax(Object count) {
    return 'At most $count events at once.';
  }

  @override
  String get redesignCreateRepeatOnce => 'Once';

  @override
  String get redesignCreateRepeatPick => 'Pick days in the calendar';

  @override
  String get redesignCreateRepeatPickTitle => 'Pick days';

  @override
  String get redesignCreateRepeatSkipHolidays => 'Skip holidays';

  @override
  String redesignCreateRepeatSkipped(Object count) {
    return '$count skipped';
  }

  @override
  String get redesignCreateRepeatSkippedLegend => 'skipped';

  @override
  String get redesignCreateRepeatTapHint =>
      'Tap a day to skip it. Tap it again to bring it back.';

  @override
  String get redesignCreateRepeatUntil => 'Until';

  @override
  String redesignCreateRepeatWeekly(Object weekday, Object date) {
    return 'Every $weekday until $date';
  }

  @override
  String get redesignCreateRepeatWeeklyOption => 'Every week';

  @override
  String get redesignCreateSongs => 'Pieces';

  @override
  String redesignCreateSongsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces',
      one: '1 piece',
    );
    return '$_temp0';
  }

  @override
  String get redesignCreateSongsNone => 'None';

  @override
  String get redesignCreateStart => 'Start';

  @override
  String get redesignCreateSubmit => 'Create';

  @override
  String redesignCreateSubmitMany(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Create $count events',
      one: 'Create event',
    );
    return '$_temp0';
  }

  @override
  String redesignCreateSummaryBiweekly(Object weekday) {
    return 'every 2 weeks on $weekday';
  }

  @override
  String redesignCreateSummaryCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events will be created',
      one: '1 event will be created',
    );
    return '$_temp0';
  }

  @override
  String redesignCreateSummaryRange(Object from, Object until) {
    return '$from to $until';
  }

  @override
  String redesignCreateSummaryWeekly(Object weekday) {
    return 'every $weekday';
  }

  @override
  String get redesignCreateTemplate => 'Template';

  @override
  String get redesignCreateTemplateHint =>
      'Fills in type, title, time and place. Everything stays editable.';

  @override
  String get redesignCreateTime => 'Time';

  @override
  String get redesignCreateTitle => 'New event';

  @override
  String get redesignCreateTitleLabel => 'Title';

  @override
  String get redesignCreateType => 'Type';

  @override
  String get redesignDeveloperModeOff => 'Developer mode off';

  @override
  String get redesignDeveloperModeOn => 'Developer mode on';

  @override
  String get redesignDutyCannot => 'Can\'t';

  @override
  String get redesignDutyConfirmed => 'Confirmed';

  @override
  String get redesignDutyDeclined => 'Declined';

  @override
  String redesignDutyFill(Object occupied, Object required) {
    return '$occupied of $required';
  }

  @override
  String redesignDutyMore(Object name) {
    return 'More for $name';
  }

  @override
  String get redesignDutyProtocolTitle => 'Minutes';

  @override
  String get redesignDutyRequested => 'Requested';

  @override
  String get redesignDutySignedOut => 'Signed out';

  @override
  String get redesignDutyTasksTitle => 'Tasks from this event';

  @override
  String get redesignDutyTitle => 'Duty';

  @override
  String get redesignEventAddPersonShort => 'Person';

  @override
  String get redesignEventAddTask => 'Task';

  @override
  String get redesignEventAddTaskLabel => 'Add task';

  @override
  String get redesignEventAddWork => 'Work';

  @override
  String get redesignEventAddWorkLabel => 'Add work';

  @override
  String redesignEventAddWorksTitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count works',
      one: 'Add 1 work',
    );
    return '$_temp0';
  }

  @override
  String redesignEventAllDone(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people marked present',
      one: '1 person marked present',
    );
    return '$_temp0';
  }

  @override
  String get redesignEventAllOpenPresent => 'Mark all open as present';

  @override
  String redesignEventAllPresent(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count present',
      one: '1 present',
    );
    return '$_temp0';
  }

  @override
  String get redesignEventAllSettled => 'All done';

  @override
  String get redesignEventAnswers => 'Responses';

  @override
  String get redesignEventAnswersTitle => 'Answers with reason';

  @override
  String get redesignEventArchiveHint => 'Archive via •••';

  @override
  String redesignEventAttendancePersons(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get redesignEventBusyLeave => 'Please wait until everything is saved.';

  @override
  String get redesignEventChangeConductorHint =>
      'From the group or a guest conductor';

  @override
  String redesignEventChangedBy(Object name, Object when) {
    return 'Last changed by $name · $when';
  }

  @override
  String get redesignEventChooseConductor => 'Choose conductor';

  @override
  String get redesignEventClosing => 'Wrap-up';

  @override
  String get redesignEventConductorForAll => 'Conductor for all';

  @override
  String redesignEventCountAbsent(Object count) {
    return '$count missing';
  }

  @override
  String redesignEventCountExcused(Object count) {
    return '$count excused';
  }

  @override
  String redesignEventCountLate(Object count) {
    return '$count late';
  }

  @override
  String redesignEventCountOpen(Object count) {
    return '$count open';
  }

  @override
  String redesignEventCountPresent(Object count) {
    return '$count there';
  }

  @override
  String get redesignEventDelete => 'Delete event';

  @override
  String get redesignEventDeleteHint =>
      '“Delete event” is at the bottom of “Edit”.';

  @override
  String get redesignEventDeleteTask => 'Delete task';

  @override
  String get redesignEventDeleted => 'Event deleted';

  @override
  String get redesignEventDescription => 'Description & attachment';

  @override
  String get redesignEventDetails => 'All details';

  @override
  String get redesignEventEdit => 'Edit';

  @override
  String get redesignEventEditBack => 'Event';

  @override
  String get redesignEventEditBasics => 'Basics';

  @override
  String get redesignEventEditDeadlineLocked => 'The event is in the past.';

  @override
  String get redesignEventEditDeadlinePick => 'Choose date and time';

  @override
  String redesignEventEditDeadlineSuggested(Object date) {
    return 'Suggested: $date';
  }

  @override
  String get redesignEventEditFolderNone => 'None';

  @override
  String get redesignEventEditHint =>
      'Changes are saved right away. Works and schedule are changed in the Program tab, preparation in the overview.';

  @override
  String get redesignEventEditSaved => 'Saved';

  @override
  String get redesignEventEditTitle => 'Edit event';

  @override
  String get redesignEventEditTypeStatusAdopt => 'Adjust';

  @override
  String redesignEventEditTypeStatusFailed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The status of $count people could not be adjusted. Please set it in the attendance.',
      one:
          'The status of 1 person could not be adjusted. Please set it in the attendance.',
    );
    return '$_temp0';
  }

  @override
  String redesignEventEditTypeStatusMessage(num count, Object from, Object to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count people are still on \"$from\", the default of the previous type. Switch them to \"$to\"?',
      one:
          '1 person is still on \"$from\", the default of the previous type. Switch to \"$to\"?',
    );
    return '$_temp0';
  }

  @override
  String get redesignEventEditTypeStatusTitle => 'Adjust status?';

  @override
  String get redesignEventExportExcel => 'Export as Excel';

  @override
  String get redesignEventForMembers => 'For members';

  @override
  String get redesignEventHide => 'Less';

  @override
  String redesignEventInvited(Object count) {
    return '$count invited';
  }

  @override
  String get redesignEventKeyboardHint =>
      'Keyboard: A present · V late · F absent · ↑↓ next person · ⌘Z or Ctrl+Z undo';

  @override
  String get redesignEventLeadersOnly => 'Leaders only';

  @override
  String get redesignEventMenu => 'More actions';

  @override
  String get redesignEventMore => 'All details and editing';

  @override
  String get redesignEventMoreHint => 'Schedule, checklist, works and notes';

  @override
  String redesignEventMorePresent(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more present',
      one: '1 more present',
    );
    return '$_temp0';
  }

  @override
  String redesignEventMoreStatus(Object name) {
    return 'More statuses and note for $name';
  }

  @override
  String get redesignEventMoreWorks => 'More works';

  @override
  String get redesignEventNeutralHint => 'does not count';

  @override
  String redesignEventNewestFirst(Object title) {
    return '$title · newest first';
  }

  @override
  String redesignEventNextInPlan(Object items) {
    return 'Next: $items';
  }

  @override
  String get redesignEventNoMatch => 'Nobody matches your search.';

  @override
  String get redesignEventNoPersons =>
      'No people have been added to this event yet.';

  @override
  String get redesignEventNoPlanYet => 'No schedule yet';

  @override
  String get redesignEventNoReason => 'no reason';

  @override
  String get redesignEventNotFound => 'This event could not be found.';

  @override
  String get redesignEventNote => 'Note for this event';

  @override
  String get redesignEventNoteHint => 'e.g. reason or time';

  @override
  String redesignEventNowInPlan(Object time) {
    return 'Now in the schedule · until $time';
  }

  @override
  String get redesignEventPhaseArchived => 'Archived';

  @override
  String redesignEventPhaseRunning(Object time) {
    return 'Running · since $time';
  }

  @override
  String get redesignEventPhaseRunningShort => 'Running';

  @override
  String redesignEventPhaseToday(Object time) {
    return 'Today $time';
  }

  @override
  String get redesignEventPhaseYesterday => 'Yesterday';

  @override
  String get redesignEventPlan => 'View schedule';

  @override
  String get redesignEventPlanEdit => 'Edit schedule';

  @override
  String get redesignEventPlanEditHint => 'Items, times, PDF and Telegram';

  @override
  String get redesignEventPlanEditShort => 'Edit';

  @override
  String redesignEventPlanEndsEarly(Object time, Object count) {
    return 'Schedule ends $time, $count min before the event ends';
  }

  @override
  String get redesignEventPlanHint => 'Run sheet, live on the day';

  @override
  String get redesignEventPlanLive => 'Live schedule';

  @override
  String redesignEventPlanMinutes(Object count) {
    return '$count min';
  }

  @override
  String redesignEventPlanMoved(Object time) {
    return 'Schedule moved along: now starts at $time';
  }

  @override
  String get redesignEventPlanNowPill => 'now';

  @override
  String get redesignEventPlanSection => 'Schedule';

  @override
  String get redesignEventPlanShare => 'Visible to members';

  @override
  String get redesignEventPlanShareHint =>
      'Members see the schedule with the event';

  @override
  String get redesignEventPlanShared => 'Schedule visible to all';

  @override
  String redesignEventPrep(Object done, Object total) {
    return 'Preparation · $done of $total done';
  }

  @override
  String get redesignEventPrepEmpty =>
      'What has to be done before the event, e.g. unlock the room or copy the sheet music. Tick it off right here; only leaders can see it.';

  @override
  String redesignEventPrepTakeOver(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count tasks of the event type',
      one: 'Add 1 task of the event type',
    );
    return '$_temp0';
  }

  @override
  String get redesignEventPrepTitle => 'Preparation';

  @override
  String redesignEventPresentOf(Object present, Object total, Object percent) {
    return '$present of $total · $percent %';
  }

  @override
  String redesignEventProgramMore(Object names, Object count) {
    return '$names and $count more';
  }

  @override
  String redesignEventProgramPlan(Object range) {
    return 'Schedule $range';
  }

  @override
  String redesignEventProgramWorks(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces',
      one: '1 piece',
    );
    return '$_temp0';
  }

  @override
  String get redesignEventRecord => 'Take attendance';

  @override
  String get redesignEventRecordSearchHint => 'Who is missing? Search name';

  @override
  String redesignEventRegisterEmpty(Object group, Object count) {
    return '$group: 0 of $count there.';
  }

  @override
  String redesignEventRegisterNames(num count, Object names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names have signed out.',
      one: '$names has signed out.',
    );
    return '$_temp0';
  }

  @override
  String redesignEventRegisterPresent(Object present, Object total) {
    return '$present of $total here';
  }

  @override
  String get redesignEventRemindOpen => 'Remind open';

  @override
  String get redesignEventRemoveFromEvent => 'Remove from event';

  @override
  String redesignEventRemoveHint(Object name) {
    return '$name will no longer appear in this event';
  }

  @override
  String get redesignEventRemoveWork => 'Remove work';

  @override
  String get redesignEventSaving => 'Saving …';

  @override
  String get redesignEventSearch => 'Search person';

  @override
  String get redesignEventSearchClose => 'Close search';

  @override
  String get redesignEventSearchHint => 'Name';

  @override
  String redesignEventSectionCount(Object title, Object count) {
    return '$title · $count';
  }

  @override
  String get redesignEventShow => 'Show';

  @override
  String redesignEventShowAll(Object count) {
    return 'Show all ($count)';
  }

  @override
  String get redesignEventSignedOut => 'Signed out';

  @override
  String get redesignEventStatus => 'Status';

  @override
  String get redesignEventTabOverview => 'Overview';

  @override
  String get redesignEventTabProgram => 'Program';

  @override
  String get redesignEventTabRecord => 'Attendance';

  @override
  String get redesignEventToPerson => 'Open member';

  @override
  String get redesignEventToWorkHint => 'Scores and parts';

  @override
  String redesignEventToastReset(Object name) {
    return '$name: reset';
  }

  @override
  String redesignEventToastSet(Object name, Object status) {
    return '$name: $status';
  }

  @override
  String get redesignEventUndo => 'Undo';

  @override
  String get redesignEventUndone => 'Undone';

  @override
  String get redesignEventWhoConducts => 'Who conducts?';

  @override
  String redesignEventWorkNumber(Object number) {
    return 'No. $number';
  }

  @override
  String redesignEventWorkRemoved(Object name) {
    return '$name removed';
  }

  @override
  String redesignEventWorkRemovedPlan(Object name) {
    return '$name removed, also from the schedule';
  }

  @override
  String get redesignEventWorks => 'Works';

  @override
  String get redesignEventWorksChange => 'Change';

  @override
  String get redesignEventWorksFollowAgain => 'Follow the performance again';

  @override
  String get redesignEventWorksFollows =>
      'The list follows the performance until you change it.';

  @override
  String redesignEventWorksFrom(Object label) {
    return 'From the next performance: $label';
  }

  @override
  String redesignEventWorksInPlan(num count, Object total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of $total are in the schedule.',
      one: '1 of $total is in the schedule.',
    );
    return '$_temp0';
  }

  @override
  String get redesignEventWorksLoadFailed => 'The works could not be loaded.';

  @override
  String redesignEventWorksMissing(String kind, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works of this rehearsal are not in the schedule yet',
      one: '1 work of this rehearsal is not in the schedule yet',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works of this performance are not in the schedule yet',
      one: '1 work of this performance is not in the schedule yet',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works of this event are not in the schedule yet',
      one: '1 work of this event is not in the schedule yet',
    );
    String _temp3 = intl.Intl.selectLogic(kind, {
      'probe': '$_temp0',
      'auftritt': '$_temp1',
      'other': '$_temp2',
    });
    return '$_temp3';
  }

  @override
  String get redesignEventWorksMissingInsert => 'Insert';

  @override
  String redesignEventWorksOfThis(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'probe': 'Works of this rehearsal',
      'auftritt': 'Works of this performance',
      'other': 'Works of this event',
    });
    return '$_temp0';
  }

  @override
  String redesignEventWorksOfThisHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'probe': 'Ticked is what gets rehearsed.',
      'other': 'Ticked is what is on.',
    });
    return '$_temp0';
  }

  @override
  String redesignEventWorksRemovedPlan(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works also removed from the schedule',
      one: '1 work also removed from the schedule',
    );
    return '$_temp0';
  }

  @override
  String redesignEventWorksTake(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Take $count works',
      one: 'Take 1 work',
    );
    return '$_temp0';
  }

  @override
  String redesignEventWriteOpen(Object count) {
    return 'Message those without a response ($count)';
  }

  @override
  String redesignEventWriteOpenBody(
    Object termin,
    Object datum,
    Object instanz,
  ) {
    return 'Hi,\n\nwe have no response from you for $termin on $datum.\n\nIf you were there, just reply with “I was there”. If not, please add a reason in the app. Please let us know in advance next time.\nYour team at $instanz';
  }

  @override
  String redesignEventWriteOpenRecipients(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people without a response',
      one: '$count person without a response',
    );
    return '$_temp0 of this event';
  }

  @override
  String get redesignEventWriteOpenTitle => 'We haven\'t heard from you';

  @override
  String get redesignEventYesterday => 'yesterday';

  @override
  String get redesignEventsAbsent => 'Absence';

  @override
  String get redesignEventsCreateFirst => 'Create first event';

  @override
  String get redesignEventsEmpty =>
      'No events yet. Create the first rehearsal.';

  @override
  String get redesignEventsLastWeek => 'Last 7 days';

  @override
  String get redesignEventsNew => 'New event';

  @override
  String get redesignEventsNo => 'Can\'t make it';

  @override
  String get redesignEventsNoMatch => 'No events match your search.';

  @override
  String get redesignEventsNoPast => 'No past events yet.';

  @override
  String get redesignEventsPast => 'Past';

  @override
  String redesignEventsPastAverage(Object percent) {
    return 'Past · Ø $percent %';
  }

  @override
  String redesignEventsPastOwn(Object percent) {
    return 'Past · $percent % attended';
  }

  @override
  String redesignEventsPercentPresent(Object percent) {
    return '$percent % present';
  }

  @override
  String get redesignEventsSearch => 'Search events';

  @override
  String get redesignEventsSearchClose => 'Close search';

  @override
  String get redesignEventsSearchHint => 'Title or place';

  @override
  String get redesignEventsShowAll => 'Show all events again';

  @override
  String get redesignEventsUpcoming => 'Upcoming';

  @override
  String redesignEventsWaiting(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events are waiting for your answer',
      one: '1 event is waiting for your answer',
    );
    return '$_temp0';
  }

  @override
  String get redesignEventsYes => 'I\'m coming';

  @override
  String get redesignEventsYou => 'You';

  @override
  String redesignEventsYourAnswerLabel(Object status) {
    return 'Your answer: $status';
  }

  @override
  String get redesignExtraFieldEditDefaultHint =>
      'Used when a person or work has no value yet.';

  @override
  String get redesignExtraFieldEditDelete => 'Delete custom field';

  @override
  String get redesignExtraFieldEditDeleteFailed =>
      'The custom field could not be deleted.';

  @override
  String get redesignExtraFieldEditDeleteHint =>
      'The values of all people or works are removed as well.';

  @override
  String get redesignExtraFieldEditName => 'Name';

  @override
  String get redesignExtraFieldEditNameEmpty => 'An empty name is not saved.';

  @override
  String get redesignExtraFieldEditNotFound =>
      'This custom field no longer exists.';

  @override
  String get redesignExtraFieldEditOptionAdd => 'Add option';

  @override
  String get redesignExtraFieldEditOptionHint =>
      'The first option is the default. Empty options are not saved.';

  @override
  String get redesignExtraFieldEditOptions => 'Options';

  @override
  String get redesignExtraFieldEditOptionsNeeded =>
      'A selection needs at least one option.';

  @override
  String get redesignExtraFieldEditResetHint =>
      'Sets this field to the default for every person.';

  @override
  String get redesignExtraFieldEditTarget => 'For';

  @override
  String get redesignExtraFieldEditTargetPersons => 'People';

  @override
  String get redesignExtraFieldEditTargetSongs => 'Works';

  @override
  String get redesignExtraFieldEditTitle => 'Edit custom field';

  @override
  String get redesignExtraFieldsListAdd => 'Add custom field';

  @override
  String get redesignExtraFieldsListAddFor => 'Field for';

  @override
  String get redesignExtraFieldsListEmpty => 'No custom fields yet.';

  @override
  String get redesignExtraFieldsListIntro =>
      'Your own fields for people and works, e.g. clothing size or publisher.';

  @override
  String get redesignExtraFieldsListPersons => 'For people';

  @override
  String get redesignExtraFieldsListSongs => 'For works';

  @override
  String redesignFilesActions(Object name) {
    return 'Actions for $name';
  }

  @override
  String get redesignFilesColName => 'Name';

  @override
  String get redesignFilesColPart => 'Part';

  @override
  String get redesignFilesColType => 'Type';

  @override
  String redesignFilesConflictMessage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count files have the same name or the same part as existing files:',
      one: '1 file has the same name or the same part as an existing file:',
    );
    return '$_temp0';
  }

  @override
  String get redesignFilesConflictTitle => 'Already there';

  @override
  String get redesignFilesContinueFinish => 'Finish editing';

  @override
  String get redesignFilesContinueFinishConfirm => 'Finish anyway';

  @override
  String redesignFilesContinueFinishMessage(Object name) {
    return 'The latest changes to “$name” are not in Attendix yet. The file stays in its folder on this device.';
  }

  @override
  String get redesignFilesContinueFinishTitle => 'Not uploaded yet';

  @override
  String redesignFilesContinueMore(Object name) {
    return 'More for $name';
  }

  @override
  String redesignFilesContinueNotUploadedAt(Object time) {
    return 'Not uploaded yet ($time)';
  }

  @override
  String redesignFilesContinueOpenedAt(Object time) {
    return 'Opened $time';
  }

  @override
  String get redesignFilesContinueRetry => 'Upload again';

  @override
  String get redesignFilesContinueReveal => 'Show in folder';

  @override
  String get redesignFilesContinueRevealFailed =>
      'The folder could not be opened.';

  @override
  String get redesignFilesContinueSibelius => 'Continue in Sibelius';

  @override
  String get redesignFilesContinueTitle => 'Continue editing';

  @override
  String get redesignFilesContinueWaitsForClose =>
      'Uploads once the file is closed';

  @override
  String get redesignFilesContinueWord => 'Continue in Word';

  @override
  String get redesignFilesDelete => 'Delete';

  @override
  String redesignFilesDeletedMany(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files deleted',
      one: '1 file deleted',
    );
    return '$_temp0';
  }

  @override
  String redesignFilesDeletedOne(Object name) {
    return '“$name” deleted';
  }

  @override
  String get redesignFilesDismiss => 'Dismiss';

  @override
  String get redesignFilesDone => 'Done';

  @override
  String get redesignFilesDownload => 'Download';

  @override
  String get redesignFilesDownloadZip => 'Download as ZIP';

  @override
  String get redesignFilesDropHint => 'Drag files here or choose “Upload”.';

  @override
  String redesignFilesDropOverlay(Object name) {
    return 'Release to upload them to “$name”';
  }

  @override
  String get redesignFilesFailed => 'Failed';

  @override
  String get redesignFilesKeepBoth => 'Keep both';

  @override
  String get redesignFilesOpen => 'Open';

  @override
  String get redesignFilesOtherCategory => 'Other …';

  @override
  String get redesignFilesPickHint => 'Click to choose files.';

  @override
  String redesignFilesQueueDone(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files uploaded',
      one: '1 file uploaded',
    );
    return '$_temp0';
  }

  @override
  String redesignFilesQueueTitle(Object done, Object total) {
    return 'Uploading: $done of $total';
  }

  @override
  String get redesignFilesRename => 'Rename';

  @override
  String get redesignFilesReplace => 'Replace with new version …';

  @override
  String get redesignFilesReplaceConfirm => 'Replace';

  @override
  String redesignFilesReplaceGone(Object name) {
    return '“$name” no longer exists on this work.';
  }

  @override
  String redesignFilesReplaceMessage(Object old, Object picked) {
    return '“$old” is replaced by “$picked”. Name and part stay, the previous version can be restored for 30 days.';
  }

  @override
  String get redesignFilesReplaceTitle => 'Replace file?';

  @override
  String redesignFilesReplaceWrongType(Object ext) {
    return 'Please pick a file of the same type (.$ext).';
  }

  @override
  String redesignFilesReplaced(Object name) {
    return '“$name” replaced';
  }

  @override
  String get redesignFilesRestored => 'Restored';

  @override
  String redesignFilesRowLabel(Object name, Object part, Object type) {
    return '$name, part: $part, type: $type';
  }

  @override
  String redesignFilesRowSelected(Object label) {
    return '$label, selected';
  }

  @override
  String redesignFilesSaveFailed(Object error) {
    return 'Saving failed: $error';
  }

  @override
  String get redesignFilesSelectAll => 'Select all';

  @override
  String get redesignFilesSelectHint => 'Click files to select them';

  @override
  String redesignFilesSelected(Object count) {
    return '$count selected';
  }

  @override
  String get redesignFilesShortcuts => 'Keyboard shortcuts';

  @override
  String redesignFilesShortcutsHelp(Object mod) {
    return '↑ ↓ move · Shift+↑↓ select several · Enter open · Space preview/play · Del delete · $mod+U upload · $mod+A all · $mod+D download · $mod+Z undo · F2 rename · ? this overview';
  }

  @override
  String get redesignFilesSibeliusColFile => 'File';

  @override
  String get redesignFilesSibeliusColReplaces => 'Replaces';

  @override
  String get redesignFilesSibeliusCopySuffix => '(from Sibelius)';

  @override
  String get redesignFilesSibeliusEdit => 'Edit in Sibelius';

  @override
  String get redesignFilesSibeliusHint =>
      'With the Attendix plug-in for Sibelius you export the score and all parts as PDF, and Attendix replaces them here.';

  @override
  String get redesignFilesSibeliusHintInstall => 'Install plug-in';

  @override
  String get redesignFilesSibeliusHintTitle =>
      'Score and parts straight from Sibelius';

  @override
  String redesignFilesSibeliusIntro(Object name) {
    return 'Attendix puts “$name” into “Downloads › Attendix Noten” and opens it in Sibelius.\n\nNew parts: in Sibelius choose “Plug-ins › Attendix › Stimmen für Attendix exportieren”. It saves the score, asks whether all parts or only some should go to Attendix, and exports them as PDF. Attendix then shows you which files it replaces. Install the plug-in once per device.\n\nTip: in Sibelius under Settings (⌘,) › “Keyboard Shortcuts” you can give the plug-in a shortcut, e.g. ⌘⇧S: choose “Plug-ins” under “Tab or category”, “Stimmen für Attendix exportieren” under “Feature”, then “Add”. Sibelius asks whether to take it from “Save As”.';
  }

  @override
  String get redesignFilesSibeliusIntroTitle => 'Edit in Sibelius';

  @override
  String redesignFilesSibeliusNewerEdit(Object name) {
    return '“$name” in the folder has changes that are not in Attendix, and Attendix has another version. If you open your file, it replaces the version in Attendix when you next save (that one stays under “Restore files”). If you load the version from Attendix, your changes are gone.';
  }

  @override
  String get redesignFilesSibeliusNewerLoad => 'Load version from Attendix';

  @override
  String get redesignFilesSibeliusNewerMine => 'Open my file';

  @override
  String get redesignFilesSibeliusNewerTitle => 'Your file was changed';

  @override
  String redesignFilesSibeliusNewerView(Object name) {
    return '“$name” in the folder has your changes, Attendix has another version. If you load the version from Attendix, your changes are gone.';
  }

  @override
  String get redesignFilesSibeliusNoFolder =>
      'Attendix could not create the folder “Downloads › Attendix Noten”.';

  @override
  String get redesignFilesSibeliusNotOpened =>
      'The file could not be opened. Is Sibelius installed? It is in “Downloads › Attendix Noten”.';

  @override
  String get redesignFilesSibeliusOpen => 'Open in Sibelius';

  @override
  String redesignFilesSibeliusOpened(Object name) {
    return '“$name” is opening in Sibelius.';
  }

  @override
  String get redesignFilesSibeliusPartNew => 'Nothing, add as new';

  @override
  String get redesignFilesSibeliusPartNone => 'Not assigned';

  @override
  String redesignFilesSibeliusPartsApplyCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apply $count files',
      one: 'Apply 1 file',
      zero: 'Apply',
    );
    return '$_temp0';
  }

  @override
  String redesignFilesSibeliusPartsMessage(num count, Object work) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count PDFs from Sibelius for “$work”:',
      one: '1 PDF from Sibelius for “$work”:',
    );
    return '$_temp0';
  }

  @override
  String get redesignFilesSibeliusPartsTitle => 'New sheet music from Sibelius';

  @override
  String get redesignFilesSibeliusPlugin => 'Install Sibelius plug-in';

  @override
  String redesignFilesSibeliusPluginFailed(Object error) {
    return 'The plug-in could not be saved: $error';
  }

  @override
  String get redesignFilesSibeliusPluginInstalled =>
      'Plug-in installed. Restart Sibelius, then find it under “Plug-ins › Attendix”.';

  @override
  String get redesignFilesSibeliusPluginPick =>
      'Choose the Sibelius “Plugins” folder';

  @override
  String get redesignFilesSibeliusPluginWrongFolder =>
      'Plug-in saved. Sibelius only loads plug-ins from “Library › Application Support › Avid › Sibelius › Plugins” in your home folder.';

  @override
  String redesignFilesSibeliusSaveFailed(Object name, Object error) {
    return '“$name” is saved but not uploaded yet ($error). Attendix tries again by itself.';
  }

  @override
  String redesignFilesSibeliusSaved(Object name) {
    return '“$name” from Sibelius saved in Attendix';
  }

  @override
  String redesignFilesSibeliusSavedAsCopy(Object name, Object copy) {
    return '“$name” was changed or deleted in Attendix meanwhile. Your version from Sibelius was added as “$copy”.';
  }

  @override
  String get redesignFilesSibeliusShortcutTip =>
      'Your own shortcut for the Attendix plug-in, e.g. ⌘⇧S: Settings (⌘,) › “Keyboard Shortcuts”, choose “Plug-ins” under “Tab or category”, “Stimmen für Attendix exportieren” under “Feature”, then “Add”.';

  @override
  String get redesignFilesSibeliusShortcutTitle => 'In Sibelius';

  @override
  String redesignFilesSibeliusUploadedLater(Object name) {
    return '“$name” from Sibelius is now saved in Attendix';
  }

  @override
  String get redesignFilesSibeliusWaiting => 'Not uploaded yet';

  @override
  String redesignFilesSibeliusWorkGone(Object name) {
    return 'The work of “$name” no longer exists in Attendix. Your version stays in “Downloads › Attendix Noten”.';
  }

  @override
  String get redesignFilesTitle => 'Sheet music & files';

  @override
  String get redesignFilesUpload => 'Upload';

  @override
  String get redesignFilesUploading => 'Uploading …';

  @override
  String get redesignFilesWaiting => 'Waiting';

  @override
  String get redesignFilesWordCopySuffix => '(from Word)';

  @override
  String get redesignFilesWordEdit => 'Edit in Word';

  @override
  String get redesignFilesWordNotOpened =>
      'The file could not be opened. Is Microsoft Word installed? It is in “Downloads › Attendix Noten”.';

  @override
  String redesignFilesWordOpened(Object name) {
    return '“$name” is opening in Word.';
  }

  @override
  String redesignFilesWordSaved(Object name) {
    return '“$name” from Word saved in Attendix';
  }

  @override
  String redesignFilesWordSavedAsCopy(Object name, Object copy) {
    return '“$name” was changed or deleted in Attendix meanwhile. Your version from Word is now there as “$copy”.';
  }

  @override
  String redesignFilesWordUploadedLater(Object name) {
    return '“$name” from Word is now saved in Attendix';
  }

  @override
  String redesignFolderAll(Object count) {
    return 'All works · $count';
  }

  @override
  String redesignFolderEmpty(Object name) {
    return 'There is no sheet music for $name yet.';
  }

  @override
  String get redesignFolderMissing => 'missing';

  @override
  String redesignFolderNext(Object count) {
    return 'Coming up · $count';
  }

  @override
  String get redesignFolderNoGroup =>
      'You have no part yet. Pick a part to see its sheet music.';

  @override
  String redesignFolderNoPart(Object name) {
    return 'No sheet music for $name';
  }

  @override
  String get redesignFolderNothingNext =>
      'No works are planned for the coming events yet.';

  @override
  String get redesignFolderOpen => 'Open as one PDF';

  @override
  String get redesignFolderOpenHint => 'To view, save or print';

  @override
  String get redesignFolderOther => 'Other part';

  @override
  String get redesignFolderPick => 'Pick a part';

  @override
  String get redesignFolderTitle => 'My parts';

  @override
  String get redesignFolderTitleLeads => 'By part';

  @override
  String redesignGroupCategoriesDeleteConfirm(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra':
          'Really delete the section? Its instruments then belong to no section.',
      'choir':
          'Really delete the category? Its voices then belong to no category.',
      'other':
          'Really delete the category? Its subgroups then belong to no category.',
    });
    return '$_temp0';
  }

  @override
  String redesignGroupCategoriesDeleteFailed(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'section',
      'choir': 'category',
      'other': 'category',
    });
    return 'The $_temp0 could not be deleted.';
  }

  @override
  String redesignGroupCategoriesEdit(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'section',
      'choir': 'category',
      'other': 'category',
    });
    return 'Edit $_temp0';
  }

  @override
  String redesignGroupCategoriesEmpty(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'sections',
      'choir': 'categories',
      'other': 'categories',
    });
    return 'No $_temp0';
  }

  @override
  String redesignGroupCategoriesIntro(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra':
          'Sections bundle instruments, e.g. strings or brass. Their order also applies to the instruments.',
      'choir':
          'Categories bundle voices, e.g. upper and lower voices. Their order also applies to the voices.',
      'other':
          'Categories bundle subgroups. Their order also applies to the subgroups.',
    });
    return '$_temp0';
  }

  @override
  String redesignGroupCategoriesName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'section',
      'choir': 'category',
      'other': 'category',
    });
    return 'Name of the $_temp0';
  }

  @override
  String redesignGroupCategoriesNew(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'section',
      'choir': 'category',
      'other': 'category',
    });
    return 'New $_temp0';
  }

  @override
  String redesignGroupCategoriesSaveFailed(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'section',
      'choir': 'category',
      'other': 'category',
    });
    return 'The $_temp0 could not be saved.';
  }

  @override
  String get redesignGroupEditCategoryNone => 'None';

  @override
  String get redesignGroupEditClefs => 'Clefs';

  @override
  String get redesignGroupEditClefsHint =>
      'Select the clefs used. The selection may remain empty.';

  @override
  String redesignGroupEditDelete(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Delete $_temp0';
  }

  @override
  String redesignGroupEditDeleteConfirm(String kind, Object name) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Really delete the $_temp0 “$name”?';
  }

  @override
  String redesignGroupEditDeleteFailed(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'The $_temp0 could not be deleted.';
  }

  @override
  String get redesignGroupEditDeleteMain => 'The main group cannot be deleted.';

  @override
  String redesignGroupEditDeleteMembers(String kind, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count people belong (or belonged) to this instrument. Move them to another instrument first, then you can delete it.',
      one:
          '1 person belongs (or belonged) to this instrument. Move them to another instrument first, then you can delete it.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count people belong (or belonged) to this voice. Move them to another voice first, then you can delete it.',
      one:
          '1 person belongs (or belonged) to this voice. Move them to another voice first, then you can delete it.',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count people belong (or belonged) to this subgroup. Move them to another subgroup first, then you can delete it.',
      one:
          '1 person belongs (or belonged) to this subgroup. Move them to another subgroup first, then you can delete it.',
    );
    String _temp3 = intl.Intl.selectLogic(kind, {
      'orchestra': '$_temp0',
      'choir': '$_temp1',
      'other': '$_temp2',
    });
    return '$_temp3';
  }

  @override
  String get redesignGroupEditGenerate => 'Generate synonyms';

  @override
  String get redesignGroupEditHint => 'Changes are saved right away.';

  @override
  String get redesignGroupEditInstrument => 'Instrument';

  @override
  String get redesignGroupEditMainGroupHint =>
      'This is the main group (the leads). It has no tuning, clefs or synonyms and cannot be deleted.';

  @override
  String redesignGroupEditManageCategories(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'sections',
      'choir': 'categories',
      'other': 'categories',
    });
    return 'Manage $_temp0';
  }

  @override
  String get redesignGroupEditMemberActive => 'Active';

  @override
  String get redesignGroupEditMemberArchived => 'Archived';

  @override
  String get redesignGroupEditMemberPending => 'Registration open';

  @override
  String get redesignGroupEditMembersHint =>
      'Archived people and open registrations count too. The overview only shows active people, so it can show a smaller number.';

  @override
  String redesignGroupEditMembersTitle(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'this instrument',
      'choir': 'this voice',
      'other': 'this subgroup',
    });
    return 'People in $_temp0';
  }

  @override
  String redesignGroupEditMoveAll(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Move everyone to another instrument',
      'choir': 'Move everyone to another voice',
      'other': 'Move everyone to another subgroup',
    });
    return '$_temp0';
  }

  @override
  String get redesignGroupEditMoveButton => 'Move';

  @override
  String redesignGroupEditMoveConfirm(num count, Object target) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return 'Move $_temp0 to “$target”? Archived people and open registrations are moved too.';
  }

  @override
  String redesignGroupEditMoveDone(num count, Object target) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Moved $count people to “$target”.',
      one: 'Moved 1 person to “$target”.',
    );
    return '$_temp0';
  }

  @override
  String get redesignGroupEditMoveFailed =>
      'The people could not be moved. Please try again.';

  @override
  String get redesignGroupEditName => 'Name';

  @override
  String get redesignGroupEditNameEmpty => 'An empty name is not saved.';

  @override
  String redesignGroupEditNotFound(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'This $_temp0 no longer exists.';
  }

  @override
  String get redesignGroupEditNotes => 'Notes';

  @override
  String get redesignGroupEditRange => 'Range';

  @override
  String get redesignGroupEditSynonyms => 'Synonyms';

  @override
  String redesignGroupEditSynonymsHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'With synonyms the app assigns uploaded parts to this $_temp0 automatically.';
  }

  @override
  String get redesignGroupEditSynonymsLabel =>
      'Other names, separated by commas';

  @override
  String redesignGroupEditTitle(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Edit $_temp0';
  }

  @override
  String get redesignGroupEditTuning => 'Tuning';

  @override
  String redesignGroupsListAdd(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Add $_temp0';
  }

  @override
  String redesignGroupsListEmpty(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'No $_temp0 yet.';
  }

  @override
  String redesignGroupsListIntro(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra':
          'Instruments sort the members. Their order also applies to lists and parts.',
      'choir':
          'Voices sort the members. Their order also applies to lists and parts.',
      'other': 'Subgroups sort the members. Their order also applies to lists.',
    });
    return '$_temp0';
  }

  @override
  String get redesignGroupsListMainGroup => 'Main group';

  @override
  String redesignGroupsListManageCategories(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'sections',
      'choir': 'categories',
      'other': 'categories',
    });
    return 'Manage $_temp0';
  }

  @override
  String get redesignGroupsLoadFailed => 'Your groups could not be loaded.';

  @override
  String get redesignGroupsManage => 'Manage groups';

  @override
  String get redesignGroupsSwitchFailed =>
      'Switching failed. Please try again.';

  @override
  String redesignGroupsSwitchHint(Object name) {
    return 'Group: $name. Tap to switch';
  }

  @override
  String get redesignGroupsTitle => 'Switch group';

  @override
  String redesignHelpArticles(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles',
      one: '1 article',
    );
    return '$_temp0';
  }

  @override
  String get redesignHelpGlossaryHint => 'Terms of the app explained';

  @override
  String get redesignHelpSearch => 'Search a question or keyword';

  @override
  String get redesignHistoryEmpty => 'No entries yet.';

  @override
  String redesignHistoryFilterAbsent(Object count) {
    return 'Absent · $count';
  }

  @override
  String redesignHistoryFilterExcused(Object count) {
    return 'Excused · $count';
  }

  @override
  String redesignHistoryFilterLate(Object count) {
    return 'Late · $count';
  }

  @override
  String redesignHistoryFilterTalks(Object count) {
    return 'Talks · $count';
  }

  @override
  String redesignHistoryJoinedOn(Object date) {
    return 'Member since $date';
  }

  @override
  String get redesignHistoryMore => 'More actions';

  @override
  String get redesignHistoryNeutral => 'Neutral';

  @override
  String get redesignHistoryNoMatch => 'No matching entries this season.';

  @override
  String get redesignHistoryNoUpcoming => 'No upcoming events.';

  @override
  String get redesignHistoryNoneThisSeason => 'No entries this season yet.';

  @override
  String redesignHistoryOverall(Object percent) {
    return 'Overall $percent %';
  }

  @override
  String get redesignHistoryPresent => 'Present';

  @override
  String get redesignHistoryRemove => 'Delete entry';

  @override
  String redesignHistorySeasonStart(Object date) {
    return 'Season start $date';
  }

  @override
  String redesignHistorySeasonTitle(Object years) {
    return 'Season $years';
  }

  @override
  String get redesignHistoryShowEarlier => 'Show earlier seasons';

  @override
  String get redesignImportAiConfirmButton => 'Use them';

  @override
  String get redesignImportAiConfirmCancel => 'Look again';

  @override
  String redesignImportAiConfirmMessage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The AI filled in $count answers (✦). They apply to all files with these names, and Attendix remembers them for the next import.',
      one:
          'The AI filled in 1 answer (✦). It applies to all files with this name, and Attendix remembers it for the next import.',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportAiConfirmTitle => 'Use the AI’s answers?';

  @override
  String get redesignImportAiFailed =>
      'The AI cannot be reached right now. The questions work without it.';

  @override
  String redesignImportAiFilled(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The AI filled in $count answers (✦), please check them.',
      one: 'The AI filled in 1 answer (✦), please check it.',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportAiLimit =>
      'The AI suggestions are used up for today. The questions work without them.';

  @override
  String get redesignImportAiLoading => 'The AI is looking for suggestions …';

  @override
  String redesignImportAiMark(Object label) {
    return '$label, suggested by the AI';
  }

  @override
  String get redesignImportAiNone => 'The AI found no sure suggestions.';

  @override
  String get redesignImportAiOffered =>
      'Suggestions from the AI are marked with ✦.';

  @override
  String get redesignImportAiOption => 'Suggestions from AI';

  @override
  String get redesignImportAiOptionDetail =>
      'Unknown part names, some file names, the names of unsure work folders and, for unclear parts, a picture of the first page are sent to the AI. Sure suggestions are filled in, all can be changed.';

  @override
  String get redesignImportAnswerFromPage => 'Read from page 1';

  @override
  String redesignImportAnswerNewGroup(String kind, Object name) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'New $_temp0 “$name”';
  }

  @override
  String get redesignImportAnswerNone => 'No part';

  @override
  String get redesignImportAnswerOther => 'Other …';

  @override
  String redesignImportBarDone(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sheet music import done: $count files uploaded',
      one: 'Sheet music import done: 1 file uploaded',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportBarIncomplete =>
      'Sheet music import ended, not everything uploaded';

  @override
  String get redesignImportBarOpen => 'View';

  @override
  String redesignImportBarRunning(Object percent) {
    return 'Sheet music import · $percent %';
  }

  @override
  String get redesignImportCancel => 'Cancel import';

  @override
  String get redesignImportCancelKeep => 'Keep uploading';

  @override
  String get redesignImportCancelMessage =>
      'The files being uploaded right now still arrive. What is already up stays. You can upload the rest afterwards.';

  @override
  String get redesignImportCancelTitle => 'Cancel the import?';

  @override
  String get redesignImportCancelling =>
      'Cancelling … the files under way still arrive.';

  @override
  String get redesignImportCategoryFiles => 'Other files';

  @override
  String get redesignImportCategoryLabel => 'Change part';

  @override
  String redesignImportCategoryNewGroup(String kind, Object name) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'New $_temp0: $name';
  }

  @override
  String redesignImportCategoryNewShort(Object name) {
    return '$name (new)';
  }

  @override
  String get redesignImportCategoryOther => 'Other';

  @override
  String get redesignImportCategoryParts => 'Parts';

  @override
  String get redesignImportCollectionHint =>
      'The folders are compared with the works of this collection, new works get its prefix.';

  @override
  String get redesignImportCollectionNotLoaded =>
      'The collection was created but could not be loaded. Please choose it again in a moment.';

  @override
  String get redesignImportCollectionTitle => 'Into which collection?';

  @override
  String get redesignImportConfirmButton => 'Import';

  @override
  String get redesignImportConfirmKeepOpen =>
      'Meanwhile you can keep working in the app. Keep the app open until everything is done.';

  @override
  String redesignImportConfirmMessage(num files, Object works) {
    String _temp0 = intl.Intl.pluralLogic(
      files,
      locale: localeName,
      other: '$files files will be uploaded to $works.',
      one: '1 file will be uploaded to $works.',
    );
    return '$_temp0';
  }

  @override
  String redesignImportConfirmNewWorks(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new works will be created.',
      one: '1 new work will be created.',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportConfirmTitle => 'Import the sheet music?';

  @override
  String get redesignImportConfirmWork => 'Looks good';

  @override
  String redesignImportConfirmWorks(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works',
      one: '1 work',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportDatesReading =>
      'Still reading the dates of the versions …';

  @override
  String get redesignImportDiscardConfirm => 'Discard';

  @override
  String get redesignImportDiscardMessage =>
      'Your answers and decisions will be lost. Nothing has been uploaded yet.';

  @override
  String get redesignImportDiscardTitle => 'Discard the import?';

  @override
  String get redesignImportDoneAborted =>
      'Stopped because the group was switched.';

  @override
  String get redesignImportDoneAgainHint =>
      'You can import the works not reviewed later with the same ZIP file. Files already in Attendix are skipped then.';

  @override
  String get redesignImportDoneAgainHintDrive =>
      'You can take over the works you did not check later with the same folder link. Files already in Attendix are skipped.';

  @override
  String get redesignImportDoneAnother => 'Import more sheet music';

  @override
  String redesignImportDoneCancelled(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cancelled. $count files were not uploaded.',
      one: 'Cancelled. 1 file was not uploaded.',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportDoneFailed => 'Failed';

  @override
  String get redesignImportDoneLearned => 'Part names remembered';

  @override
  String redesignImportDoneNewGroups(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instruments',
      'choir': 'voices',
      'other': 'subgroups',
    });
    return 'New $_temp0';
  }

  @override
  String get redesignImportDoneNewWorks => 'New works';

  @override
  String get redesignImportDoneNotUploaded => 'Not uploaded';

  @override
  String get redesignImportDoneOpen => 'Not reviewed, not imported';

  @override
  String get redesignImportDoneRetry => 'Upload failed files again';

  @override
  String get redesignImportDoneRetryRest => 'Upload the remaining files';

  @override
  String get redesignImportDoneSkipped => 'Left out';

  @override
  String redesignImportDoneText(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files are now in Attendix.',
      one: '1 file is now in Attendix.',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportDoneTitle => 'Import finished';

  @override
  String get redesignImportDoneToWorks => 'Go to works';

  @override
  String get redesignImportDriveChecking => 'Looking for the folder …';

  @override
  String get redesignImportDriveFileGone =>
      'The file can no longer be reached in Google Drive.';

  @override
  String redesignImportDriveFound(Object name) {
    return '“$name” found';
  }

  @override
  String get redesignImportDriveLinkHint =>
      'https://drive.google.com/drive/folders/…';

  @override
  String get redesignImportDriveLinkLabel => 'Folder link';

  @override
  String get redesignImportDriveOpen => 'Open Google Drive';

  @override
  String get redesignImportDrivePaste => 'Paste';

  @override
  String get redesignImportDriveReading =>
      'Attendix is reading the folders in Google Drive.';

  @override
  String get redesignImportDriveStart => 'Start reading';

  @override
  String get redesignImportDriveStep1 =>
      'Open the sheet-music folder in Google Drive and choose “Share”.';

  @override
  String get redesignImportDriveStep2 =>
      'Set “General access” to “Anyone with the link”.';

  @override
  String get redesignImportDriveStep3 => 'Copy the link and paste it here.';

  @override
  String get redesignImportDriveUnshareNote =>
      'After the import you can stop sharing the folder again.';

  @override
  String get redesignImportErrorBadLink =>
      'This is not a link to a Google Drive folder.';

  @override
  String get redesignImportErrorDropbox =>
      'Dropbox links do not work yet. Download the folder from Dropbox as a ZIP and choose “ZIP file”.';

  @override
  String get redesignImportErrorEmpty => 'The ZIP file contains no files.';

  @override
  String get redesignImportErrorFailed =>
      'The folder could not be read. Please try again.';

  @override
  String get redesignImportErrorForbidden =>
      'You may not upload sheet music in this group.';

  @override
  String get redesignImportErrorLimit =>
      'The import limit for today is reached or Google Drive is busy right now. Please try again later.';

  @override
  String get redesignImportErrorNoData =>
      'The works could not be loaded. Please try again.';

  @override
  String get redesignImportErrorNotFolder =>
      'The link points to a file. Please copy the link of the folder.';

  @override
  String get redesignImportErrorNotFound =>
      'The folder was not found. Is it shared with “Anyone with the link”?';

  @override
  String get redesignImportErrorNotSetUp =>
      'Importing from a link is not set up yet. Use a ZIP file for now.';

  @override
  String get redesignImportErrorNotZip =>
      'The file is not a ZIP file or it is damaged.';

  @override
  String get redesignImportErrorOtherLibrary =>
      'This group shows the works of another group. Importing sheet music only works in the group the works belong to.';

  @override
  String get redesignImportErrorTooLargeWeb =>
      'Together the ZIP files are larger than 1 GB. This does not work in the browser. Use the Google Drive link or the app.';

  @override
  String get redesignImportErrorTooMany =>
      'The folder has too many files. Choose a sub-folder.';

  @override
  String get redesignImportFassungAll => 'Import all versions';

  @override
  String get redesignImportFassungMain => 'Main folder';

  @override
  String redesignImportFassungMeta(num count, Object date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0 · newest from $date';
  }

  @override
  String redesignImportFassungMetaNoDate(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportFassungOld => 'older';

  @override
  String get redesignImportFassungenIntro =>
      'This work has several versions of the same parts. The one with the newest date inside its files is suggested.';

  @override
  String get redesignImportFassungenTitle => 'Versions';

  @override
  String get redesignImportFileBroken => 'The file in the ZIP file is damaged.';

  @override
  String redesignImportFilesSkip(Object count) {
    return 'Left out · $count';
  }

  @override
  String redesignImportFilesTake(Object count) {
    return 'To import · $count';
  }

  @override
  String get redesignImportFlagConfirmed => 'Reviewed';

  @override
  String get redesignImportFlagFassungen => 'Versions';

  @override
  String get redesignImportFlagMatch => 'Match unsure';

  @override
  String get redesignImportFlagNew => 'New';

  @override
  String get redesignImportFlagPage => '✦ Page 1';

  @override
  String get redesignImportFlagPageLabel =>
      'Part read by the AI on the first page';

  @override
  String get redesignImportFlagPartExists => 'Part already there';

  @override
  String get redesignImportFlagProposal => '✦ Check suggestion';

  @override
  String get redesignImportFlagProposalLabel =>
      'Suggested by the AI from the first page, please check';

  @override
  String get redesignImportFlagProposals => '✦ Check AI suggestions';

  @override
  String get redesignImportFlagRecheck => 'Check again';

  @override
  String get redesignImportFlagSkipped => 'Not imported';

  @override
  String get redesignImportFlagUnclear => 'Part unclear';

  @override
  String redesignImportFoundExisting(Object count) {
    return '$count already in Attendix';
  }

  @override
  String redesignImportFoundFiles(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String redesignImportFoundNew(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new works',
      one: '1 new work',
    );
    return '$_temp0';
  }

  @override
  String redesignImportFoundWorks(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works',
      one: '1 work',
    );
    return '$_temp0';
  }

  @override
  String redesignImportGroupAllAs(Object name) {
    return 'All as $name';
  }

  @override
  String get redesignImportGroupAllFromPage => 'Read all from page 1';

  @override
  String get redesignImportGroupAnswered => 'Answered';

  @override
  String redesignImportGroupNames(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count names',
      one: '1 name',
    );
    return '$_temp0';
  }

  @override
  String redesignImportGroupOpen(Object count) {
    return '$count open';
  }

  @override
  String get redesignImportGroupUnclear => 'Unclear';

  @override
  String get redesignImportGroupUnclearDetail =>
      'No guess, please answer one by one';

  @override
  String get redesignImportKeepOpen =>
      'You can leave this page and keep working in the app. The upload goes on while the app is open. You see how far it is at the bottom of the screen.';

  @override
  String get redesignImportLearnFailed =>
      'The part names could not be saved. The next import will ask again.';

  @override
  String get redesignImportMatchAmbiguous =>
      'Several works in Attendix fit. Please check that this is the right one.';

  @override
  String get redesignImportMatchByAi =>
      'The AI takes the folder for this work, e.g. because of another spelling or a translation. Please check it.';

  @override
  String get redesignImportMatchNumberOnly =>
      'The number fits, the title differs.';

  @override
  String get redesignImportMatchTitleOnly =>
      'The title fits, the number differs.';

  @override
  String get redesignImportMenuHint =>
      'Folder from Google Drive, Dropbox or your computer';

  @override
  String redesignImportNewGroupMessage(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Attendix creates the $_temp0 only when uploading.';
  }

  @override
  String redesignImportNewGroupTitle(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Create new $_temp0';
  }

  @override
  String get redesignImportNumberCollection =>
      'New pieces in the collection are numbered in sequence; the folder\'s number does not count here.';

  @override
  String get redesignImportNumberEmpty => 'None';

  @override
  String get redesignImportNumberHint => 'e.g. 3';

  @override
  String get redesignImportNumberInUse => 'This number is already taken.';

  @override
  String get redesignImportNumberInvalid => 'Please enter a number only.';

  @override
  String get redesignImportNumberLabel => 'Number';

  @override
  String get redesignImportNumberNone =>
      'The folder has no number, so the piece gets the next free one.';

  @override
  String get redesignImportNumberRequired =>
      'Every piece in the collection needs a number.';

  @override
  String redesignImportNumberTaken(Object number) {
    return '$number is already taken, so the piece gets the next free number.';
  }

  @override
  String get redesignImportNumberTitle => 'Number of the piece';

  @override
  String redesignImportNumberTitlePrefix(Object prefix) {
    return 'Number of the piece (prefix $prefix)';
  }

  @override
  String redesignImportOpenHint(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works are not reviewed yet and will not be uploaded.',
      one: '1 work is not reviewed yet and will not be uploaded.',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportOptionFassung => 'Suggest the newest version';

  @override
  String get redesignImportOptionFassungDetail =>
      'If a work has several versions, the newest one is suggested. You decide in the review.';

  @override
  String get redesignImportOptionWord => 'Leave out Word files next to a PDF';

  @override
  String get redesignImportOptionWordDetail =>
      'For lyrics and plans that also exist as PDF.';

  @override
  String get redesignImportOptionsTitle => 'For this import';

  @override
  String redesignImportPageRead(Object label) {
    return '✦ Read on page 1: “$label”';
  }

  @override
  String get redesignImportPagesLimit =>
      'The AI can\'t read more pages today. Please assign unclear parts yourself.';

  @override
  String redesignImportPagesReading(Object done, Object total) {
    return '✦ The AI is reading page 1 of unclear parts: $done of $total';
  }

  @override
  String get redesignImportPickNew => 'Create as new work';

  @override
  String get redesignImportPickSearch => 'Search work';

  @override
  String get redesignImportPickSkip => 'Do not import';

  @override
  String get redesignImportPickTitle => 'Choose work';

  @override
  String get redesignImportPreparing => 'Preparing …';

  @override
  String get redesignImportPreviewDrive => 'Open in Google Drive';

  @override
  String get redesignImportPreviewNone => 'No preview for this file here.';

  @override
  String redesignImportPreviewOf(Object name) {
    return 'First page of $name';
  }

  @override
  String get redesignImportPreviewZoom => 'Tap to enlarge';

  @override
  String get redesignImportQuestionLook => 'See the first page';

  @override
  String redesignImportQuestionTitle(Object name) {
    return '“$name” belongs to …';
  }

  @override
  String redesignImportQuestionWhere(Object count, Object works) {
    return '$count files, e.g. in $works';
  }

  @override
  String redesignImportQuestionsAnswered(Object answered, Object total) {
    return '$answered of $total answered';
  }

  @override
  String get redesignImportQuestionsIntro =>
      'Attendix does not know these part names yet. Your answer applies to all files with this name – next time Attendix will know it.';

  @override
  String get redesignImportQuestionsNone => 'All parts are known.';

  @override
  String redesignImportQuestionsOpen(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count questions are still open. Without an answer you assign these parts in every work yourself.',
      one:
          '1 question is still open. Without an answer you assign this part in every work yourself.',
    );
    return '$_temp0';
  }

  @override
  String redesignImportQuestionsOpenTitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open questions',
      one: '1 open question',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportQuestionsShowAll => 'Show all questions';

  @override
  String redesignImportQuestionsTitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions about your parts',
      one: '1 question about your parts',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportReadingDetail =>
      'Attendix looks for duplicate files and reads the dates of the versions.';

  @override
  String get redesignImportReadingTitle => 'Reading …';

  @override
  String get redesignImportReasonByHand => 'Left out by you';

  @override
  String get redesignImportReasonDuplicate => 'Duplicate';

  @override
  String get redesignImportReasonOtherFassung => 'Other version';

  @override
  String get redesignImportReasonPartExists => 'Part already in Attendix';

  @override
  String get redesignImportReasonSameName => 'Already in Attendix';

  @override
  String get redesignImportReasonTooLarge => 'Larger than 20 MB';

  @override
  String get redesignImportReasonUnsupported => 'File type is not imported';

  @override
  String get redesignImportReasonWord => 'PDF next to it';

  @override
  String get redesignImportReasonWorkSkipped => 'Work is not imported';

  @override
  String get redesignImportRecheckHint =>
      'Something changed here since “Looks good”. Please take another look.';

  @override
  String redesignImportReviewAll(Object count) {
    return 'All · $count';
  }

  @override
  String get redesignImportReviewAnswer => 'Answer questions';

  @override
  String redesignImportReviewCounts(Object count) {
    return '$count left out';
  }

  @override
  String get redesignImportReviewEmpty => 'Nothing left to review here.';

  @override
  String get redesignImportReviewIntro =>
      'Works with several versions, an unsure match or unclear parts are only uploaded once you have looked at them.';

  @override
  String redesignImportReviewNew(Object count) {
    return 'New · $count';
  }

  @override
  String redesignImportReviewOpen(Object count) {
    return 'To review · $count';
  }

  @override
  String redesignImportReviewQuestionsOpen(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count part names are still open. Files with these names are “Part unclear”.',
      one:
          '1 part name is still open. Files with this name are “Part unclear”.',
    );
    return '$_temp0';
  }

  @override
  String redesignImportReviewTarget(Object name) {
    return '→ $name';
  }

  @override
  String get redesignImportSourceDrive => 'Google Drive';

  @override
  String get redesignImportSourceDriveDetail =>
      'Paste the folder link. Nothing is downloaded to your device.';

  @override
  String get redesignImportSourceHowComputer =>
      'Computer: right-click the folder › Compress (Mac) or Send to › Compressed (zipped) folder (Windows).';

  @override
  String get redesignImportSourceHowDrive =>
      'Google Drive: right-click the folder › Download. Large folders come as several ZIP files, choose them together.';

  @override
  String get redesignImportSourceHowDropbox =>
      'Dropbox: … next to the folder › Download.';

  @override
  String get redesignImportSourceHowTitle => 'How to get the ZIP file';

  @override
  String get redesignImportSourceIntro =>
      'Download the folder with your sheet music as a ZIP file and choose it here. Attendix sorts the files into works and parts. Nothing is uploaded until you have reviewed it.';

  @override
  String get redesignImportSourcePick => 'Choose ZIP file';

  @override
  String get redesignImportSourceRecommended => 'Recommended';

  @override
  String get redesignImportSourceSafe =>
      'Nothing is changed in the source. Nothing is saved until you have checked everything.';

  @override
  String get redesignImportSourceWhere => 'Where is your sheet music?';

  @override
  String get redesignImportSourceZip => 'ZIP file';

  @override
  String get redesignImportSourceZipDetail =>
      'From Dropbox, OneDrive or your computer.';

  @override
  String redesignImportStepOf(Object step, Object name) {
    return 'Step $step of 4 · $name';
  }

  @override
  String get redesignImportStepRead => 'Parts';

  @override
  String get redesignImportStepReview => 'Review';

  @override
  String get redesignImportStepSource => 'Source';

  @override
  String get redesignImportStepUpload => 'Upload';

  @override
  String redesignImportTakeLabel(Object name) {
    return 'Import “$name”';
  }

  @override
  String get redesignImportTargetChange => 'Change';

  @override
  String redesignImportTargetExisting(Object name) {
    return 'In Attendix: $name';
  }

  @override
  String redesignImportTargetNew(Object name) {
    return 'New work: $name';
  }

  @override
  String get redesignImportTargetSkip => 'Not imported';

  @override
  String get redesignImportTargetTitle => 'Work in Attendix';

  @override
  String redesignImportTimeLeft(num minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'about $minutes minutes left',
      one: 'about 1 minute left',
    );
    return '$_temp0';
  }

  @override
  String get redesignImportTimeLeftShort => 'less than a minute left';

  @override
  String get redesignImportTitle => 'Import sheet music';

  @override
  String get redesignImportToReview => 'Review';

  @override
  String get redesignImportUndoConfirm => 'Undo review';

  @override
  String get redesignImportUnshareOpen => 'Open in Google Drive';

  @override
  String get redesignImportUnshareText =>
      'Set the folder in Google Drive back to “Restricted”. Attendix no longer needs the link.';

  @override
  String get redesignImportUnshareTextLater =>
      'When you are done, set the folder in Google Drive back to “Restricted”. As long as files are missing or works are open, Attendix still needs the link.';

  @override
  String get redesignImportUnshareTitle => 'Stop sharing';

  @override
  String redesignImportUploadButton(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count files',
      one: 'Import 1 file',
    );
    return '$_temp0';
  }

  @override
  String redesignImportUploadProgress(Object done, Object total) {
    return '$done of $total files';
  }

  @override
  String get redesignImportUploadTitle => 'Uploading';

  @override
  String get redesignImportUseZip => 'Choose a ZIP file instead';

  @override
  String get redesignInviteAddPerson => 'Add person';

  @override
  String get redesignInviteButton => 'Invite';

  @override
  String get redesignInviteCopied => 'Link copied';

  @override
  String get redesignInviteCopy => 'Copy';

  @override
  String get redesignInviteEmptyMembers =>
      'No members yet. Use “+” to share the invitation link or show the QR code at the next rehearsal.';

  @override
  String get redesignInviteFullscreen => 'Show full screen';

  @override
  String get redesignInviteIntro =>
      'Whoever opens the link signs up. You approve each sign-up afterwards.';

  @override
  String get redesignInviteIntroAuto =>
      'Whoever opens the link signs up and is in right away.';

  @override
  String get redesignInviteOff =>
      'Signing up by link is turned off for this group.';

  @override
  String redesignInviteQrLabel(Object group) {
    return 'QR code to sign up for $group';
  }

  @override
  String get redesignInviteShare => 'Share link';

  @override
  String redesignInviteShareSubject(Object group) {
    return 'Invitation to $group on Attendix';
  }

  @override
  String redesignInviteShareText(Object group, Object link) {
    return 'Hi! 👋 You\'re invited to $group on Attendix. There you see all events and let everyone know whether you\'re coming.\n\nSign up here, in your browser or in the Attendix app:\n$link';
  }

  @override
  String get redesignInviteTitle => 'Invite members';

  @override
  String get redesignInviteTurnOn => 'Turn it on in the settings';

  @override
  String get redesignJoinContinue => 'Continue to sign up';

  @override
  String get redesignJoinCreate => 'Start your own group';

  @override
  String get redesignJoinCreateButton => 'Start a group';

  @override
  String get redesignJoinCreateHint => 'For leaders introducing Attendix';

  @override
  String redesignJoinFound(Object group) {
    return '$group found';
  }

  @override
  String get redesignJoinHaveInvite => 'I have an invitation';

  @override
  String get redesignJoinHaveInviteHint => 'Paste the link or scan the QR code';

  @override
  String get redesignJoinIntro => 'Paste the link from your invitation.';

  @override
  String get redesignJoinInvalid =>
      'This does not look like an invitation link (attendix.de/register/…).';

  @override
  String get redesignJoinLabel => 'Invitation link';

  @override
  String get redesignJoinNoGroup =>
      'You are not in a group yet. Usually the leaders of your choir or orchestra send you an invitation link.';

  @override
  String get redesignJoinNotFound =>
      'There is no group for this link. Ask your leaders for a new link.';

  @override
  String get redesignJoinScan => 'Scan QR code';

  @override
  String get redesignJoinScanHint =>
      'Point the camera at the invitation\'s QR code.';

  @override
  String get redesignJoinScanNoCamera =>
      'The camera is not available. Allow access in the settings or paste the link.';

  @override
  String get redesignJoinScanTitle => 'Scan invitation';

  @override
  String get redesignJoinScanWrong =>
      'This is not an Attendix invitation code.';

  @override
  String get redesignJoinStepCheck => 'The leaders check your details';

  @override
  String get redesignJoinStepNotify =>
      'You get a notification as soon as you are approved';

  @override
  String redesignJoinStepReceived(Object date) {
    return 'Sign-up received on $date';
  }

  @override
  String get redesignJoinStepReceivedNoDate => 'Sign-up received';

  @override
  String get redesignJoinTitle => 'Join a group';

  @override
  String get redesignJoinWelcomeNoName => 'Welcome';

  @override
  String get redesignLoginForgot => 'Forgot password?';

  @override
  String get redesignLoginResetIntro =>
      'We will send you a link to set a new password.';

  @override
  String get redesignLoginResetSend => 'Send link';

  @override
  String get redesignManageAnnouncementsHint =>
      'Write, sent messages, automation';

  @override
  String get redesignManageGeneralTitle => 'General settings';

  @override
  String get redesignManageListMore => 'More actions';

  @override
  String get redesignManageListOrderFailed =>
      'The order could not be saved. Please try again.';

  @override
  String get redesignManageListReorder => 'Change order';

  @override
  String get redesignManageListReorderHint =>
      'Hold a handle and drag the entries into place. “Done” saves the order.';

  @override
  String get redesignManageMissingHint =>
      'Members with an e-mail but no access';

  @override
  String get redesignManageNoMatch => 'No setting matches the search.';

  @override
  String redesignManagePending(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people are waiting for approval',
      one: '1 person is waiting for approval',
    );
    return '$_temp0';
  }

  @override
  String get redesignManagePendingTitle => 'Approvals';

  @override
  String get redesignManageRecent => 'Recently opened';

  @override
  String get redesignMeAbsence => 'Report absence';

  @override
  String get redesignMeAccount => 'Account';

  @override
  String get redesignMeAdmin => 'Administration';

  @override
  String redesignMeAdminHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Instruments',
      'choir': 'Voices',
      'other': 'Subgroups',
    });
    return '$_temp0, permissions, event types, statistics and more';
  }

  @override
  String get redesignMeAllSettings => 'All settings';

  @override
  String get redesignMeApp => 'App';

  @override
  String get redesignMeAttendance => 'Your attendance';

  @override
  String redesignMeAttendanceLate(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'late $count times',
      one: 'late once',
    );
    return '$_temp0';
  }

  @override
  String get redesignMeCalendar => 'Subscribe to calendar';

  @override
  String get redesignMeCalendarIntro =>
      'With this link your calendar app shows all events and stays up to date.';

  @override
  String get redesignMeFeedback => 'Send feedback';

  @override
  String get redesignMeFeedbackSend => 'Send';

  @override
  String get redesignMeFeedbackTitle => 'Give feedback';

  @override
  String get redesignMeForMe => 'For me';

  @override
  String get redesignMeGroups => 'My groups';

  @override
  String redesignMeGroupsCount(Object count) {
    return '$count groups';
  }

  @override
  String get redesignMeHelp => 'Help';

  @override
  String get redesignMeLogout => 'Log out';

  @override
  String get redesignMeNotifications => 'Notifications';

  @override
  String get redesignMePasswordHint => 'At least 6 characters.';

  @override
  String get redesignMePasswordNew => 'New password';

  @override
  String get redesignMePasswordRepeat => 'Repeat';

  @override
  String get redesignMePhotoChange => 'Change photo';

  @override
  String get redesignMeSaved => 'Saved ✓';

  @override
  String get redesignMeSavesItself => 'Changes are saved right away.';

  @override
  String get redesignMeSaving => 'Saving …';

  @override
  String get redesignMeWhatsNew => 'New in this version';

  @override
  String redesignMembersAbsentFrom(Object date) {
    return 'away from $date';
  }

  @override
  String redesignMembersAbsentUntil(Object date) {
    return 'away until $date';
  }

  @override
  String redesignMembersActive(Object count) {
    return 'Active · $count';
  }

  @override
  String get redesignMembersAdd => 'Add person';

  @override
  String redesignMembersAverage(Object percent) {
    return 'Ø $percent %';
  }

  @override
  String redesignMembersBirthdayIn(Object count) {
    return 'Birthday in $count days';
  }

  @override
  String get redesignMembersBirthdayToday => 'Birthday today';

  @override
  String get redesignMembersBirthdayTomorrow => 'Birthday tomorrow';

  @override
  String redesignMembersByCategoryChip(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'section',
      'choir': 'category',
      'other': 'category',
    });
    return 'By $_temp0';
  }

  @override
  String redesignMembersCritical(Object count) {
    return 'Problem cases · $count';
  }

  @override
  String get redesignMembersEmpty => 'No members yet.';

  @override
  String get redesignMembersEmptyPaused => 'Nobody is paused.';

  @override
  String get redesignMembersEmptyPending => 'Nobody is waiting for approval.';

  @override
  String get redesignMembersFilterCritical => 'Problem cases';

  @override
  String redesignMembersFilterField(Object name, Object value) {
    return '$name: $value';
  }

  @override
  String get redesignMembersFilterNoAccount => 'Without account';

  @override
  String get redesignMembersFilterNoMatch => 'Nobody matches the filters.';

  @override
  String redesignMembersFilterOtherChip(Object name) {
    return 'Also in $name';
  }

  @override
  String get redesignMembersFilterOtherInstance => 'Also member of';

  @override
  String redesignMembersFilterRemove(Object name) {
    return 'Remove filter \"$name\"';
  }

  @override
  String redesignMembersFilterShow(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count people',
      one: 'Show 1 person',
      zero: 'Nobody matches',
    );
    return '$_temp0';
  }

  @override
  String get redesignMembersLeader => 'Section leader';

  @override
  String get redesignMembersLeaderShort => 'SL';

  @override
  String get redesignMembersLow => 'below 50 %';

  @override
  String get redesignMembersNew => 'new';

  @override
  String get redesignMembersNoMatch => 'Nobody matches the search.';

  @override
  String redesignMembersPaused(Object count) {
    return 'Paused · $count';
  }

  @override
  String redesignMembersPausedUntil(Object date) {
    return 'paused until $date';
  }

  @override
  String redesignMembersPending(Object count) {
    return 'Waiting · $count';
  }

  @override
  String get redesignMembersPendingHint =>
      'Tap a person to review and approve them.';

  @override
  String redesignMembersPercent(Object percent) {
    return '$percent %';
  }

  @override
  String redesignMembersSearch(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Name, instrument, section',
      'choir': 'Name or voice',
      'other': 'Name or subgroup',
    });
    return '$_temp0';
  }

  @override
  String get redesignMembersSearchLabel => 'Search members';

  @override
  String redesignMembersSection(Object title, Object count) {
    return '$title · $count';
  }

  @override
  String get redesignMembersShowFields => 'Show in list';

  @override
  String get redesignMembersShowFieldsHint =>
      'Selected details appear in every row below the name.';

  @override
  String get redesignMembersSplitBy => 'Group by';

  @override
  String get redesignMembersStats => 'Statistics';

  @override
  String redesignMembersTotal(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get redesignMessagesBellAllGroups => 'All groups';

  @override
  String get redesignMessagesBellEarlier => 'Earlier';

  @override
  String get redesignMessagesBellNew => 'New';

  @override
  String get redesignMessagesBellThisGroup => 'This group';

  @override
  String get redesignMessagesDelivery => 'Delivery';

  @override
  String get redesignMessagesIntro =>
      'Everything sent to the group, with read status.';

  @override
  String get redesignNotifAllGroups => 'For all groups';

  @override
  String get redesignNotifBirthdaysHint => 'In the morning at 8';

  @override
  String get redesignNotifBlockedAndroid =>
      'You currently get no push notifications. Allow them in the Android settings under Apps › Attendix › Notifications.';

  @override
  String get redesignNotifBlockedIos =>
      'You currently get no push notifications. Allow them in Settings.';

  @override
  String get redesignNotifBlockedMacos =>
      'You currently get no notifications. Allow them in System Settings under Notifications › Attendix.';

  @override
  String get redesignNotifBlockedTitle =>
      'Your device blocks notifications from Attendix';

  @override
  String get redesignNotifChecklistHint => 'Due items of the event checklist';

  @override
  String get redesignNotifCriticals => 'New problem cases';

  @override
  String get redesignNotifCriticalsHint =>
      'When someone meets a problem case rule';

  @override
  String get redesignNotifDutiesHint => 'When you are assigned to a duty';

  @override
  String get redesignNotifForMe => 'For me';

  @override
  String get redesignNotifGroupEnabled => 'Notifications from this group';

  @override
  String redesignNotifGroupOff(Object group) {
    return 'You get no notifications from $group.';
  }

  @override
  String redesignNotifGroupScope(Object group) {
    return 'The switches below only apply to $group.';
  }

  @override
  String get redesignNotifGroups => 'Groups';

  @override
  String get redesignNotifGroupsHint => 'Each group can be muted on its own.';

  @override
  String get redesignNotifHow => 'How';

  @override
  String get redesignNotifLead => 'As a leader';

  @override
  String get redesignNotifMaster => 'Notifications';

  @override
  String get redesignNotifMasterHint =>
      'Off means no notifications at all, neither push nor Telegram.';

  @override
  String get redesignNotifMessagesHint => 'Messages from the leaders';

  @override
  String get redesignNotifMore => 'More';

  @override
  String get redesignNotifOpenSettings => 'Open settings';

  @override
  String get redesignNotifPush => 'Push';

  @override
  String get redesignNotifPushHint => 'Notifications on your phone';

  @override
  String get redesignNotifRegistrations => 'New registrations';

  @override
  String get redesignNotifRegistrationsHint =>
      'When someone signs up via the registration link';

  @override
  String get redesignNotifRemindersHint => 'Before your events';

  @override
  String get redesignNotifSettingsFor => 'Settings for';

  @override
  String get redesignNotifSignins => 'Sign-ins';

  @override
  String get redesignNotifSigninsHint => 'When someone signs (back) in';

  @override
  String get redesignNotifSignouts => 'Sign-outs and late arrivals';

  @override
  String get redesignNotifSignoutsHint => 'E.g. “Anna Example is running late”';

  @override
  String get redesignNotifTasksHint => '2 days before your tasks are due';

  @override
  String get redesignNotifTelegram => 'Telegram';

  @override
  String get redesignNotifTelegramConnect => 'Connect';

  @override
  String get redesignNotifTelegramConnected => 'Connected';

  @override
  String get redesignNotifTelegramDisconnect => 'Disconnect';

  @override
  String get redesignNotifTelegramHint => 'Optional, via the Telegram bot';

  @override
  String get redesignNotifUpdatesHint => 'When a new app version is available';

  @override
  String redesignOwnAnswerDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can still answer for $count days.',
      one: 'You can still answer for 1 day.',
      zero: 'You can still answer today.',
    );
    return '$_temp0';
  }

  @override
  String get redesignOwnAskReason => 'The leaders ask for the reason.';

  @override
  String get redesignOwnComeLater => 'Coming later';

  @override
  String get redesignOwnComingLater => 'You\'re coming later';

  @override
  String get redesignOwnIn => 'You\'re in';

  @override
  String get redesignOwnInfos => 'Event info';

  @override
  String get redesignOwnMore => 'More';

  @override
  String get redesignOwnNoAnswer => 'No answer yet';

  @override
  String get redesignOwnNoNotes => 'No scores';

  @override
  String get redesignOwnNoNotesFor => 'There are no scores for your part.';

  @override
  String get redesignOwnNotFound => 'This event is no longer in your list.';

  @override
  String get redesignOwnNotRecorded => 'Not recorded';

  @override
  String get redesignOwnNoteToLeaders => 'Note to the leaders';

  @override
  String get redesignOwnOpenMine => 'Open your scores';

  @override
  String get redesignOwnPlanAll => 'View all';

  @override
  String get redesignOwnPlanLive => 'Live view';

  @override
  String redesignOwnPlanMore(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more items',
      one: 'and 1 more item',
    );
    return '$_temp0';
  }

  @override
  String get redesignOwnPlanned => 'You\'re scheduled';

  @override
  String get redesignOwnPrintMine => 'My scores as one PDF';

  @override
  String redesignOwnPrintMineHint(Object count, Object total) {
    return '$count of $total works';
  }

  @override
  String get redesignOwnProgramPending => 'The programme has not been set yet.';

  @override
  String get redesignOwnRoute => 'Directions';

  @override
  String get redesignOwnYouConduct => 'You conduct';

  @override
  String get redesignOwnYourAttendance => 'Your attendance';

  @override
  String get redesignParentsAllKids => 'All children';

  @override
  String redesignParentsChildRate(Object name, Object percent) {
    return '$name · $percent %';
  }

  @override
  String get redesignParentsListAccounts => 'Other accounts with parent access';

  @override
  String get redesignParentsListAdd => 'Add parents';

  @override
  String get redesignParentsListEmpty => 'No parents signed up yet';

  @override
  String get redesignParentsListEmptyHint =>
      'Parents sign up via the link and choose \"My child\". Then you approve them.';

  @override
  String get redesignParentsListIntro =>
      'Parents see their children\'s attendance and excuse them.';

  @override
  String get redesignParentsListPending => 'Waiting for approval';

  @override
  String redesignParentsListPendingFrom(Object name) {
    return 'from $name';
  }

  @override
  String get redesignParentsListRemove => 'Remove parent';

  @override
  String get redesignParentsRoute => 'Directions';

  @override
  String get redesignParentsToday => 'Today';

  @override
  String get redesignPendingListEmpty =>
      'Nobody is waiting for approval right now.';

  @override
  String get redesignPendingListIntro =>
      'These people have registered and are waiting for your approval. Tap a person to review them.';

  @override
  String get redesignPersonAbsence => 'Away';

  @override
  String redesignPersonAbsenceRange(Object from, Object until) {
    return '$from to $until';
  }

  @override
  String get redesignPersonAllTermine => 'Show all events';

  @override
  String get redesignPersonAttendance => 'Attendance';

  @override
  String get redesignPersonBirthday => 'Birthday';

  @override
  String get redesignPersonEdit => 'Edit';

  @override
  String get redesignPersonFormArchived => 'This person is archived.';

  @override
  String get redesignPersonFormContact => 'Contact';

  @override
  String get redesignPersonFormCreate => 'Create';

  @override
  String get redesignPersonFormCreateButton => 'Add person';

  @override
  String redesignPersonFormEditTitle(Object name) {
    return 'Edit $name';
  }

  @override
  String get redesignPersonFormEmailHint => 'Gets access to the app with it';

  @override
  String redesignPersonFormEmailUsedBy(Object name) {
    return 'This email is used by $name in another group. Take over the data?';
  }

  @override
  String get redesignPersonFormEmailUsedMany =>
      'This email is already used in other groups. Whose data should be taken over?';

  @override
  String get redesignPersonFormExistingUserHint =>
      'If an account already exists for this e-mail address, it is added to this group automatically.';

  @override
  String get redesignPersonFormMatchDismiss => 'Hide';

  @override
  String get redesignPersonFormMatchFound => 'Person found in another group?';

  @override
  String get redesignPersonFormMore => 'More details';

  @override
  String get redesignPersonFormMoreHint =>
      'Birthday, joined, teacher, custom fields and more';

  @override
  String get redesignPersonFormNewTitle => 'New person';

  @override
  String get redesignPersonFormNoMatchOther =>
      'No matching person was found in your other groups.';

  @override
  String get redesignPersonFormNotAllowed =>
      'Only admins and responsible persons can add and edit people.';

  @override
  String get redesignPersonFormNotSet => 'Not set';

  @override
  String get redesignPersonFormOtherGroups => 'Other groups';

  @override
  String get redesignPersonFormProblemSave => 'Save conversation';

  @override
  String get redesignPersonFormSaved => 'Saved ✓';

  @override
  String get redesignPersonFormSearchOtherGroup => 'Search in other group';

  @override
  String get redesignPersonFormTransferOther => 'Transfer to another group';

  @override
  String get redesignPersonHistory => 'History';

  @override
  String redesignPersonInDays(Object count) {
    return 'in $count days';
  }

  @override
  String get redesignPersonJoined => 'Member since';

  @override
  String redesignPersonLastTermine(Object count) {
    return 'Last $count events, newest on the right';
  }

  @override
  String get redesignPersonNoTermine => 'No past events yet.';

  @override
  String get redesignPersonNotFound => 'This person is no longer here.';

  @override
  String get redesignPersonNotes => 'Note';

  @override
  String redesignPersonOfTermine(Object attended, Object total) {
    return '$attended of $total events';
  }

  @override
  String get redesignPersonOverall => 'Overall';

  @override
  String get redesignPersonPause => 'Pause';

  @override
  String get redesignPersonPaused => 'Paused';

  @override
  String get redesignPersonPausedOpen => 'no end date';

  @override
  String get redesignPersonPending => 'Waiting for approval.';

  @override
  String redesignPersonPercent(Object percent) {
    return '$percent %';
  }

  @override
  String get redesignPersonResume => 'Active again';

  @override
  String get redesignPersonReview => 'Review and approve';

  @override
  String redesignPersonSince(Object year) {
    return 'since $year';
  }

  @override
  String redesignPersonSinceDate(Object date) {
    return 'since $date';
  }

  @override
  String get redesignPersonToday => 'today';

  @override
  String get redesignPersonTomorrow => 'tomorrow';

  @override
  String get redesignPlanAdd => 'Add';

  @override
  String redesignPlanAddAfter(Object name) {
    return 'Inserted after “$name”';
  }

  @override
  String get redesignPlanAddAnother => 'Add another plan';

  @override
  String get redesignPlanAddAnotherHint =>
      'e.g. for day 2 or a second rehearsal';

  @override
  String get redesignPlanAddBlock => 'Block';

  @override
  String get redesignPlanAddBlockRow => 'Programme block';

  @override
  String get redesignPlanAddBlockRowHint => 'Several items under one heading';

  @override
  String get redesignPlanAddDefaultField => 'Add default field';

  @override
  String get redesignPlanAddEnd => 'Added at the end';

  @override
  String redesignPlanAddInBlock(Object name) {
    return 'Item in “$name”';
  }

  @override
  String get redesignPlanAddItem => 'Item';

  @override
  String get redesignPlanAddNote => 'Note';

  @override
  String get redesignPlanAddPlan => 'Plan';

  @override
  String get redesignPlanAddPoint => 'Programme item';

  @override
  String get redesignPlanAddPointHint => 'Item, note or works';

  @override
  String get redesignPlanAddPointHintNoWorks => 'Item or note';

  @override
  String get redesignPlanAddTitle => 'Add';

  @override
  String get redesignPlanAddWorks => 'Works';

  @override
  String get redesignPlanAfterBlock => 'Insert item after the block';

  @override
  String get redesignPlanAllCurrent => 'All current works';

  @override
  String get redesignPlanBack => 'Event';

  @override
  String get redesignPlanBlockName => 'Block name';

  @override
  String get redesignPlanBlockRow => 'Block';

  @override
  String redesignPlanBlockTemplateHint(Object count) {
    return 'Block · $count min';
  }

  @override
  String get redesignPlanCollapse => 'Collapse block';

  @override
  String get redesignPlanCollapsed => 'collapsed';

  @override
  String get redesignPlanContent => 'Content';

  @override
  String redesignPlanCopied(Object date) {
    return 'Run sheet of $date copied';
  }

  @override
  String get redesignPlanCopyFrom => 'Copy run sheet from another event';

  @override
  String get redesignPlanCopyFromHint => 'For example from the last rehearsal';

  @override
  String get redesignPlanCopyFromNone =>
      'No earlier event of this type has a run sheet.';

  @override
  String get redesignPlanCopyFromReplace => 'Replace';

  @override
  String redesignPlanCopyFromReplaceMessage(num count, Object date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return 'The current run sheet ($_temp0) will be replaced by the one from $date.';
  }

  @override
  String get redesignPlanCopyFromReplaceTitle => 'Replace run sheet?';

  @override
  String get redesignPlanCopyFromTitle => 'Copy run sheet from';

  @override
  String redesignPlanCopyOf(Object name) {
    return 'Copy of “$name”';
  }

  @override
  String get redesignPlanCreatePlan => 'Create plan';

  @override
  String get redesignPlanDay => 'Day';

  @override
  String get redesignPlanDelete => 'Delete';

  @override
  String get redesignPlanDeleteHint => 'Can be undone';

  @override
  String get redesignPlanDownload => 'Download';

  @override
  String get redesignPlanDrag => 'Drag to reorder';

  @override
  String redesignPlanDropInBlock(Object name) {
    return 'into “$name”';
  }

  @override
  String get redesignPlanDuration => 'Duration';

  @override
  String get redesignPlanDurationHint => 'Times below update right away';

  @override
  String redesignPlanDurationLabel(Object name, Object count) {
    return 'Duration of $name: $count minutes';
  }

  @override
  String get redesignPlanEdit => 'Edit';

  @override
  String get redesignPlanEditHint => 'Name, info, duration';

  @override
  String get redesignPlanEmptyCopy => 'Like the last event';

  @override
  String redesignPlanEmptyCopyHint(Object date, Object count) {
    return 'Copy of $date · $count';
  }

  @override
  String get redesignPlanEmptyTitle => 'How to start?';

  @override
  String get redesignPlanEnd => 'End';

  @override
  String redesignPlanEventWorksAdd(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count works',
      one: 'Add 1 work',
      zero: 'Add works',
    );
    return '$_temp0';
  }

  @override
  String get redesignPlanEventWorksAll => 'All';

  @override
  String redesignPlanEventWorksCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works',
      one: '1 work',
    );
    return '$_temp0';
  }

  @override
  String get redesignPlanEventWorksNone => 'None';

  @override
  String get redesignPlanEventWorksOther => 'Another work';

  @override
  String get redesignPlanEventWorksOtherHint => 'From the work list';

  @override
  String get redesignPlanEventWorksThis => 'This event';

  @override
  String get redesignPlanEventWorksTitle => 'Take over works';

  @override
  String get redesignPlanExpand => 'Expand block';

  @override
  String get redesignPlanHeading => 'Heading';

  @override
  String get redesignPlanHint =>
      'Tap a duration to change it, tap an item for everything else. Drag the handle to reorder: above “+ Item in …” an item lands in the block, below it after the block.';

  @override
  String get redesignPlanHintDismiss => 'Got it';

  @override
  String redesignPlanHours(Object count) {
    return '$count h';
  }

  @override
  String redesignPlanHoursMinutes(Object hours, Object minutes) {
    return '$hours h $minutes min';
  }

  @override
  String redesignPlanInBlock(Object name) {
    return 'in block “$name”';
  }

  @override
  String get redesignPlanInsertAfter => 'Insert item after';

  @override
  String get redesignPlanInvalid =>
      'Not saved yet: every item needs a duration';

  @override
  String get redesignPlanInvalidEmpty => 'Not saved yet: add at least one item';

  @override
  String get redesignPlanInvalidEmptyToast => 'Add at least one item.';

  @override
  String redesignPlanItemCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get redesignPlanJoinBlock => 'Into the block above';

  @override
  String get redesignPlanLeaveBlock => 'Take out of the block';

  @override
  String get redesignPlanLess => '5 minutes less';

  @override
  String get redesignPlanLess1 => '1 minute less';

  @override
  String get redesignPlanMinUnit => 'min';

  @override
  String redesignPlanMinutes(Object count) {
    return '$count min';
  }

  @override
  String get redesignPlanMore => 'More actions';

  @override
  String get redesignPlanMore1 => '1 minute more';

  @override
  String get redesignPlanMore5 => '5 minutes more';

  @override
  String get redesignPlanMoveDown => 'Move down';

  @override
  String get redesignPlanMoveUp => 'Move up';

  @override
  String get redesignPlanNameHint => 'Name (optional)';

  @override
  String get redesignPlanNewPlan => 'New plan';

  @override
  String get redesignPlanNext => 'Next event';

  @override
  String get redesignPlanNoBlock => 'No block';

  @override
  String get redesignPlanNotes => 'Event notes';

  @override
  String redesignPlanOrgFieldHint(Object count) {
    return 'Organisation field · $count min';
  }

  @override
  String get redesignPlanOrgHint => 'Shown in the organisation\'s plan';

  @override
  String redesignPlanOrgPlansIntro(Object org) {
    return 'Run sheets of all groups in “$org”';
  }

  @override
  String get redesignPlanOrgPlansUpcoming => 'Upcoming';

  @override
  String get redesignPlanOrgTemplateHint => 'Organisation template';

  @override
  String get redesignPlanOther => 'More';

  @override
  String get redesignPlanPickBlock => 'Choose block';

  @override
  String get redesignPlanPlanPick => 'Choose event';

  @override
  String redesignPlanPlanSection(Object name) {
    return 'Plan “$name”';
  }

  @override
  String get redesignPlanPlansSection => 'Plans of this event';

  @override
  String get redesignPlanPrev => 'Previous event';

  @override
  String get redesignPlanPublicLink => 'Public link';

  @override
  String get redesignPlanPublicLinkHint => 'View or co-edit without an account';

  @override
  String get redesignPlanPublicLinkShared => 'Shared · tap to change or stop';

  @override
  String get redesignPlanQuickAddBlockCreate => 'Create block';

  @override
  String get redesignPlanQuickAddBlockHint =>
      'New items then go into this block.';

  @override
  String get redesignPlanQuickAddButton => 'Add';

  @override
  String get redesignPlanQuickAddHint =>
      'The sheet stays open until you tap “Done”.';

  @override
  String redesignPlanQuickAddInBlock(Object name) {
    return 'Into “$name”';
  }

  @override
  String get redesignPlanQuickAddInBlockHint =>
      'New items go to the end of the block';

  @override
  String redesignPlanQuickAddMore(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'note': 'Add another note',
      'other': 'Add another item',
    });
    return '$_temp0';
  }

  @override
  String redesignPlanQuickAddSummary(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items added',
      one: '1 item added',
    );
    return '$_temp0';
  }

  @override
  String get redesignPlanQuickAddTarget => 'New items go';

  @override
  String get redesignPlanQuickAddTargetBehind => 'behind the block';

  @override
  String redesignPlanQuickAddTargetIn(Object name) {
    return 'into “$name”';
  }

  @override
  String get redesignPlanRegister => 'Sectional rehearsal';

  @override
  String get redesignPlanRegisterApply => 'Apply';

  @override
  String get redesignPlanRegisterChange => 'Change groups and conductors';

  @override
  String get redesignPlanRegisterChangeHint => 'The rounds are rebuilt';

  @override
  String get redesignPlanRegisterDuration => 'Duration';

  @override
  String get redesignPlanRegisterHint =>
      'Groups rehearse in parallel, conductors rotate';

  @override
  String get redesignPlanRegisterIncomplete =>
      'Pick at least two groups and one lead.';

  @override
  String get redesignPlanRegisterInsert => 'Insert into the schedule';

  @override
  String redesignPlanRegisterMoreGroups(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'More groups than leads: in every round $count groups rehearse on their own.',
      one:
          'More groups than leads: in every round one group rehearses on its own.',
    );
    return '$_temp0';
  }

  @override
  String redesignPlanRegisterMoreLeads(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'More leads than groups: in every round $count leads have a break.',
      one: 'More leads than groups: in every round one lead has a break.',
    );
    return '$_temp0';
  }

  @override
  String get redesignPlanRegisterOwnGroup => 'Own group';

  @override
  String get redesignPlanRegisterOwnGroupHint => 'e.g. Low voices';

  @override
  String redesignPlanRegisterOwnGroupRemove(Object name) {
    return 'Remove group “$name”';
  }

  @override
  String get redesignPlanRegisterOwnGroupTitle => 'Add group';

  @override
  String get redesignPlanRegisterPerson => 'Person';

  @override
  String get redesignPlanRegisterPersonSearch => 'Search name';

  @override
  String get redesignPlanRegisterPersonTitle => 'Who else leads?';

  @override
  String redesignPlanRegisterPersonUse(Object name) {
    return 'Use “$name”';
  }

  @override
  String redesignPlanRegisterPreview(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Preview · $count rounds',
      one: 'Preview · 1 round',
    );
    return '$_temp0';
  }

  @override
  String redesignPlanRegisterRound(Object n) {
    return 'Round $n';
  }

  @override
  String get redesignPlanRegisterSelf => 'on their own';

  @override
  String get redesignPlanRegisterShare => 'Share as table';

  @override
  String get redesignPlanRegisterShareHint => 'PDF or image';

  @override
  String get redesignPlanRegisterShuffle => 'Shuffle again';

  @override
  String redesignPlanRegisterStarts(Object time) {
    return 'Starts at $time';
  }

  @override
  String get redesignPlanRegisterTime => 'Time';

  @override
  String get redesignPlanRegisterWhichGroups => 'Which groups rehearse?';

  @override
  String get redesignPlanRegisterWhoLeads => 'Who leads?';

  @override
  String redesignPlanRemoved(Object name) {
    return '“$name” removed';
  }

  @override
  String get redesignPlanSaved => 'Saved';

  @override
  String get redesignPlanSaving => 'Saving …';

  @override
  String get redesignPlanSettings => 'For this plan';

  @override
  String get redesignPlanShare => 'Share';

  @override
  String get redesignPlanShareBrandingHint =>
      'Logo and name in the PDF and the image';

  @override
  String get redesignPlanShareHint => 'Members see the run sheet in the event';

  @override
  String get redesignPlanShareImage => 'Export as image';

  @override
  String get redesignPlanShareImageHint => 'Save or pass on';

  @override
  String get redesignPlanSharePdf2x => '2x A5';

  @override
  String get redesignPlanSharePdf2xHint => 'Twice side by side on one sheet';

  @override
  String get redesignPlanSharePdfA5 => 'A5';

  @override
  String get redesignPlanSharePdfA5Hint => 'One schedule on an A5 sheet';

  @override
  String get redesignPlanSharePdfAll => 'All plans';

  @override
  String get redesignPlanSharePdfAllHint =>
      'All plans of this event in one PDF';

  @override
  String get redesignPlanSharePdfHint => 'Normal, A5 or 2x A5';

  @override
  String get redesignPlanSharePdfHintAll => 'Normal, A5, 2x A5 or all plans';

  @override
  String get redesignPlanSharePdfNormal => 'Normal';

  @override
  String get redesignPlanSharePdfNormalHint => 'One schedule per page';

  @override
  String get redesignPlanSongInPlan => 'in plan';

  @override
  String get redesignPlanStart => 'Start';

  @override
  String get redesignPlanStartAsk => 'How would you like to start?';

  @override
  String get redesignPlanStartEmpty => 'Start empty';

  @override
  String get redesignPlanStartNone => 'No schedule yet';

  @override
  String get redesignPlanStartTemplate => 'From a template';

  @override
  String redesignPlanStartTemplateHint(Object name) {
    return 'For example $name';
  }

  @override
  String redesignPlanStartWorks(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'probe': 'With the works of this rehearsal',
      'auftritt': 'With the works of this performance',
      'other': 'With the works of this event',
    });
    return '$_temp0';
  }

  @override
  String redesignPlanStartWorksHint(num count, Object minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works, $minutes min each',
      one: '1 work, $minutes min',
    );
    return '$_temp0';
  }

  @override
  String get redesignPlanTelegram => 'Via Telegram';

  @override
  String get redesignPlanTemplateDelete => 'Delete template';

  @override
  String get redesignPlanTemplateHint => 'Template · saved right away';

  @override
  String get redesignPlanTemplatePick => 'Choose a template';

  @override
  String redesignPlanTemplateStarts(Object time) {
    return 'The schedule starts at $time, like the event.';
  }

  @override
  String redesignPlanTemplatesIntro(Object org) {
    return 'Apply to all groups of the organisation “$org”.';
  }

  @override
  String get redesignPlanTitle => 'Run sheet';

  @override
  String get redesignPlanTitleHint =>
      'Shown above the run sheet and in the PDF';

  @override
  String get redesignPlanUndo => 'Undo';

  @override
  String redesignPlanUntil(Object time) {
    return 'until $time';
  }

  @override
  String get redesignPlanViewNow => 'Now';

  @override
  String get redesignPlanViewWhich => 'Which plan';

  @override
  String get redesignPlanViewWhole => 'Whole plan';

  @override
  String redesignPlanWorksInserted(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works inserted at the end',
      one: '1 work inserted at the end',
    );
    return '$_temp0';
  }

  @override
  String redesignPlanWorksPlaced(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works put in',
      one: '1 work put in',
    );
    return '$_temp0';
  }

  @override
  String get redesignPultAllOpen => 'All open present';

  @override
  String get redesignPultBack => 'Event';

  @override
  String get redesignPultDone => 'Done';

  @override
  String redesignPultGroupCount(Object present, Object total) {
    return '$present / $total present';
  }

  @override
  String get redesignPultHint =>
      'Tap = present · tap again = back · press and hold = more statuses';

  @override
  String get redesignPultOpen => 'Stand mode';

  @override
  String get redesignPultOpenHint =>
      'Big tiles to tap, made for the tablet on the stand';

  @override
  String get redesignPultStatusOpen => 'open';

  @override
  String redesignPultTitle(Object title) {
    return '$title · Stand mode';
  }

  @override
  String redesignRemindBody(Object event, Object when) {
    return 'we still need your answer for \"$event\" on $when. Please answer briefly in Attendix. Thanks!';
  }

  @override
  String redesignRemindBodyNoTitle(Object when) {
    return 'we still need your answer for $when. Please answer briefly in Attendix. Thanks!';
  }

  @override
  String get redesignRemindCopied => 'Text copied';

  @override
  String get redesignRemindFailed => 'Sending didn\'t work.';

  @override
  String redesignRemindHello(Object name) {
    return 'Hi $name,';
  }

  @override
  String get redesignRemindHelloAll => 'Hi all,';

  @override
  String get redesignRemindHint =>
      'Push and e-mail only reach people with an app account, each with their name. Share the text for everyone else.';

  @override
  String get redesignRemindMessageHelper => 'Starts with \"Hi first name,\"';

  @override
  String get redesignRemindMessageLabel => 'Message';

  @override
  String get redesignRemindNoApp => 'no app';

  @override
  String redesignRemindPartlyFailed(Object sent, Object failed) {
    return '$sent sent, $failed failed';
  }

  @override
  String redesignRemindPush(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Send push to $count people',
      one: 'Send push to 1 person',
    );
    return '$_temp0';
  }

  @override
  String get redesignRemindReached => 'reminded';

  @override
  String redesignRemindSent(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reminder sent to $count people',
      one: 'Reminder sent to 1 person',
    );
    return '$_temp0';
  }

  @override
  String get redesignRemindShare => 'Share as text';

  @override
  String redesignRemindShareText(Object event, Object when) {
    return 'Hi all, we still need your answer for \"$event\" on $when. Please answer briefly in Attendix. Thanks!';
  }

  @override
  String redesignRemindShareTextNoTitle(Object when) {
    return 'Hi all, we still need your answer for $when. Please answer briefly in Attendix. Thanks!';
  }

  @override
  String redesignRemindSomeLink(Object count) {
    return 'remind $count';
  }

  @override
  String redesignRemindTitle(Object count) {
    return '$count still open';
  }

  @override
  String redesignShiftFrom(Object time) {
    return 'from $time';
  }

  @override
  String get redesignShiftHalfHourHint => 'Half hours via the steps (0.5 h)';

  @override
  String redesignShiftHours(Object hours) {
    return '$hours h';
  }

  @override
  String get redesignShiftLocked => 'locked, already assigned';

  @override
  String get redesignShiftRemoveFixed => 'Remove fixed shift';

  @override
  String get redesignShiftRemoveSegment => 'Remove section';

  @override
  String redesignShiftTimes(Object count) {
    return '$count ×';
  }

  @override
  String get redesignShiftUnnamed => 'Unnamed';

  @override
  String get redesignShiftWork => 'Shift';

  @override
  String get redesignShiftsListAdd => 'Add shift plan';

  @override
  String redesignShiftsListCycle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cycle of $count days',
      one: 'Cycle of 1 day',
    );
    return '$_temp0';
  }

  @override
  String get redesignShiftsListEmpty => 'No shift plans yet.';

  @override
  String get redesignShiftsListImportant =>
      'Attendances are updated when a new event is created and when a plan is assigned to a person.';

  @override
  String get redesignShiftsListIntro =>
      'Shift plans excuse people automatically when they work a shift at the time of an event. Assign a plan on the person.';

  @override
  String redesignShiftsListShifts(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shifts',
      one: '1 shift',
    );
    return '$_temp0';
  }

  @override
  String get redesignSignoutCannot => 'I can\'t come';

  @override
  String get redesignSignoutChildCannot => 'Can\'t come';

  @override
  String get redesignSignoutChildLater => 'Coming late';

  @override
  String get redesignSignoutChildPrivacy => 'Only the leaders see the reason.';

  @override
  String get redesignSignoutLater => 'I\'ll be late';

  @override
  String get redesignSignoutOther => 'Other reason';

  @override
  String get redesignSignoutOtherHint =>
      'Describe briefly (at least 5 characters)';

  @override
  String get redesignSignoutPrivacy => 'Only the leaders see your reason.';

  @override
  String get redesignSignoutReason => 'Reason';

  @override
  String get redesignSignoutSubmit => 'Sign out';

  @override
  String get redesignSignoutSubmitLate => 'Report delay';

  @override
  String get redesignSplitEventsEmpty => 'Choose an event on the left.';

  @override
  String get redesignSplitMembersActive => 'active';

  @override
  String get redesignSplitMembersBirthdays => 'Upcoming birthdays';

  @override
  String get redesignSplitMembersCritical => 'Problem cases';

  @override
  String get redesignSplitMembersEmpty => 'Choose a person on the left.';

  @override
  String get redesignSplitMembersHint => 'Choose a person on the left.';

  @override
  String get redesignSplitMembersPaused => 'paused';

  @override
  String get redesignSplitMembersPending => 'requests';

  @override
  String redesignSplitMore(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more',
      one: 'and 1 more',
    );
    return '$_temp0';
  }

  @override
  String get redesignSplitOverviewTitle => 'Overview';

  @override
  String get redesignSplitPlansEmpty => 'Choose a run sheet on the left.';

  @override
  String get redesignSplitWorksCount => 'Works';

  @override
  String get redesignSplitWorksCurrentHint =>
      'Your sheet music for the coming events. All works are on the left.';

  @override
  String get redesignSplitWorksEmpty => 'Choose a work on the left.';

  @override
  String get redesignSplitWorksHint =>
      'Choose a work on the left or start here.';

  @override
  String get redesignSplitWorksLongAgo => 'Longest since last time';

  @override
  String get redesignSplitWorksMissing => 'No sheet music yet';

  @override
  String redesignSplitWorksNext(Object date) {
    return 'Planned next · $date';
  }

  @override
  String get redesignSplitWorksWithFiles => 'with sheet music';

  @override
  String get redesignSplitWorksWithoutFiles => 'without sheet music';

  @override
  String get redesignStatsAvg => 'Ø attendance';

  @override
  String redesignStatsBar(Object date, Object percent) {
    return '$date: $percent %';
  }

  @override
  String get redesignStatsEmpty => 'There are no events in this period.';

  @override
  String get redesignStatsEvents => 'Events';

  @override
  String get redesignStatsLoadFailed => 'Could not load the insights.';

  @override
  String redesignStatsLow(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people below 50 %',
      one: '1 person below 50 %',
    );
    return '$_temp0';
  }

  @override
  String get redesignStatsMembers => 'Active';

  @override
  String get redesignStatsPerEvent => 'Attendance per event';

  @override
  String redesignStatsPerEventHint(Object count) {
    return 'The last $count events';
  }

  @override
  String redesignStatsPerGroup(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'Per $_temp0';
  }

  @override
  String get redesignStatsRange12m => '12 months';

  @override
  String get redesignStatsRange3m => '3 months';

  @override
  String get redesignStatsRangeSeason => 'Season';

  @override
  String get redesignStatsTitle => 'Insights';

  @override
  String get redesignStatusAbsent => 'Absent';

  @override
  String get redesignStatusExcused => 'Excused';

  @override
  String get redesignStatusLate => 'Late';

  @override
  String get redesignStatusLater => 'Coming later';

  @override
  String get redesignStatusOpen => 'Open';

  @override
  String get redesignStatusYes => 'Attending';

  @override
  String get redesignTabEvents => 'Events';

  @override
  String get redesignTabMe => 'More';

  @override
  String get redesignTabMembers => 'Members';

  @override
  String get redesignTabToday => 'Today';

  @override
  String get redesignTabWorks => 'Works';

  @override
  String get redesignTeacherEditContact => 'Contact';

  @override
  String get redesignTeacherEditInstruments => 'Instruments';

  @override
  String get redesignTeacherEditInstrumentsHint => 'Tap to select or deselect.';

  @override
  String get redesignTeacherEditName => 'Name';

  @override
  String get redesignTeacherEditNameEmpty => 'An empty name is not saved.';

  @override
  String get redesignTeacherEditNotFound => 'This teacher no longer exists.';

  @override
  String get redesignTeacherEditNotes => 'Notes';

  @override
  String get redesignTeacherEditPlayers => 'Players';

  @override
  String get redesignTeacherEditPlayersNone =>
      'Nobody learns with this teacher yet.';

  @override
  String get redesignTeacherEditPrivate => 'Private teacher';

  @override
  String get redesignTeacherEditTitle => 'Edit teacher';

  @override
  String get redesignTeachersListAdd => 'Add teacher';

  @override
  String get redesignTeachersListAddFailed => 'The teacher could not be added.';

  @override
  String get redesignTeachersListAddFirst => 'Add first teacher';

  @override
  String get redesignTeachersListEmpty => 'No teachers yet.';

  @override
  String get redesignTeachersListEmptyHint =>
      'As soon as you add the first teacher, the “Teacher” field appears automatically when editing a person. While the list is empty, everything stays uncluttered.';

  @override
  String get redesignTeachersListIntro =>
      'Teachers and the instruments they teach. Who learns with whom is set on the person.';

  @override
  String get redesignTenantsAnother => 'Another group';

  @override
  String get redesignTenantsAskOnStart => 'Choose group after signing in';

  @override
  String get redesignTenantsAskOnStartHint =>
      'Asks which group to open after each sign-in.';

  @override
  String get redesignTenantsCannotDelete =>
      'Only admins of the group can delete it.';

  @override
  String get redesignTenantsCreate => 'Start a new group';

  @override
  String get redesignTenantsCreated => 'Created on';

  @override
  String get redesignTenantsCurrent => 'Current';

  @override
  String get redesignTenantsDelete => 'Delete group';

  @override
  String get redesignTenantsDeleteAccount => 'Delete account';

  @override
  String get redesignTenantsDeleteDone => 'The group was deleted.';

  @override
  String get redesignTenantsDeleteFailed => 'The group could not be deleted.';

  @override
  String redesignTenantsDeleteMessage(Object name) {
    return '“$name” will be deleted with all its data. This cannot be undone. Enter the group\'s name to confirm:';
  }

  @override
  String get redesignTenantsDeleteNamePh => 'Group name';

  @override
  String get redesignTenantsDeleteTitle => 'Delete group?';

  @override
  String get redesignTenantsDeleteWrongName => 'The name does not match.';

  @override
  String get redesignTenantsDetailTitle => 'Group';

  @override
  String get redesignTenantsDetails => 'Details';

  @override
  String get redesignTenantsFavorite => 'Mark as favourite';

  @override
  String redesignTenantsFavoriteRemoved(Object name) {
    return '“$name” is no longer a favourite.';
  }

  @override
  String redesignTenantsFavoriteSet(Object name) {
    return '“$name” is now a favourite.';
  }

  @override
  String get redesignTenantsIntro => 'Tap a group to open it.';

  @override
  String get redesignTenantsJoin => 'Join a group';

  @override
  String get redesignTenantsMembers => 'Members';

  @override
  String redesignTenantsMore(Object name) {
    return 'More for $name';
  }

  @override
  String get redesignTenantsNewCreated => 'The group was created.';

  @override
  String get redesignTenantsNewMain => 'Main group';

  @override
  String redesignTenantsNewMainHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'Choose instruments above and add more later in Manage.',
      'choir': 'Choose voices above and add more later in Manage.',
      'other': 'Add subgroups later in Manage.',
    });
    return 'The main group is for the leaders (e.g. conductors, board). It cannot be deleted and gets more rights. $_temp0';
  }

  @override
  String get redesignTenantsNewMainName => 'Name of the main group';

  @override
  String get redesignTenantsNewMissing =>
      'Please fill in name, short name and main group.';

  @override
  String get redesignTenantsNewName => 'Name';

  @override
  String get redesignTenantsNewNameHint => 'Shown in the app.';

  @override
  String get redesignTenantsNewShort => 'Short name';

  @override
  String get redesignTenantsNewShortHint =>
      'For compact places, e.g. the group list.';

  @override
  String get redesignTenantsNewSubmit => 'Create';

  @override
  String get redesignTenantsNewTitle => 'New group';

  @override
  String get redesignTenantsNewType => 'Kind of group';

  @override
  String get redesignTenantsNotFound => 'This group no longer exists.';

  @override
  String get redesignTenantsRegion => 'Region';

  @override
  String get redesignTenantsRole => 'Your role';

  @override
  String get redesignTenantsStart => 'After signing in';

  @override
  String get redesignTenantsTitle => 'Groups';

  @override
  String get redesignTenantsTypeGeneral => 'General';

  @override
  String get redesignTenantsUnfavorite => 'Remove favourite';

  @override
  String get redesignTodayAllEvents => 'All events';

  @override
  String get redesignTodayAnswerChildren => 'Answer for my children';

  @override
  String get redesignTodayAnswered => 'All answered';

  @override
  String get redesignTodayAttention => 'Needs your attention';

  @override
  String redesignTodayBirthday(Object name, Object day) {
    return 'Upcoming birthday: $name ($day)';
  }

  @override
  String redesignTodayBirthdays(Object list) {
    return 'Upcoming birthdays: $list';
  }

  @override
  String get redesignTodayBirthdaysLabel => 'Birthdays';

  @override
  String get redesignTodayChangeAnswer => 'Change';

  @override
  String get redesignTodayChangeTo => 'Change answer';

  @override
  String get redesignTodayChildFailed => 'That didn\'t work. Please try again.';

  @override
  String get redesignTodayChildIn => 'Attending';

  @override
  String get redesignTodayChildNo => 'Can\'t come';

  @override
  String redesignTodayChildOpen(Object name) {
    return '$name open';
  }

  @override
  String get redesignTodayChildYes => 'Will attend';

  @override
  String redesignTodayCountAbsent(Object count) {
    return '$count absent';
  }

  @override
  String redesignTodayCountExcused(Object count) {
    return '$count excused';
  }

  @override
  String redesignTodayCountLater(Object count) {
    return '$count later';
  }

  @override
  String redesignTodayCountOpen(Object count) {
    return '$count open';
  }

  @override
  String redesignTodayCountYes(Object count) {
    return '$count attending';
  }

  @override
  String redesignTodayCritical(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problem cases',
      one: '1 problem case',
    );
    return '$_temp0';
  }

  @override
  String get redesignTodayCriticalHint => 'By your problem case rules';

  @override
  String get redesignTodayDayToday => 'Today';

  @override
  String get redesignTodayDayTomorrow => 'Tomorrow';

  @override
  String redesignTodayDeadline(Object date) {
    return 'Answer by $date';
  }

  @override
  String get redesignTodayDutyQuestion =>
      'You have been assigned. Do you confirm?';

  @override
  String redesignTodayGreeting(Object name) {
    return 'Hi $name';
  }

  @override
  String redesignTodayHoliday(Object name, Object range) {
    return '$name · $range';
  }

  @override
  String redesignTodayInHours(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count h',
      one: 'in $count h',
    );
    return '$_temp0';
  }

  @override
  String redesignTodayInMinutes(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count min',
      one: 'in $count min',
    );
    return '$_temp0';
  }

  @override
  String get redesignTodayLater => 'I\'ll be late …';

  @override
  String get redesignTodayLoadFailed => 'This could not be loaded.';

  @override
  String get redesignTodayLoading => 'Loading …';

  @override
  String get redesignTodayMore => 'More about this event';

  @override
  String redesignTodayMoreCount(Object count) {
    return '+$count';
  }

  @override
  String get redesignTodayMySection => 'My section';

  @override
  String get redesignTodayMySectionHint => 'Attendance of your section';

  @override
  String get redesignTodayNextEvent => 'Next event';

  @override
  String get redesignTodayNo => 'Can\'t make it';

  @override
  String get redesignTodayNoAfterAll => 'Sign out';

  @override
  String get redesignTodayNoChildren =>
      'No child is linked to your account yet. Your group\'s leaders do that for you.';

  @override
  String get redesignTodayNoDone => 'Signed out';

  @override
  String get redesignTodayNoMember =>
      'You are not listed as a member of this group.';

  @override
  String get redesignTodayNoSignOut =>
      'Signing out is not offered for this event.';

  @override
  String get redesignTodayNoUpcoming => 'There are no upcoming events.';

  @override
  String get redesignTodayNotPart => 'You are not part of this event.';

  @override
  String get redesignTodayNothingElse => 'Nothing else is planned yet.';

  @override
  String get redesignTodayNotifications => 'Notifications';

  @override
  String redesignTodayNotificationsUnread(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notifications, $count unread',
      one: 'Notifications, $count unread',
    );
    return '$_temp0';
  }

  @override
  String redesignTodayOpenCount(Object count) {
    return '$count open';
  }

  @override
  String get redesignTodayOtherReason => 'Other reason …';

  @override
  String redesignTodayPending(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new registrations',
      one: '$count new registration',
    );
    return '$_temp0';
  }

  @override
  String get redesignTodayPendingHint => 'Review and approve';

  @override
  String redesignTodayPrepDue(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count preparation tasks due',
      one: '1 preparation task due',
    );
    return '$_temp0';
  }

  @override
  String get redesignTodayQuestion => 'Are you coming?';

  @override
  String redesignTodayReasonIs(Object reason) {
    return 'Reason: $reason';
  }

  @override
  String get redesignTodayReasons => 'Reasons';

  @override
  String get redesignTodayRecord => 'Take attendance';

  @override
  String get redesignTodayRunning => 'now';

  @override
  String redesignTodaySignouts(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sign-outs for the next event',
      one: '$count sign-out for the next event',
    );
    return '$_temp0';
  }

  @override
  String get redesignTodaySignoutsHint => 'See reasons';

  @override
  String get redesignTodayThisWeek => 'This week';

  @override
  String get redesignTodayTodo => 'To do';

  @override
  String get redesignTodayTodoCheck => 'Check off';

  @override
  String redesignTodayTodoChecked(Object task) {
    return 'Checked off: $task';
  }

  @override
  String get redesignTodayTodoNone => 'Nothing to do.';

  @override
  String redesignTodayTodoPrep(Object event) {
    return 'Preparation · $event';
  }

  @override
  String get redesignTodayTodoRecord => 'Record';

  @override
  String redesignTodayTodoRemind(num count, Object event) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count without answer · $event',
      one: '1 without answer · $event',
    );
    return '$_temp0';
  }

  @override
  String get redesignTodayTodoUndo => 'Undo';

  @override
  String redesignTodayUnrecorded(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events not recorded yet',
      one: '1 event not recorded yet',
    );
    return '$_temp0';
  }

  @override
  String get redesignTodayUpNext => 'Up next';

  @override
  String get redesignTodayUpcoming => 'Upcoming events';

  @override
  String get redesignTodayViewerHint =>
      'As an observer you see the overview. Leaders open single events.';

  @override
  String get redesignTodayWhyNot => 'Why can\'t you make it?';

  @override
  String get redesignTodayYes => 'I\'m coming';

  @override
  String get redesignTodayYesAfterAll => 'Coming after all';

  @override
  String get redesignTodayYouAreIn => 'You\'re coming';

  @override
  String get redesignTodayYouAreOut => 'You signed out';

  @override
  String get redesignTodayYourAnswer => 'Your answer';

  @override
  String get redesignTypeAll => 'all';

  @override
  String get redesignTypeAttendance => 'Attendance';

  @override
  String get redesignTypeDays => 'Days';

  @override
  String get redesignTypeDefault => 'Default';

  @override
  String get redesignTypeDelete => 'Delete event type';

  @override
  String get redesignTypeFeatures => 'Features';

  @override
  String get redesignTypeInList => 'In the list';

  @override
  String get redesignTypeInvalid =>
      'Not saved yet: a name and at least two statuses are needed';

  @override
  String get redesignTypeLocation => 'Location and navigation';

  @override
  String get redesignTypeOff => 'off';

  @override
  String get redesignTypeOn => 'on';

  @override
  String redesignTypeRemindersActive(Object count) {
    return '$count active';
  }

  @override
  String get redesignTypeStatuses => 'Possible statuses';

  @override
  String get redesignTypeTime => 'Time';

  @override
  String get redesignTypeTimeHint => 'Suggestion, can be changed per event';

  @override
  String redesignTypeUsage(Object count) {
    return 'Used in $count events. Changes apply to them too.';
  }

  @override
  String get redesignTypeWhoBelongs => 'Who belongs';

  @override
  String get redesignTypesListAdd => 'Add attendance type';

  @override
  String redesignTypesListAllDayDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All day · $count days',
      one: 'All day',
    );
    return '$_temp0';
  }

  @override
  String redesignTypesListDefaultStatus(Object status) {
    return 'Default: $status';
  }

  @override
  String get redesignTypesListEmpty => 'No attendance types yet.';

  @override
  String get redesignTypesListHidden => 'Hidden';

  @override
  String get redesignTypesListIntro =>
      'Attendance types set the name, time, default status and other defaults of new events.';

  @override
  String get redesignUnavailabilityAdd => 'Add rule';

  @override
  String get redesignUnavailabilityAll => 'All';

  @override
  String get redesignUnavailabilityDelete => 'Delete rule';

  @override
  String redesignUnavailabilityIntro(Object name) {
    return '$name will not be suggested for duties on these days and is signed out of new events automatically.';
  }

  @override
  String get redesignUnavailabilityIntroSelf =>
      'You will not be suggested for duties on these days and are signed out of new events automatically.';

  @override
  String get redesignUnavailabilityOptional => 'Optional';

  @override
  String get redesignUnavailabilityPickDate => 'Choose date …';

  @override
  String get redesignUnavailabilityReason => 'Reason';

  @override
  String redesignUnavailabilityRule(Object number) {
    return 'Rule $number';
  }

  @override
  String get redesignUnavailabilityTermine => 'Events';

  @override
  String get redesignUnavailabilityTitle => 'Not available';

  @override
  String get redesignUnavailabilityUnlimited => 'Unlimited';

  @override
  String get redesignUnavailabilityUntil => 'Valid until';

  @override
  String get redesignUnavailabilityWeekdays => 'Weekdays';

  @override
  String get redesignViewersListAccounts =>
      'Other accounts with observer access';

  @override
  String get redesignViewersListAdd => 'Invite observer';

  @override
  String get redesignViewersListEmpty => 'No observers invited yet.';

  @override
  String get redesignViewersListIntro =>
      'Observers can only view attendance and personal data.';

  @override
  String get redesignViewersListRemove => 'Remove observer';

  @override
  String get redesignVoiceCallAction => 'Call';

  @override
  String get redesignVoiceCopied => 'Copied';

  @override
  String get redesignVoiceMailAction => 'Send e-mail';

  @override
  String get redesignVoiceMailAll => 'Message all';

  @override
  String get redesignVoiceTapHint =>
      'Tap a member for contact details and absences.';

  @override
  String get redesignWorkAbout => 'About this work';

  @override
  String get redesignWorkAdd => 'Add';

  @override
  String get redesignWorkAddDrop => 'On a computer: just drag files here';

  @override
  String get redesignWorkAddHint =>
      'Choose parts, score, recording or lyrics. The part is detected from the file name, for unclear names from page 1.';

  @override
  String get redesignWorkAddPick => 'Choose files';

  @override
  String get redesignWorkAddTitle => 'Add sheet music';

  @override
  String get redesignWorkAllFiles => 'All files';

  @override
  String get redesignWorkAllParts => 'All parts';

  @override
  String get redesignWorkCopiedFrom => 'Copied from';

  @override
  String get redesignWorkCopy => 'Copy to another group';

  @override
  String get redesignWorkCopyHint =>
      'To groups of your organisation that you lead';

  @override
  String get redesignWorkCreateCategory => 'Category';

  @override
  String redesignWorkCreateCategoryHint(Object name) {
    return 'Preselected because the list is filtered to “$name”.';
  }

  @override
  String get redesignWorkCreateCreate => 'Create';

  @override
  String get redesignWorkCreateCreateAndAdd => 'Create and add sheet music';

  @override
  String redesignWorkCreateInstrumentationHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra':
          'The app knows which instruments play from the sheet music you upload next.',
      'choir':
          'The app knows which voices sing from the sheet music you upload next.',
      'other':
          'The app knows which subgroups take part from the sheet music you upload next.',
    });
    return '$_temp0';
  }

  @override
  String get redesignWorkCreateLater =>
      'Link, difficulty and custom fields later in “Edit”.';

  @override
  String redesignWorkCreateNextNumber(Object number) {
    return '$number is the next free number.';
  }

  @override
  String get redesignWorkCreateNoNumber =>
      'Without a number, the piece is listed at the end, e.g. for project songs.';

  @override
  String get redesignWorkCreatePrefixHint =>
      'Prefix only if needed, e.g. C for Christmas → C1.';

  @override
  String get redesignWorkCreateTitle => 'New work';

  @override
  String get redesignWorkDifficulty => 'Difficulty';

  @override
  String get redesignWorkEdit => 'Edit';

  @override
  String get redesignWorkEditCategories => 'Categories';

  @override
  String get redesignWorkEditDelete => 'Delete work';

  @override
  String get redesignWorkEditDifficulty => 'Difficulty';

  @override
  String get redesignWorkEditDifficultyNone => 'Open';

  @override
  String get redesignWorkEditEasy => 'Easy';

  @override
  String get redesignWorkEditFields => 'Custom fields';

  @override
  String get redesignWorkEditHard => 'Hard';

  @override
  String get redesignWorkEditHint =>
      'Changes are saved right away. Sheet music and files are managed on the work page.';

  @override
  String get redesignWorkEditInstrumentation => 'Instrumentation';

  @override
  String redesignWorkEditInstrumentationHint(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra':
          'Which instruments play follows from the uploaded sheet music. If a part is missing, upload it on the work page.',
      'choir':
          'Which voices sing follows from the uploaded sheet music. If one is missing, upload it on the work page.',
      'other':
          'Which subgroups take part follows from the uploaded sheet music. If one is missing, upload it on the work page.',
    });
    return '$_temp0';
  }

  @override
  String get redesignWorkEditLink => 'Link';

  @override
  String get redesignWorkEditLinkHint => 'Video, recording or publisher';

  @override
  String get redesignWorkEditManageCategories => 'Manage categories';

  @override
  String get redesignWorkEditMedium => 'Medium';

  @override
  String get redesignWorkEditName => 'Title';

  @override
  String get redesignWorkEditNameEmpty =>
      'A work without a title is not saved.';

  @override
  String get redesignWorkEditNoCategories => 'No categories yet.';

  @override
  String get redesignWorkEditNotAllowed => 'Only leaders can edit works.';

  @override
  String get redesignWorkEditNumber => 'Number';

  @override
  String get redesignWorkEditNumberLocked =>
      'The work list could not be loaded, so the number cannot be checked.';

  @override
  String redesignWorkEditNumberTaken(Object number, Object name) {
    return 'No. $number already belongs to “$name”. The number is not saved like this.';
  }

  @override
  String get redesignWorkEditPlanMinutes => 'Length in the schedule';

  @override
  String redesignWorkEditPlanMinutesHint(Object minutes) {
    return 'The work enters the schedule of an event with this length. Empty: $minutes minutes.';
  }

  @override
  String get redesignWorkEditPlanMinutesLabel => 'Minutes';

  @override
  String get redesignWorkEditPrefix => 'Prefix';

  @override
  String get redesignWorkEditPrefixHint => 'e.g. C';

  @override
  String get redesignWorkEditTitle => 'Edit work';

  @override
  String redesignWorkFileCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String get redesignWorkFileDelete => 'Delete';

  @override
  String get redesignWorkFileDownload => 'Download';

  @override
  String redesignWorkFileMore(Object name) {
    return 'More for $name';
  }

  @override
  String get redesignWorkFilePart => 'Change part';

  @override
  String get redesignWorkFilePrint => 'Print';

  @override
  String get redesignWorkFileRename => 'Rename';

  @override
  String get redesignWorkFileSaveToDownloadsFailed =>
      'The file could not be saved to Downloads.';

  @override
  String get redesignWorkFileSavedToDownloads => 'Saved to Downloads';

  @override
  String get redesignWorkFileShare => 'Share';

  @override
  String get redesignWorkFileShowInFolder => 'Show in folder';

  @override
  String get redesignWorkFileShowInFolderFailed =>
      'The folder could not be opened.';

  @override
  String get redesignWorkFileTelegram => 'Send to me via Telegram';

  @override
  String get redesignWorkFileTypeBlocked =>
      'For security reasons, the app does not save this type of file to Downloads.';

  @override
  String get redesignWorkFiles => 'Sheet music & files';

  @override
  String get redesignWorkForConductors => 'For conductors';

  @override
  String get redesignWorkGroupAudio => 'Audio files';

  @override
  String get redesignWorkGroupOther => 'Other files';

  @override
  String get redesignWorkGroupPdf => 'PDF files';

  @override
  String get redesignWorkHistory => 'History';

  @override
  String get redesignWorkHistoryAdd => 'Add a date';

  @override
  String redesignWorkHistoryCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String get redesignWorkInstrumentation => 'Instrumentation';

  @override
  String redesignWorkInstrumentationHint(Object names) {
    return 'from the sheet music: $names';
  }

  @override
  String get redesignWorkLastPlayed => 'Last played';

  @override
  String get redesignWorkLastSung => 'Last sung';

  @override
  String get redesignWorkLink => 'Link';

  @override
  String get redesignWorkLyrics => 'Lyrics';

  @override
  String redesignWorkMissingMany(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parts are still missing',
      one: '1 part is still missing',
    );
    return '$_temp0';
  }

  @override
  String redesignWorkMissingOne(Object name) {
    return '$name is still missing';
  }

  @override
  String redesignWorkMissingOneHint(Object name) {
    return 'Someone in the group plays $name, but there is no sheet music yet.';
  }

  @override
  String redesignWorkMissingPillMany(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count missing',
      one: '1 missing',
    );
    return '$_temp0';
  }

  @override
  String redesignWorkMissingPillOne(Object name) {
    return '$name missing';
  }

  @override
  String get redesignWorkMore => 'More about this work';

  @override
  String get redesignWorkNever => 'Never';

  @override
  String get redesignWorkNext => 'Up next';

  @override
  String get redesignWorkNoFiles => 'There are no files for this work yet.';

  @override
  String get redesignWorkNoFilesYet =>
      'There is no sheet music for this work yet.';

  @override
  String redesignWorkNoNotesFor(Object names) {
    return 'No sheet music: $names';
  }

  @override
  String redesignWorkNoNotesForMore(Object names, Object more) {
    return 'No sheet music: $names +$more';
  }

  @override
  String get redesignWorkNoPart => 'There is no sheet music for your part yet.';

  @override
  String get redesignWorkNormalSpeed => 'Play at normal speed';

  @override
  String get redesignWorkNotFound => 'This work no longer exists here.';

  @override
  String redesignWorkNumber(Object number) {
    return 'No. $number';
  }

  @override
  String get redesignWorkOpen => 'Open';

  @override
  String get redesignWorkPartOwn => 'your part';

  @override
  String get redesignWorkPause => 'Pause';

  @override
  String redesignWorkPausedAt(Object position, Object duration) {
    return 'Paused · $position of $duration';
  }

  @override
  String get redesignWorkPlanned => 'Planned';

  @override
  String get redesignWorkPlay => 'Play';

  @override
  String redesignWorkPlayingAt(Object position, Object duration) {
    return 'Playing · $position of $duration';
  }

  @override
  String redesignWorkPractice(Object name) {
    return 'Practice recording · $name';
  }

  @override
  String get redesignWorkPublicInvalidHint =>
      'The address is wrong, sharing is switched off or the work no longer exists. Please ask for a new link.';

  @override
  String get redesignWorkRecording => 'Recording';

  @override
  String redesignWorkRecordingFrom(Object date) {
    return 'Recording from $date';
  }

  @override
  String redesignWorkRemovedAtDeleted(Object when, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return 'Deleted on $when · $_temp0';
  }

  @override
  String redesignWorkRemovedAtReplaced(Object when, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return 'Replaced on $when · $_temp0';
  }

  @override
  String redesignWorkRemovedAtSibelius(Object when, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return 'Replaced from Sibelius on $when · $_temp0';
  }

  @override
  String redesignWorkRemovedDeleted(Object when) {
    return 'deleted · $when';
  }

  @override
  String redesignWorkRemovedReplaced(Object when) {
    return 'replaced · $when';
  }

  @override
  String get redesignWorkRemovedRestore => 'Restore';

  @override
  String redesignWorkRemovedSibelius(Object when) {
    return 'replaced from Sibelius · $when';
  }

  @override
  String redesignWorkRemovedToday(Object time) {
    return 'today, $time';
  }

  @override
  String get redesignWorkRemovedView => 'View';

  @override
  String redesignWorkRemovedYesterday(Object time) {
    return 'yesterday, $time';
  }

  @override
  String get redesignWorkRestore => 'Restore files';

  @override
  String redesignWorkRestoreGone(Object name) {
    return '“$name” can no longer be restored.';
  }

  @override
  String redesignWorkRestoreHint(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count replaced or deleted',
      one: '1 replaced or deleted',
    );
    return '$_temp0';
  }

  @override
  String get redesignWorkRestoreIntro =>
      'They stay here for 30 days, then they are gone for good.';

  @override
  String get redesignWorkRestoreTitle => 'Replaced or deleted';

  @override
  String redesignWorkRestored(Object name) {
    return '“$name” restored';
  }

  @override
  String get redesignWorkScore => 'Score';

  @override
  String get redesignWorkShare => 'Share';

  @override
  String redesignWorkShareFile(Object name) {
    return 'Share $name';
  }

  @override
  String get redesignWorkShareLink => 'Share link to this work';

  @override
  String get redesignWorkShareLinkHint => 'Public page, no sign-in needed';

  @override
  String get redesignWorkSlower => 'Play slower';

  @override
  String get redesignWorkUpload => 'Upload';

  @override
  String get redesignWorkWithChoir => 'With choir';

  @override
  String get redesignWorkWithOrchestra => 'With orchestra';

  @override
  String get redesignWorkWithSolo => 'With solo vocals';

  @override
  String get redesignWorkYourPart => 'Your part';

  @override
  String get redesignWorkZip => 'Download all files';

  @override
  String redesignWorkZipHint(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0 as ZIP';
  }

  @override
  String redesignWorkZipLoading(Object done, Object total) {
    return 'Loading files … $done of $total';
  }

  @override
  String get redesignWorkZipPacking => 'Creating ZIP …';

  @override
  String get redesignWorksAdd => 'Add work';

  @override
  String get redesignWorksAddImport => 'Import work list';

  @override
  String get redesignWorksAddImportHint =>
      'Excel or CSV with number, title, category';

  @override
  String get redesignWorksAddNew => 'New work';

  @override
  String get redesignWorksAddNewHint =>
      'Title and number, then the sheet music';

  @override
  String get redesignWorksAddOrg => 'Take over from another group';

  @override
  String get redesignWorksAddOrgHint =>
      'Search and copy works of your organisation';

  @override
  String redesignWorksAll(Object count) {
    return 'All · $count';
  }

  @override
  String get redesignWorksAllEvents => 'All events';

  @override
  String get redesignWorksCurrent => 'Current';

  @override
  String get redesignWorksCurrentBack => 'Scroll back';

  @override
  String redesignWorksCurrentFor(Object when) {
    return 'For $when';
  }

  @override
  String get redesignWorksCurrentForward => 'Scroll forward';

  @override
  String redesignWorksCurrentLast(Object date) {
    return 'last $date';
  }

  @override
  String get redesignWorksCurrentNoPart => 'No part';

  @override
  String get redesignWorksCurrentNoScore => 'No score';

  @override
  String get redesignWorksEmpty => 'No works yet.';

  @override
  String redesignWorksEventWorks(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count works',
      one: '1 work',
    );
    return '$_temp0';
  }

  @override
  String get redesignWorksFilter => 'Filter';

  @override
  String get redesignWorksFilterReset => 'Reset';

  @override
  String get redesignWorksFilterTitle => 'Sort & filter';

  @override
  String get redesignWorksFolder => 'My parts';

  @override
  String get redesignWorksFolders => 'By part';

  @override
  String get redesignWorksFoldersMenu => 'Sheet music by part';

  @override
  String redesignWorksForGroup(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'orchestra': 'instrument',
      'choir': 'voice',
      'other': 'subgroup',
    });
    return 'For $_temp0';
  }

  @override
  String get redesignWorksForGroupAll => 'All';

  @override
  String redesignWorksLastOn(Object date) {
    return 'Last $date';
  }

  @override
  String get redesignWorksMissingNotes => 'Sheet music missing';

  @override
  String get redesignWorksMore => 'More';

  @override
  String get redesignWorksNeverPlayed => 'Never played';

  @override
  String get redesignWorksNeverSung => 'Never sung';

  @override
  String get redesignWorksNext => 'Coming up';

  @override
  String get redesignWorksNoFilesPill => 'no sheet music';

  @override
  String get redesignWorksNoMatch => 'No work matches the search.';

  @override
  String get redesignWorksOnly => 'Only show';

  @override
  String get redesignWorksOnlyMine => 'With my part';

  @override
  String get redesignWorksOnlyMissing => 'Sheet music missing';

  @override
  String get redesignWorksOnlyRecording => 'With recording';

  @override
  String get redesignWorksOnlySolo => 'With solo';

  @override
  String get redesignWorksOpenMine => 'Open my sheet music';

  @override
  String redesignWorksOpenMineHint(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parts as one PDF, also for printing',
      one: 'Your part as a PDF, also for printing',
    );
    return '$_temp0';
  }

  @override
  String get redesignWorksResetFilter => 'Reset filter';

  @override
  String get redesignWorksSearch => 'Title or number';

  @override
  String get redesignWorksSearchLabel => 'Search works';

  @override
  String redesignWorksShow(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count works',
      one: 'Show 1 work',
      zero: 'No work matches',
    );
    return '$_temp0';
  }

  @override
  String get redesignWorksSort => 'Sort';

  @override
  String get redesignWorksSortLastPlayed => 'Last played';

  @override
  String get redesignWorksSortLastSung => 'Last sung';

  @override
  String get redesignWorksSortLongestPlayed => 'Longest not played';

  @override
  String get redesignWorksSortLongestSung => 'Longest not sung';

  @override
  String get redesignWorksSortNumber => 'Number';

  @override
  String redesignWorksSortRemove(Object name) {
    return 'Remove sorting “$name”';
  }

  @override
  String get redesignWorksSortTitle => 'Title';

  @override
  String get redesignWorksStatusNoFiles => 'no sheet music yet';

  @override
  String redesignWorksStatusNoPart(Object name) {
    return 'no sheet music for $name';
  }

  @override
  String get redesignWorksStatusPart => 'Your part';

  @override
  String get redesignWorksStatusRecording => 'Recording';

  @override
  String get registerCreate => 'Create instance now';

  @override
  String registerCreateFailed(Object error) {
    return 'Could not create the instance: $error';
  }

  @override
  String get registerCreating => 'Creating instance...';

  @override
  String get registerDeleteAccount => 'Delete account';

  @override
  String get registerDeleteConfirm => 'Delete permanently';

  @override
  String get registerDeleteDone => 'Your account has been deleted.';

  @override
  String registerDeleteFailed(Object error) {
    return 'Could not delete: $error';
  }

  @override
  String get registerDeleteHeader => 'Really delete account?';

  @override
  String get registerDeleteMessage =>
      'Your account will be removed permanently. This action cannot be undone.';

  @override
  String get registerDeleteRunning => 'Deleting account...';

  @override
  String get registerFillAll => 'Please fill in all fields to continue.';

  @override
  String get registerFillAllToast => 'Please fill in all fields.';

  @override
  String get registerFlutterMainGroupInfo => 'What is the main group?';

  @override
  String get registerFullName => 'Full name';

  @override
  String get registerFullNameHelper => 'The name is shown in the app';

  @override
  String get registerGroupType => 'Group type';

  @override
  String get registerGroupTypeQuestion => 'What describes your group best?';

  @override
  String get registerHelpChoir =>
      'Optimised for choirs with voice sections (soprano, alto, tenor, bass).';

  @override
  String get registerHelpGeneral => 'Ideal for clubs, teams or other groups.';

  @override
  String get registerHelpOrchestra =>
      'Optimised for orchestras/music groups with instrument sections.';

  @override
  String get registerIntroHtml =>
      'An <strong>instance</strong> is your own space for your orchestra, choir or group. This is where you manage members, events and attendance.';

  @override
  String get registerJoinHeading => 'Do you want to join an existing instance?';

  @override
  String get registerJoinText =>
      'Ask the person in charge to invite you by email. You only need a new instance if you want to be an administrator yourself.';

  @override
  String get registerLogout => 'Sign out';

  @override
  String get registerMainGroupHelper => 'e.g. leadership, conductors, board';

  @override
  String get registerMainGroupInfoHtml =>
      '<h3>What is the main group?</h3><p>The main group is a special group for people in a leading role (e.g. conductors, choir directors, board).</p><p><strong>Special features:</strong></p><ul><li>Cannot be deleted</li><li>Members automatically get extended rights</li><li>Ideal for people who manage the instance</li></ul><p><em>You can add more groups (e.g. soprano, violins) later.</em></p>';

  @override
  String get registerMainGroupName => 'Name of the main group';

  @override
  String get registerMissingMainGroup => 'Main group name is missing';

  @override
  String get registerMissingName => 'Instance name is missing';

  @override
  String get registerMissingShortName => 'Instance abbreviation is missing';

  @override
  String get registerModalAcceptPrivacy => 'Accept privacy policy';

  @override
  String get registerModalAcceptPrivacyToast =>
      'Please accept the privacy policy';

  @override
  String get registerModalConfirm => 'Confirm';

  @override
  String get registerModalConfirmPassword => 'Confirm password';

  @override
  String get registerModalConfirmPasswordPlaceholder => 'Enter password again';

  @override
  String get registerModalEmailPlaceholder => 'you@example.com';

  @override
  String get registerModalFailed => 'Sign-up failed';

  @override
  String get registerModalHintOtp =>
      'After signing up we will send you a 6-digit code by email. Enter it here to activate your account.';

  @override
  String get registerModalHintPassword =>
      'After signing up we will send you a confirmation email. Please click the link in it to activate your account.';

  @override
  String get registerModalIntro =>
      'Create an account to manage your attendance or to set up a new instance for your group, choir or orchestra.';

  @override
  String get registerModalInvalidEmail => 'Invalid email address';

  @override
  String get registerModalPasswordMismatch => 'Passwords do not match';

  @override
  String get registerModalPasswordPlaceholder => 'At least 6 characters';

  @override
  String get registerModalPasswordTooShort =>
      'Password must be at least 6 characters long';

  @override
  String get registerModalPrivacyAfter => '.';

  @override
  String get registerModalPrivacyBefore =>
      'I accept the terms of use and have read the';

  @override
  String get registerModalPrivacyLink => 'privacy policy';

  @override
  String get registerModalRunning => 'Signing up...';

  @override
  String get registerModalSubmitting => 'Signing up...';

  @override
  String get registerModalTitle => 'Sign up';

  @override
  String get registerModalWelcome => 'Welcome to Attendix!';

  @override
  String get registerPlaceholderChoirMain => 'e.g. Choir leadership';

  @override
  String get registerPlaceholderChoirName => 'e.g. Harmony Gospel Choir';

  @override
  String get registerPlaceholderChoirShort => 'e.g. HGC';

  @override
  String get registerPlaceholderGeneralMain => 'e.g. Board';

  @override
  String get registerPlaceholderGeneralName => 'e.g. Springfield Sports Club';

  @override
  String get registerPlaceholderGeneralShort => 'e.g. SSC';

  @override
  String get registerPlaceholderOrchestraMain => 'e.g. Conductors';

  @override
  String get registerPlaceholderOrchestraName =>
      'e.g. Springfield City Orchestra';

  @override
  String get registerPlaceholderOrchestraShort => 'e.g. SCO';

  @override
  String get registerShortName => 'Instance abbreviation';

  @override
  String get registerShortNameHelper => 'Used where space is limited';

  @override
  String get registerStep1 => 'Choose the type of group';

  @override
  String get registerStep2 => 'Name of your instance';

  @override
  String get registerStep3 => 'Set the main group';

  @override
  String get registerSummary => 'Summary';

  @override
  String registerSummaryMainGroup(Object name) {
    return 'Main group: $name';
  }

  @override
  String registerSummaryType(Object type) {
    return 'Type: $type';
  }

  @override
  String get registerTitle => 'Create new instance';

  @override
  String get registerTypeChoir => 'Choir';

  @override
  String get registerTypeChoirOption => 'Choir / vocal group';

  @override
  String get registerTypeGeneral => 'General group';

  @override
  String get registerTypeOrchestra => 'Orchestra';

  @override
  String get registerTypeOrchestraOption => 'Orchestra / music group';

  @override
  String get registerWelcome => 'Welcome!';

  @override
  String get rolePermAbsencesHelper =>
      'If enabled, people with this role can enter planned absences for themselves.';

  @override
  String get rolePermAllGroups => 'Manage all groups';

  @override
  String get rolePermAllGroupsHelper =>
      'If disabled, people with this role can only manage attendance of their assigned group.';

  @override
  String get rolePermAllowPause => 'Allow pausing oneself';

  @override
  String get rolePermChecklistHelper =>
      'If enabled, people with this role can see the checklist in the attendance view.';

  @override
  String get rolePermCreateAttendance => 'Create attendance';

  @override
  String get rolePermCreateHelper =>
      'If disabled, people with this role cannot create new attendance records.';

  @override
  String get rolePermDiscard => 'Discard';

  @override
  String get rolePermEnterAbsences => 'Enter planned absences';

  @override
  String get rolePermFiles => 'File storage';

  @override
  String get rolePermFilesForAll => 'File storage for all members';

  @override
  String get rolePermFilesHelper =>
      'Admins, responsibles and helpers always see the file storage. If enabled, all other members except applicants can read it too. Uploading stays reserved for admins and responsibles.';

  @override
  String rolePermFlutterLoadFailed(Object error) {
    return 'Error loading role permissions\n$error';
  }

  @override
  String get rolePermNotesHelper =>
      'If enabled, people with this role can see the members\' notes in the attendance view.';

  @override
  String get rolePermPauseHelper =>
      'If enabled, members can pause and reactivate themselves.';

  @override
  String get rolePermSaveFailed => 'Error saving the role permissions';

  @override
  String get rolePermSaved => 'Role permissions saved';

  @override
  String get rolePermSeeChecklist => 'See checklist';

  @override
  String get rolePermSeeNotes => 'See member notes';

  @override
  String get rolePermTitle => 'Roles & permissions';

  @override
  String get rolePermUnsaved => 'Unsaved changes';

  @override
  String get rolePermUnsavedMessage =>
      'You have unsaved changes. Do you want to save them before leaving the page?';

  @override
  String get rolesAdministrator => 'Administrator';

  @override
  String get rolesApplicant => 'Applicant';

  @override
  String get rolesHelper => 'Helper';

  @override
  String get rolesMember => 'Member';

  @override
  String get rolesParent => 'Parent';

  @override
  String get rolesParents => 'Parents';

  @override
  String get rolesResponsible => 'Responsible';

  @override
  String get rolesViewer => 'Observer';

  @override
  String get rolesVoiceLeader => 'Section leader';

  @override
  String get rolesVoiceLeaderHelper => 'Section leader helper';

  @override
  String get selfServiceAllEvents => 'All events';

  @override
  String get selfServiceAllKidsSignInOut => 'Sign all children in or out';

  @override
  String get selfServiceAttachment => 'Attachment';

  @override
  String get selfServiceByInstance => 'By instance';

  @override
  String get selfServiceChronological => 'Chronological';

  @override
  String selfServiceDeadline(Object date) {
    return 'Sign-up deadline: $date';
  }

  @override
  String get selfServiceFlutterChild => 'Child';

  @override
  String get selfServiceFlutterNoKids => 'No children found';

  @override
  String get selfServiceFlutterNoKidsHint =>
      'No children are linked to your\nparent account.';

  @override
  String get selfServiceFlutterNoValidEntries => 'No valid entries found';

  @override
  String selfServiceFlutterSignInUntil(Object date) {
    return 'Sign in until $date';
  }

  @override
  String selfServiceFlutterSwitchFailed(Object error) {
    return 'Error while switching: $error';
  }

  @override
  String get selfServiceLoadingEvents => 'Loading events...';

  @override
  String get selfServiceNoEvents => 'No events found';

  @override
  String get selfServiceNoUpcoming => 'No upcoming events';

  @override
  String get selfServiceParentsThanksLate =>
      'Thank you for letting us know, and God bless!';

  @override
  String get selfServiceParentsThanksSignout =>
      'Thank you for letting us know in time, and God bless!';

  @override
  String get selfServiceShalom => 'Shalom!';

  @override
  String get selfServiceShowCurrentSongs => 'Show current pieces';

  @override
  String get selfServiceThanksForSignIn => 'Thanks for signing up 🙂';

  @override
  String selfServiceYouManageKids(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count children',
      one: '$count child',
    );
    return 'You manage $_temp0:';
  }

  @override
  String get settingsAccountsCreated => 'The accounts were created';

  @override
  String get settingsAdHocPlanning => 'Ad-hoc run sheet';

  @override
  String get settingsAddAdmin => 'Add admin';

  @override
  String get settingsAddParent => 'Add parent';

  @override
  String get settingsAddViewer => 'Add observer';

  @override
  String get settingsAdminAdded => 'The admin was added.';

  @override
  String get settingsAdminRemoved => 'The admin was removed.';

  @override
  String get settingsAdmins => 'Administrators';

  @override
  String get settingsAdminsHint =>
      'Administrators have all rights in the instance and can also delete it.';

  @override
  String get settingsAnalyticsData => 'Analytics & data';

  @override
  String get settingsAnnouncements => 'Announcements';

  @override
  String get settingsAnonymous => 'Anonymous';

  @override
  String get settingsAppStore => 'Download on the App Store';

  @override
  String get settingsArchive => 'Archive';

  @override
  String get settingsAsApp => '📱 Attendix as an app';

  @override
  String get settingsAsAppText =>
      'Attendix is now available as a native app with push notifications and faster access.';

  @override
  String settingsCalendarMessage(Object link) {
    return 'Copy the following link into your calendar app to subscribe to the events:\n\n$link';
  }

  @override
  String get settingsCannotDeleteTenant => 'You cannot delete this instance.';

  @override
  String get settingsCannotRemoveSelf => 'You cannot remove yourself.';

  @override
  String get settingsCertificates => 'Generate certificates';

  @override
  String get settingsCertificatesFailed => 'Error creating the certificates.';

  @override
  String get settingsCertificatesFor =>
      'For which groups should certificates be created?';

  @override
  String get settingsChange => 'Change';

  @override
  String get settingsChangePassword => 'Change password';

  @override
  String get settingsCommunication => 'Communication';

  @override
  String get settingsConfigureDashboard => 'Configure dashboard';

  @override
  String get settingsContactOnly =>
      'Only used to contact you if we have questions';

  @override
  String get settingsContactTelegram => 'Contact via Telegram';

  @override
  String get settingsContinue => 'Continue';

  @override
  String get settingsCopyLink => 'Copy link';

  @override
  String get settingsCreateAccounts => 'Create accounts';

  @override
  String settingsCreateAccountsFailed(Object error) {
    return 'Error creating the accounts: $error';
  }

  @override
  String settingsCreateAccountsMessage(Object names) {
    return 'The following accounts will be created: $names';
  }

  @override
  String get settingsCreateMissing => 'Create missing accounts';

  @override
  String get settingsCreatingCertificates => 'Creating certificates...';

  @override
  String get settingsCurrent => 'Current';

  @override
  String get settingsDeleteAccount => 'Delete account';

  @override
  String get settingsDeleteTenant => 'Delete instance?';

  @override
  String settingsDeleteTenantMessage(Object name) {
    return 'Do you really want to delete the instance “$name”? This cannot be undone! If you really want to delete it, enter the name of the instance:';
  }

  @override
  String get settingsEmailAddress => 'Email address';

  @override
  String get settingsEnableTenantSelect => 'Enable instance selection';

  @override
  String get settingsExport => 'Export';

  @override
  String get settingsExtraFields => 'Additional fields';

  @override
  String settingsFavoriteRemoved(Object name) {
    return 'The instance “$name” was removed from favourites.';
  }

  @override
  String settingsFavoriteSet(Object name) {
    return 'The instance “$name” was set as favourite.';
  }

  @override
  String get settingsFeedback => 'Feedback';

  @override
  String settingsFeedbackFailed(Object error) {
    return 'Error sending the feedback: $error';
  }

  @override
  String get settingsFeedbackPh => 'Enter your feedback...';

  @override
  String get settingsFeedbackSent => 'Your feedback was sent. Thank you!';

  @override
  String get settingsFileStorage => 'File storage';

  @override
  String get settingsFiles => 'Files';

  @override
  String get settingsFlutterAddFailed => 'Error while adding';

  @override
  String get settingsFlutterAdminAddedNotNotified =>
      'The admin was added but could not be notified.';

  @override
  String get settingsFlutterApplicantText =>
      'An administrator will review your registration.';

  @override
  String get settingsFlutterApplicantTitle => 'Membership under review';

  @override
  String get settingsFlutterArchiveHint => 'Archived members appear here';

  @override
  String get settingsFlutterBatchAllHaveAccount =>
      'All players with email already have an account.';

  @override
  String settingsFlutterBatchCreateButton(Object count) {
    return 'Create accounts for $count players';
  }

  @override
  String get settingsFlutterBatchEligible =>
      'Account can be created (with email)';

  @override
  String settingsFlutterBatchEligibleList(Object count) {
    return 'Players without account ($count)';
  }

  @override
  String settingsFlutterBatchFailed(Object count) {
    return '$count failed';
  }

  @override
  String get settingsFlutterBatchNoEmail => 'Without email (manual)';

  @override
  String settingsFlutterBatchProcessed(Object processed, Object total) {
    return '$processed / $total processed';
  }

  @override
  String settingsFlutterBatchSucceeded(Object count) {
    return '$count succeeded';
  }

  @override
  String get settingsFlutterBatchTitle => 'Create accounts';

  @override
  String get settingsFlutterBatchWithAccount => 'With account';

  @override
  String get settingsFlutterCalendarIntro =>
      'Copy the following link into your calendar app to subscribe to the events:';

  @override
  String get settingsFlutterChangeEmail => 'Change email';

  @override
  String settingsFlutterChangeEmailFailed(Object error) {
    return 'Error changing the email address: $error';
  }

  @override
  String get settingsFlutterConfirmEmailChange =>
      'Please confirm the change via the link in the email sent to your new address.';

  @override
  String get settingsFlutterCopyLinkFailed => 'Link could not be copied';

  @override
  String settingsFlutterCreateFailed(Object error) {
    return 'Error while creating: $error';
  }

  @override
  String settingsFlutterCurrentEmail(Object email) {
    return 'Current: $email';
  }

  @override
  String get settingsFlutterEmailRequired => 'Email is required';

  @override
  String settingsFlutterErrorDetail(Object error) {
    return 'Error: $error';
  }

  @override
  String get settingsFlutterFirstNameRequired => 'First name is required';

  @override
  String get settingsFlutterInvalidEmail =>
      'Please enter a valid email address.';

  @override
  String get settingsFlutterLastNameRequired => 'Last name is required';

  @override
  String settingsFlutterLoadFailed(Object error) {
    return 'Error while loading: $error';
  }

  @override
  String get settingsFlutterNewEmailPh => 'New email address...';

  @override
  String get settingsFlutterNoProfile => 'No profile found';

  @override
  String get settingsFlutterParentRemoved => 'Parent removed';

  @override
  String get settingsFlutterPendingApprove => 'Approve';

  @override
  String settingsFlutterPendingApproveMessage(Object name) {
    return 'Do you want to approve $name as a member?';
  }

  @override
  String get settingsFlutterPendingApproveTitle => 'Approve registration?';

  @override
  String settingsFlutterPendingApproved(Object name) {
    return '$name has been approved';
  }

  @override
  String settingsFlutterPendingDeclineMessage(Object name) {
    return 'Do you want to decline the registration of $name? The entry will be deleted.';
  }

  @override
  String get settingsFlutterPendingDeclineTitle => 'Decline registration?';

  @override
  String get settingsFlutterPendingDeclined => 'Registration declined';

  @override
  String get settingsFlutterPendingEmpty => 'No pending registrations';

  @override
  String get settingsFlutterPendingEmptyHint =>
      'New registrations appear here automatically';

  @override
  String get settingsFlutterPendingInvalidId => 'Invalid player ID';

  @override
  String get settingsFlutterPwaAndroidStep1 => 'Tap the menu (⋮)';

  @override
  String get settingsFlutterPwaAndroidStep2 =>
      '\"Install app\" or \"Add to Home screen\"';

  @override
  String get settingsFlutterPwaIosStep1 => 'Tap the share icon';

  @override
  String get settingsFlutterPwaIosStep2 => '\"Add to Home Screen\"';

  @override
  String get settingsFlutterPwaIosStep3 => '\"Add\"';

  @override
  String get settingsFlutterPwaText =>
      'For a better experience you can install this app:';

  @override
  String get settingsFlutterPwaTitle => 'Install app';

  @override
  String settingsFlutterReactivateMessage(Object name) {
    return 'Do you want to reactivate $name?';
  }

  @override
  String settingsFlutterReactivated(Object name) {
    return '$name has been reactivated';
  }

  @override
  String get settingsFlutterSameEmail => 'That is already your email address.';

  @override
  String get settingsFlutterUserMgmtAdd => 'Add user';

  @override
  String get settingsFlutterUserMgmtAddFailed => 'Error adding the user';

  @override
  String get settingsFlutterUserMgmtAdded => 'User added';

  @override
  String get settingsFlutterUserMgmtEmailPh => 'email@example.com';

  @override
  String get settingsFlutterUserMgmtLastAdmin =>
      'The last administrator cannot be demoted. Please add another admin first.';

  @override
  String get settingsFlutterUserMgmtNoAdmins => 'No administrators';

  @override
  String get settingsFlutterUserMgmtNoAdminsHint =>
      'Add admins using the + button';

  @override
  String get settingsFlutterUserMgmtNoParents => 'No parents';

  @override
  String get settingsFlutterUserMgmtNoParentsHint =>
      'Parents can sign their children in and out';

  @override
  String get settingsFlutterUserMgmtNoRole => 'No role';

  @override
  String get settingsFlutterUserMgmtNoUsers => 'No users available';

  @override
  String get settingsFlutterUserMgmtNoViewers => 'No observers';

  @override
  String get settingsFlutterUserMgmtNoViewersHint =>
      'Observers can view attendance but not edit it';

  @override
  String get settingsFlutterUserMgmtPlayers => 'Players';

  @override
  String get settingsFlutterUserMgmtResponsibles => 'Responsible persons';

  @override
  String get settingsFlutterUserMgmtRoleChangeFailed =>
      'Error changing the role';

  @override
  String settingsFlutterUserMgmtRoleChanged(Object role) {
    return 'Role changed to $role';
  }

  @override
  String get settingsFlutterUserMgmtSelfDemoteConfirm => 'Yes, change role';

  @override
  String get settingsFlutterUserMgmtSelfDemoteMessage =>
      'You are about to remove your own admin role. You will lose access to user management. Do you want to continue?';

  @override
  String get settingsFlutterUserMgmtSelfDemoteTitle => 'Change your own role?';

  @override
  String get settingsFlutterUserMgmtTabAdmins => 'Admins';

  @override
  String get settingsFlutterUserMgmtTabAll => 'All users';

  @override
  String get settingsFlutterUserMgmtTitle => 'User management';

  @override
  String get settingsFlutterUsers => 'Users';

  @override
  String get settingsFlutterViewerRemoved => 'Observer removed';

  @override
  String get settingsGenerate => 'Generate';

  @override
  String get settingsGiveFeedback => 'Give feedback';

  @override
  String get settingsGooglePlay => 'Get it on Google Play';

  @override
  String get settingsGroups => 'Groups';

  @override
  String get settingsHelp => 'Help';

  @override
  String get settingsHelpFeedback => 'Help & feedback';

  @override
  String get settingsHelpQuestion => 'Help/question';

  @override
  String get settingsHideCancelled => 'Hide cancelled events';

  @override
  String get settingsImageTooBig => 'The image may be at most 2 MB.';

  @override
  String get settingsInstallUpdate => 'Install update';

  @override
  String get settingsInvite => 'Invite';

  @override
  String get settingsLanguageHint =>
      'Applies to the app and to push messages, Telegram and emails sent to you.';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String settingsLeftOn(Object date) {
    return 'Left: $date';
  }

  @override
  String get settingsLinkCopied => 'The link was copied to the clipboard';

  @override
  String get settingsLogout => 'Log out';

  @override
  String get settingsMessagesHint =>
      'Send messages and follow up automatically';

  @override
  String get settingsMobile => 'Mobile number';

  @override
  String get settingsMyData => 'My details';

  @override
  String get settingsMyVoice => 'My section';

  @override
  String get settingsNew => 'NEW';

  @override
  String get settingsNewPasswordPh => 'Enter new password...';

  @override
  String get settingsNoArchived => 'No archived people';

  @override
  String get settingsNoChurch => 'No church found.';

  @override
  String get settingsNoPersonsInGroups =>
      'No people found in the selected groups.';

  @override
  String get settingsNotLinked => 'Not linked';

  @override
  String get settingsNotListed => 'Not listed';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsOpenGuide => 'Open guide';

  @override
  String get settingsOr => 'or';

  @override
  String get settingsOrganisation => 'Organisation';

  @override
  String get settingsParents => 'Parents';

  @override
  String get settingsParentsHint =>
      'Parents can see their children\'s attendance and manage absences.';

  @override
  String get settingsPassPhoto => 'Photo';

  @override
  String get settingsPasswordChanged => 'The password was changed';

  @override
  String get settingsPasswordFailed =>
      'Error changing your password. Please try again later.';

  @override
  String get settingsPasswordTooShort =>
      'The password must be at least 6 characters long.';

  @override
  String get settingsPasswordsMismatch => 'The passwords do not match.';

  @override
  String settingsPendingCount(Object count) {
    return '$count pending registration(s)';
  }

  @override
  String get settingsPendingPersons => 'Pending people';

  @override
  String get settingsPhonePh => 'Enter mobile number...';

  @override
  String get settingsPhotoChangeFailed =>
      'Error changing the photo, please try again later';

  @override
  String get settingsPhotoChanged => 'The photo was changed.';

  @override
  String get settingsPhotoRemoveFailed =>
      'Error removing the photo, please try again later';

  @override
  String get settingsPhotoRemoved => 'The photo was removed';

  @override
  String get settingsPlanning => 'Planning';

  @override
  String get settingsPleaseSelect => 'Please select';

  @override
  String get settingsProfilePicture => 'Profile picture';

  @override
  String get settingsProfileUpdated => 'Your profile was updated.';

  @override
  String settingsQuestionFailed(Object error) {
    return 'Error sending the request: $error';
  }

  @override
  String get settingsQuestionSent =>
      'Your request was sent. We\'ll get back to you as soon as possible.';

  @override
  String get settingsRatingRequired => 'Please give a rating.';

  @override
  String get settingsRemoveAdmin => 'Remove admin?';

  @override
  String settingsRemoveMessage(Object name) {
    return 'Do you really want to remove $name?';
  }

  @override
  String get settingsRemoveParent => 'Remove parent?';

  @override
  String get settingsRemovePhoto => 'Remove photo';

  @override
  String get settingsRemovePhotoConfirm =>
      'Do you really want to remove your photo?';

  @override
  String get settingsRemoveViewer => 'Remove observer?';

  @override
  String get settingsRemovingTenant => 'Removing instance...';

  @override
  String get settingsRepeatPasswordPh => 'Repeat password...';

  @override
  String get settingsReplacePhoto => 'Replace photo';

  @override
  String get settingsRolesPerms => 'Roles & permissions';

  @override
  String get settingsRunSheets => 'Run sheets';

  @override
  String get settingsSearchChurch => 'Search church';

  @override
  String get settingsSelectGroups => 'Select groups';

  @override
  String get settingsSelectOneGroup => 'Please select at least one group.';

  @override
  String get settingsSettings => 'Settings';

  @override
  String get settingsSongs => 'Pieces';

  @override
  String get settingsSongsRehearsals => 'Pieces & rehearsals';

  @override
  String get settingsSubmit => 'Submit';

  @override
  String get settingsSubscribeCalendar => 'Subscribe to calendar';

  @override
  String get settingsSwitchTenant => 'Switch instance';

  @override
  String get settingsSystem => 'System';

  @override
  String get settingsTeachers => 'Teachers';

  @override
  String get settingsTemplatesFields => 'Plan templates & fields';

  @override
  String get settingsTenantAdmin => 'Instance management';

  @override
  String get settingsTenantNamePh => 'Enter the instance name...';

  @override
  String get settingsTenantSelectHelper =>
      'If this option is enabled, you are always asked which instance to open before the app opens.';

  @override
  String settingsTenantsCount(Object count) {
    return 'Instances ($count)';
  }

  @override
  String get settingsUserCreated => 'The user was created.';

  @override
  String get settingsUsersRoles => 'Users & roles';

  @override
  String get settingsViewPhoto => 'View photo';

  @override
  String get settingsViewers => 'Observers';

  @override
  String get settingsViewersHint =>
      'Observers can only read the attendance overview and person data.';

  @override
  String get settingsVoiceLeader => 'Section leader';

  @override
  String get settingsWaitingApproval => 'People are waiting for approval';

  @override
  String get settingsWhatsNew => 'What\'s new?';

  @override
  String get settingsWrongName => 'The name you entered is not correct.';

  @override
  String get settingsYourFeedback => 'Your feedback';

  @override
  String get settingsYourMobileOptional => 'Your mobile number (optional)';

  @override
  String get settingsYourQuestion => 'Your question';

  @override
  String get settingsYourQuestionPh => 'Enter your question...';

  @override
  String get settingsYourRating => 'Your rating';

  @override
  String get shiftsChooseTarget =>
      'Choose the instance to copy the shift plan to.';

  @override
  String get shiftsComputed => 'Calculated shifts';

  @override
  String shiftsComputedLine(Object start, Object end, Object hours) {
    return '$start – $end, $hours hours';
  }

  @override
  String shiftsCopied(Object tenant) {
    return 'Shift plan copied to “$tenant”.';
  }

  @override
  String shiftsCopiedAssigned(Object tenant, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return 'Shift plan copied to “$tenant” and assigned to $_temp0.';
  }

  @override
  String shiftsCopiedNoMatch(Object tenant) {
    return 'Shift plan copied to “$tenant”. No matching people found in the target instance.';
  }

  @override
  String get shiftsCopyAssignments => 'Copy assignments?';

  @override
  String shiftsCopyAssignmentsMessage(num count, Object tenant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return 'The shift plan is assigned to $_temp0. Should these assignments be copied to “$tenant” too?';
  }

  @override
  String get shiftsCopyFailed => 'Error copying the shift plan.';

  @override
  String get shiftsCopyFromOther => 'Copy shift plan from another instance';

  @override
  String get shiftsCopyToTenant => 'Copy to instance';

  @override
  String get shiftsCopying => 'Copying shift plan...';

  @override
  String get shiftsCreate => 'Create shift plan';

  @override
  String get shiftsDecimalHelper =>
      'If the shift length is not a whole number, use a dot for decimals (e.g. 8.5 for 8½ hours).';

  @override
  String get shiftsDefinition => 'Definition';

  @override
  String get shiftsDelete => 'Delete shift plan';

  @override
  String get shiftsDeleteFailed => 'Error deleting the shift plan';

  @override
  String get shiftsDeleteMessage =>
      'Do you really want to delete the shift plan? All its shifts are deleted too. People assigned to it lose their assignment. This cannot be undone.';

  @override
  String get shiftsDeleted => 'Shift plan deleted';

  @override
  String get shiftsDeleting => 'Deleting shift plan...';

  @override
  String get shiftsDurationHours => 'Duration (in hours)';

  @override
  String get shiftsEdit => 'Edit shift plan';

  @override
  String get shiftsEditIntro =>
      'Add the shifts the plan consists of here. Each shift corresponds to a day on which a person works a shift. The plan starts over once all shifts have been run through.';

  @override
  String get shiftsEnterName => 'Please enter a name for the shift plan.';

  @override
  String get shiftsExample => 'Example calculation';

  @override
  String get shiftsFixedIntro =>
      'Define fixed shifts that recur regularly. If none are defined, the start date can be set when assigning the plan to a person.';

  @override
  String get shiftsFixedOptional => 'Fixed shifts (optional)';

  @override
  String get shiftsFlutterAddSegment => 'Add segment';

  @override
  String get shiftsFlutterAddSegmentsHint => 'Add segments to see the preview';

  @override
  String get shiftsFlutterAddShift => 'Add shift';

  @override
  String shiftsFlutterAssigningPeople(Object count) {
    return 'Assigning $count people...';
  }

  @override
  String get shiftsFlutterCopyAssignments => 'Copy assignments';

  @override
  String shiftsFlutterCopyAssignmentsHint(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people use',
      one: '$count person uses',
    );
    return '$_temp0 this shift plan. Try to assign matching people in the target instance.';
  }

  @override
  String shiftsFlutterCopyFailedWith(Object error) {
    return 'Error while copying: $error';
  }

  @override
  String shiftsFlutterCopyInfo(Object name) {
    return 'The shift plan \"$name\" will be copied to the selected instance. The definition and fixed shifts are included.';
  }

  @override
  String get shiftsFlutterCopyInfoAssignments =>
      'Assignments are mapped by the people\'s app ID (appId).';

  @override
  String get shiftsFlutterCopyingShort => 'Copying...';

  @override
  String shiftsFlutterCreateFailed(Object error) {
    return 'Error while creating: $error';
  }

  @override
  String shiftsFlutterCreated(Object name) {
    return 'Shift plan \"$name\" created';
  }

  @override
  String get shiftsFlutterCreatingPlan => 'Creating shift plan...';

  @override
  String shiftsFlutterCycle(Object count) {
    return 'Cycle: $count days';
  }

  @override
  String shiftsFlutterCycleDays(Object count) {
    return '$count-day cycle';
  }

  @override
  String shiftsFlutterDayN(Object n) {
    return 'Day $n';
  }

  @override
  String get shiftsFlutterDeleteConfirm =>
      'Do you really want to delete this shift plan?';

  @override
  String shiftsFlutterDeleteConfirmUsed(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members use this shift plan.',
      one: '$count member uses this shift plan.',
    );
    return '$_temp0 Do you still want to delete it?';
  }

  @override
  String get shiftsFlutterDescriptionHint => 'e.g. early, late, night';

  @override
  String get shiftsFlutterDurationHint => 'e.g. 8.0';

  @override
  String get shiftsFlutterEditSegment => 'Edit segment';

  @override
  String shiftsFlutterErrorWith(Object error) {
    return 'Error: $error';
  }

  @override
  String get shiftsFlutterFirstSegment => 'First segment';

  @override
  String get shiftsFlutterFixedHint =>
      'Fixed shifts define concrete start dates for the shift cycle.';

  @override
  String get shiftsFlutterFixedShifts => 'Fixed shifts';

  @override
  String get shiftsFlutterFreeHint => 'Employee is off on this day';

  @override
  String get shiftsFlutterInfoText =>
      'Shift plans enable automatic excuses based on work shifts. Assign a shift plan to a member to detect conflicts with events automatically.';

  @override
  String get shiftsFlutterInfoTitle => 'Automatic excuses';

  @override
  String get shiftsFlutterLabelHint => 'e.g. early shift';

  @override
  String get shiftsFlutterNameHint => 'e.g. 3-shift system';

  @override
  String shiftsFlutterNext30From(Object date) {
    return 'Next 30 days from $date';
  }

  @override
  String get shiftsFlutterNext30Today => 'Next 30 days from today';

  @override
  String get shiftsFlutterNoDefinition => 'No definition';

  @override
  String get shiftsFlutterNoDefinitionYet => 'No definition yet';

  @override
  String get shiftsFlutterNoFixed => 'No fixed shifts';

  @override
  String get shiftsFlutterNoSegments => 'No shift segments defined';

  @override
  String get shiftsFlutterNotFound => 'Shift plan not found';

  @override
  String get shiftsFlutterNote => 'Note';

  @override
  String get shiftsFlutterOneDay => '1 day';

  @override
  String get shiftsFlutterPlan => 'Shift plan';

  @override
  String get shiftsFlutterPreview => 'Preview';

  @override
  String shiftsFlutterPreviewOf(Object name) {
    return 'Preview: $name';
  }

  @override
  String shiftsFlutterRepeatTimes(Object count) {
    return 'repeat ${count}x';
  }

  @override
  String get shiftsFlutterRepetitionsHint => 'Number of consecutive days';

  @override
  String get shiftsFlutterSearchingPeople =>
      'Searching matching people in target instance...';

  @override
  String shiftsFlutterSegments(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count segments',
      one: '$count segment',
    );
    return '$_temp0';
  }

  @override
  String shiftsFlutterShiftsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shifts',
      one: '$count shift',
    );
    return '$_temp0';
  }

  @override
  String get shiftsFlutterStart => 'Start';

  @override
  String shiftsFlutterStartDateToday(Object date) {
    return 'Start date: today ($date)';
  }

  @override
  String shiftsFlutterStartDateWith(Object date, Object name) {
    return 'Start date: $date ($name)';
  }

  @override
  String get shiftsFlutterTargetTenant => 'Target instance';

  @override
  String shiftsFlutterUsage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members use this shift plan',
      one: '$count member uses this shift plan',
    );
    return '$_temp0';
  }

  @override
  String get shiftsFlutterWillCopy => 'Will be copied:';

  @override
  String get shiftsFree => 'Off';

  @override
  String get shiftsImportant =>
      'IMPORTANT: People\'s attendance is updated whenever new attendance is created and when a shift plan is assigned to a person.';

  @override
  String get shiftsIntro =>
      'Manage shift plans to automatically excuse people who are unavailable because of shifts. You can create several plans and assign them to people. People are only marked as “excused” if they are assigned to a shift that takes place at the time of the event. The note “Schichtbedingt” (shift-related) is then added automatically.';

  @override
  String get shiftsLabel => 'Label';

  @override
  String get shiftsNoOtherTenants => 'No other instances available.';

  @override
  String get shiftsNoShifts => 'No shifts added.';

  @override
  String get shiftsNone => 'No shift plans.';

  @override
  String get shiftsOnlyPlan => 'Shift plan only';

  @override
  String get shiftsPlans => 'Shift plans';

  @override
  String get shiftsRepetitions => 'Repetitions';

  @override
  String get shiftsRepetitionsHelper =>
      'Number of repetitions of this shift in the plan.';

  @override
  String get shiftsSaveFailed => 'Error saving the shift plan';

  @override
  String get shiftsSaved => 'Shift plan saved';

  @override
  String shiftsSection(Object n) {
    return 'Section $n';
  }

  @override
  String get shiftsSelectTenant => 'Please select an instance.';

  @override
  String get shiftsStartDate => 'Start date';

  @override
  String get shiftsStartTime => 'Start time';

  @override
  String get shiftsWarning =>
      'WARNING: Changing the shift definition can lead to inconsistencies. If the plan is already assigned to someone, fixed shifts can no longer be changed or removed! Create a new shift plan instead.';

  @override
  String get shiftsWithAssignments => 'With assignments';

  @override
  String get signoutAbsenceDeleted => 'Absence deleted';

  @override
  String get signoutAbsenceEntered => 'Absence entered';

  @override
  String signoutAbsenceEnteredCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '$count event',
    );
    return 'Absence entered ($_temp0 excused)';
  }

  @override
  String get signoutAbsenceTileSub => 'absence';

  @override
  String get signoutAbsenceTileTitle => 'Report';

  @override
  String get signoutAccept => 'Accept';

  @override
  String signoutAllCount(Object count) {
    return 'All $count';
  }

  @override
  String get signoutAllDutiesFilled =>
      'All duties are filled right now. Thank you!';

  @override
  String get signoutAttendance => 'Attendance';

  @override
  String signoutAttendancePercent(Object perc) {
    return '$perc% attendance';
  }

  @override
  String get signoutCannot => 'Can\'t';

  @override
  String get signoutCannotAfterAll => 'Can\'t make it after all';

  @override
  String get signoutChooseEnd => 'Choose end day';

  @override
  String signoutChooseLyricsFor(Object song) {
    return 'Choose lyrics for $song';
  }

  @override
  String signoutChooseScoresFor(Object song) {
    return 'Choose sheet music for $song';
  }

  @override
  String get signoutChooseStart => 'Choose start day';

  @override
  String signoutConductor(Object name) {
    return 'Conductor: $name';
  }

  @override
  String get signoutConfirmPause => 'Confirm pause';

  @override
  String get signoutConfirmed => 'confirmed';

  @override
  String get signoutCurrent => 'Current';

  @override
  String get signoutCurrentSongs => 'Current pieces';

  @override
  String signoutDeadline(Object date) {
    return 'Sign-up deadline: $date';
  }

  @override
  String get signoutDeadlinePassed => 'Sign-up deadline has passed';

  @override
  String get signoutDecline => 'Decline';

  @override
  String get signoutDeleteAbsence => 'Delete absence';

  @override
  String get signoutDeleteAbsenceMessage =>
      'Delete this absence? Events in this period that were already excused will be reset to the default status of their event type.';

  @override
  String get signoutDescription => 'Description';

  @override
  String get signoutDownloadRecording => 'Download recording';

  @override
  String get signoutDownloadScores => 'Download sheet music';

  @override
  String signoutDutiesThisMonth(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'duties',
      one: 'duty',
    );
    return '$_temp0 this month';
  }

  @override
  String get signoutDuty => 'Duty';

  @override
  String get signoutDutyConfirmed => 'Thanks, your duty is confirmed 🙂';

  @override
  String get signoutDutyFull => 'Someone was faster, the duty is already full.';

  @override
  String get signoutDutyNotAllowed => 'You cannot take this duty.';

  @override
  String signoutDutyOccupied(Object occupied, Object required) {
    return '$occupied of $required filled';
  }

  @override
  String get signoutDutySignedUp => 'Thanks, you\'re signed up 🙂';

  @override
  String get signoutEditNote => 'Edit note';

  @override
  String get signoutEditRegistrationFields => 'Edit sign-up fields';

  @override
  String get signoutEndPause => 'End pause';

  @override
  String get signoutEndPauseMessage =>
      'Do you really want to end your pause and become active again?';

  @override
  String get signoutEnterAbsence => 'Enter absence';

  @override
  String get signoutEnterLate => 'Report late arrival';

  @override
  String get signoutEnterNote => 'Enter your note here';

  @override
  String get signoutFiles => 'Files';

  @override
  String signoutFillField(Object field) {
    return 'Please fill in \"$field\"';
  }

  @override
  String get signoutFillRequired => 'Please fill in all required fields';

  @override
  String get signoutFlutterAbsenceSaveFailed => 'Absence could not be saved';

  @override
  String signoutFlutterError(Object error) {
    return 'Error: $error';
  }

  @override
  String signoutFlutterEventsCount(Object count) {
    return '$count events';
  }

  @override
  String get signoutFlutterFieldsSaveFailed =>
      'Registration fields could not be saved.';

  @override
  String get signoutFlutterFileDownloadFailed => 'File could not be downloaded';

  @override
  String get signoutFlutterFileOpenFailed => 'File could not be opened';

  @override
  String signoutFlutterFilesSkipped(Object count) {
    return '$count file(s) could not be included.';
  }

  @override
  String get signoutFlutterLinkOpenFailed => 'Link could not be opened';

  @override
  String get signoutFlutterNoCurrentSongs => 'No current pieces';

  @override
  String get signoutFlutterNoPerson =>
      'No person was found for your account in this instance.';

  @override
  String get signoutFlutterNoPrintableScores => 'No printable scores found.';

  @override
  String get signoutFlutterNoteSaveFailed => 'Note could not be saved.';

  @override
  String get signoutFlutterPrintAllScores => 'Print all scores';

  @override
  String signoutFlutterShowAll(Object count) {
    return 'Show all $count';
  }

  @override
  String get signoutFlutterShowLess => 'Show less';

  @override
  String get signoutFlutterSigninFailed => 'Sign-in failed. Please try again.';

  @override
  String get signoutFlutterSignoutFailed =>
      'Sign-out failed. Please try again.';

  @override
  String get signoutFlutterSwitchTenantFailed => 'Could not switch instance';

  @override
  String get signoutGiveReason => 'Please give a reason!';

  @override
  String get signoutGladYouCome => 'Great that you\'re coming 🙂';

  @override
  String signoutGreeting(Object name) {
    return 'Shalom $name!';
  }

  @override
  String get signoutIllTakeIt => 'I\'ll take it';

  @override
  String get signoutInfos => 'Info';

  @override
  String get signoutLastEventsStatus => 'Status of the last events';

  @override
  String get signoutLateButton => 'Late';

  @override
  String signoutLateCount(Object count) {
    return '$count× late';
  }

  @override
  String get signoutLegend => 'Legend';

  @override
  String get signoutLegendAccepted => 'Accepted';

  @override
  String get signoutLegendAcceptedPresent => 'Accepted / present';

  @override
  String get signoutLegendLate => 'Late';

  @override
  String get signoutLegendLateReported => 'Late arrival reported';

  @override
  String get signoutLegendLateReportedExcused =>
      'Late arrival reported (excused)';

  @override
  String get signoutListenRecording => 'Listen to recording';

  @override
  String get signoutLongAbsenceHint =>
      'For longer absences, use the pause function so you do not appear in new events.';

  @override
  String get signoutMoreEvents => 'More events';

  @override
  String get signoutMoreOptions => 'More options';

  @override
  String get signoutMyDuties => 'My duties';

  @override
  String get signoutNextDuty => 'Next duty';

  @override
  String get signoutNoActions => 'No actions are available for this event.';

  @override
  String get signoutNoEndDate => 'No end date selected';

  @override
  String get signoutNoScoresForInstrument =>
      'Unfortunately there is no sheet music for your instrument.';

  @override
  String get signoutNoScoresFound =>
      'No sheet music found for your instrument.';

  @override
  String get signoutNoSongActions => 'No actions are available for this piece.';

  @override
  String get signoutNotInvited => 'Not invited';

  @override
  String signoutNoteChip(Object note) {
    return 'Note: $note';
  }

  @override
  String get signoutNoteForSignin => 'Note for your sign-up';

  @override
  String get signoutNoteUpdated => 'Note updated.';

  @override
  String get signoutOpenAttachment => 'Open attachment';

  @override
  String get signoutOpenDuties => 'Open duties';

  @override
  String get signoutOpenFiles => 'Open file storage';

  @override
  String get signoutOpenInTeam => 'open in the team';

  @override
  String get signoutOpenNavigation => 'Open navigation';

  @override
  String get signoutOpenScoreLink => 'Open sheet music link';

  @override
  String get signoutPast => 'Past';

  @override
  String get signoutPause => 'Pause';

  @override
  String get signoutPauseReasonPlaceholder => 'Why do you want to pause?';

  @override
  String get signoutPaused => 'Paused';

  @override
  String get signoutPausedUntil => 'Paused until (optional)';

  @override
  String get signoutPlannedAbsences => 'Planned absences';

  @override
  String get signoutPleaseConfirm => 'Please confirm';

  @override
  String get signoutPrintScores => 'Print sheet music';

  @override
  String signoutPrintScoresFor(Object song) {
    return 'Print sheet music for $song';
  }

  @override
  String get signoutReactivate => 'Reactivate';

  @override
  String get signoutReasonPlaceholder => 'e.g. holiday, illness...';

  @override
  String get signoutReasonRequired => 'Reason *';

  @override
  String get signoutRegistrationFieldsSaved => 'Sign-up fields saved.';

  @override
  String get signoutRegistrationSubmitted =>
      'Your registration has been submitted. You will be notified as soon as it has been processed.';

  @override
  String get signoutRegularlyUnavailable => 'Regularly unavailable';

  @override
  String get signoutRegularlyUnavailableHint =>
      'e.g. every Wednesday because of children\'s church';

  @override
  String get signoutReportAbsence => 'Report absence';

  @override
  String get signoutRoute => 'Route';

  @override
  String get signoutRunSheet => 'Run sheet';

  @override
  String get signoutShowDescription => 'Show description';

  @override
  String get signoutShowRunSheet => 'Show run sheet';

  @override
  String get signoutShowScores => 'Show sheet music';

  @override
  String get signoutSignIn => 'Sign up';

  @override
  String get signoutSignInWithNote => 'Sign up with note';

  @override
  String get signoutSignOut => 'Can\'t attend';

  @override
  String get signoutThanksLate =>
      'Thank you for letting us know, and God bless you!';

  @override
  String get signoutThanksSignout =>
      'Thank you for letting us know in time, and God bless you.';

  @override
  String get signoutToConfirm => 'to confirm';

  @override
  String get signoutUndoSignout => 'Undo absence';

  @override
  String get signoutUpcoming => 'Upcoming';

  @override
  String get signoutUrgent => 'Urgent';

  @override
  String get signoutViewLyrics => 'View lyrics';

  @override
  String signoutWithTeam(Object names) {
    return ' · with $names';
  }

  @override
  String get signoutYou => 'You';

  @override
  String get signoutYouAreAssigned => 'You are assigned';

  @override
  String get signoutYourDutyRoster => 'Your duty roster';

  @override
  String get songsAddCategory => 'Add category';

  @override
  String get songsAddSong => 'Add piece';

  @override
  String get songsAddWithoutReplace => 'Add without replacing';

  @override
  String get songsAllSongs => 'All pieces';

  @override
  String get songsBeamerFile => 'SongBeamer file';

  @override
  String get songsCatalogPdf => 'Catalog of pieces as PDF';

  @override
  String songsCatalogTitle(Object tenant) {
    return '$tenant catalog of pieces';
  }

  @override
  String get songsCategories => 'Categories';

  @override
  String get songsCategoryAdded => 'Category added';

  @override
  String get songsCategoryDeleted => 'Category deleted';

  @override
  String get songsCategoryName => 'Category name';

  @override
  String get songsCategoryNameEmpty => 'The category name can\'t be empty';

  @override
  String get songsCategorySaved => 'Category saved';

  @override
  String get songsChangeCategory => 'Change category';

  @override
  String get songsChoir => 'Choir';

  @override
  String get songsChoirAll => 'Choir (all)';

  @override
  String get songsChoirAllHint => 'File for all singers';

  @override
  String get songsChoirOrchShort => 'Choir/orch.';

  @override
  String get songsChoirOrchestra => 'Choir & orchestra';

  @override
  String get songsChooseGroup => 'Choose group';

  @override
  String get songsChooseGroupPlease => 'Please choose a group.';

  @override
  String get songsChooseGroups => 'Choose groups';

  @override
  String get songsConductors => 'Conductors';

  @override
  String get songsCopied => 'Piece copied';

  @override
  String get songsCopiesPerGroup => 'How many copies per group?';

  @override
  String get songsCopy => 'Copy';

  @override
  String songsCopyFailed(Object error) {
    return 'Could not copy the piece: $error';
  }

  @override
  String songsCopyInfo(Object name) {
    return 'The piece \"$name\" is copied to the selected instance. All files are copied too. The category is not taken over. Instrument assignments are mapped automatically by name.';
  }

  @override
  String get songsCopyLink => 'Copy link';

  @override
  String get songsCopySong => 'Copy piece';

  @override
  String get songsCopyToOther => 'Copy piece to another instance';

  @override
  String get songsCopying => 'Copying piece...';

  @override
  String songsCopyingFile(Object current, Object total) {
    return 'Copying file $current of $total...';
  }

  @override
  String get songsCreatingPdf => 'Creating PDF...';

  @override
  String get songsCurrent => 'Current pieces';

  @override
  String get songsDeleteAll => 'Delete all files';

  @override
  String get songsDeleteAllConfirm =>
      'Do you really want to delete all files of this piece?';

  @override
  String get songsDeleteCategory => 'Delete category';

  @override
  String get songsDeleteCategoryMessage =>
      'Do you really want to delete this category? Pieces in it will not be assigned to a new category.';

  @override
  String get songsDeleteConfirm => 'Really delete the piece?';

  @override
  String get songsDeleteFile => 'Delete file';

  @override
  String songsDeleteFileConfirm(Object name) {
    return 'Do you really want to delete the file \"$name\"?';
  }

  @override
  String get songsDeleteSong => 'Delete piece';

  @override
  String songsDeleteSyncedMessage(Object names) {
    return 'The pieces are shared with $names. The piece will be deleted there too, including the history of all instances involved. Really delete the piece?';
  }

  @override
  String get songsDeleting => 'Deleting piece...';

  @override
  String get songsDeletingFiles => 'Deleting files...';

  @override
  String get songsDifficulty => 'Difficulty';

  @override
  String get songsDifficulty123 => 'Difficulty (1/2/3)';

  @override
  String get songsDifficultyShort => 'Difficulty';

  @override
  String get songsDontClose =>
      'Please do not close the window until the upload is finished.';

  @override
  String get songsDownloadAll => 'Download all files';

  @override
  String get songsDownloadFile => 'Download file';

  @override
  String get songsDownloadRecording => 'Download recording';

  @override
  String get songsDownloadingFiles => 'Downloading files...';

  @override
  String get songsDropHere => 'Drag files here or tap to choose';

  @override
  String get songsEasy => '1 - Easy';

  @override
  String get songsEditCategory => 'Edit category';

  @override
  String get songsEditSong => 'Edit piece';

  @override
  String get songsEnterCategory => 'Enter category...';

  @override
  String get songsEvery2 => 'Every 2nd person';

  @override
  String get songsEvery3 => 'Every 3rd person';

  @override
  String get songsEvery4 => 'Every 4th person';

  @override
  String get songsFileActions => 'File actions';

  @override
  String songsFileTooLarge(Object name) {
    return 'The file $name exceeds the maximum size of 20 MB.';
  }

  @override
  String get songsFiles => 'Files';

  @override
  String get songsFlutterAiReading => 'The AI is sorting the files …';

  @override
  String get songsFlutterAiSuggested => 'Suggested by the AI – please check';

  @override
  String songsFlutterCopiesCount(Object count) {
    return '$count copies';
  }

  @override
  String get songsFlutterCopiesPerInstrument => 'Copies per instrument:';

  @override
  String get songsFlutterCreateFailed => 'Song could not be created';

  @override
  String get songsFlutterCreatingInTarget =>
      'Creating song in target instance...';

  @override
  String get songsFlutterDeleteFailed => 'Song could not be deleted';

  @override
  String get songsFlutterDetectNone => 'Not recognised – please assign';

  @override
  String get songsFlutterDetectUnsure => 'Unsure – please check';

  @override
  String get songsFlutterDocxEmpty => 'The document is empty.';

  @override
  String get songsFlutterDocxLoadFailed => 'Could not load document';

  @override
  String get songsFlutterDocxLoading => 'Loading document...';

  @override
  String get songsFlutterDownloadFileFailed => 'File could not be downloaded';

  @override
  String songsFlutterErrorWith(Object error) {
    return 'Error: $error';
  }

  @override
  String songsFlutterFileDownloadFailed(Object name) {
    return 'File could not be downloaded: $name';
  }

  @override
  String songsFlutterFilesSkipped(Object count) {
    return '$count file(s) could not be included.';
  }

  @override
  String songsFlutterFilesWillBeCopied(Object count) {
    return '$count files will be copied:';
  }

  @override
  String get songsFlutterFilterAndView => 'Filter & view';

  @override
  String get songsFlutterFirstPage => 'First page';

  @override
  String get songsFlutterFullscreen => 'Full screen';

  @override
  String get songsFlutterHideTab => 'Hide tab';

  @override
  String get songsFlutterInvalidId => 'Invalid song ID';

  @override
  String get songsFlutterLastPage => 'Last page';

  @override
  String get songsFlutterLearnFailed => 'The terms could not be saved';

  @override
  String songsFlutterLearnTerm(Object term, Object group) {
    return 'Recognise “$term” as $group from now on';
  }

  @override
  String songsFlutterListAnd(Object rest, Object last) {
    return '$rest and $last';
  }

  @override
  String get songsFlutterLoadingTargetGroups => 'Loading target groups...';

  @override
  String get songsFlutterMenu => 'Menu';

  @override
  String songsFlutterNewGroupFailed(Object name) {
    return 'The group “$name” could not be created';
  }

  @override
  String get songsFlutterNextPage => 'Next page';

  @override
  String get songsFlutterNoPlayers => 'No players found';

  @override
  String get songsFlutterNoSongs => 'No songs available';

  @override
  String get songsFlutterNotFound => 'Song not found';

  @override
  String get songsFlutterOneEach => '1 each';

  @override
  String get songsFlutterOpenFileFailed => 'Could not open file';

  @override
  String songsFlutterPdfCreateFailed(Object error) {
    return 'Error while creating the PDF: $error';
  }

  @override
  String get songsFlutterPdfLoadFailed => 'PDF could not be loaded';

  @override
  String get songsFlutterPdfLoading => 'Loading PDF...';

  @override
  String get songsFlutterPdfPagedMode => 'Turn page by page';

  @override
  String get songsFlutterPdfScrollMode => 'Scroll continuously';

  @override
  String get songsFlutterPreviousPage => 'Previous page';

  @override
  String songsFlutterPrintFailed(Object error) {
    return 'Error while printing: $error';
  }

  @override
  String get songsFlutterPrintFileFailed => 'File could not be printed';

  @override
  String get songsFlutterPrintJobSent => 'Print job sent';

  @override
  String get songsFlutterPrinting => 'Printing...';

  @override
  String get songsFlutterReorderCategoriesHint =>
      'Drag categories to reorder them';

  @override
  String get songsFlutterReviewHint =>
      'The part of these files is not clear. Please check the assignment before uploading.';

  @override
  String get songsFlutterReviewTitle => 'Check parts';

  @override
  String get songsFlutterReviewUpload => 'Upload';

  @override
  String get songsFlutterSeveralGroups => 'Goes to each of these groups';

  @override
  String get songsFlutterShowAsTab => 'Show as tab';

  @override
  String get songsFlutterSong => 'Song';

  @override
  String get songsFlutterTelegramSent => 'File sent via Telegram';

  @override
  String songsFlutterUploadFailedWith(Object error) {
    return 'Error while uploading: $error';
  }

  @override
  String get songsFlutterVisionReading => 'Reading the first page …';

  @override
  String songsFlutterVisionSure(Object label) {
    return 'Recognised on page 1: $label';
  }

  @override
  String get songsFlutterVisionUnsure => 'Guessed from page 1 – please check';

  @override
  String get songsFreeText => 'Free text';

  @override
  String get songsGroup => 'Group';

  @override
  String get songsGroupDirectory => 'Group directory';

  @override
  String get songsHard => '3 - Hard';

  @override
  String songsHistoryCount(Object count) {
    return 'History (${count}x)';
  }

  @override
  String get songsImportIntro =>
      'Import pieces from an Excel (.xlsx/.xls) or CSV file. The first row must contain column headers. The easiest way is to download the template and fill it in.';

  @override
  String get songsImportSongs => 'Import pieces';

  @override
  String get songsImportantInfo => 'Important info';

  @override
  String songsImportedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces imported.',
      one: '$count piece imported.',
    );
    return '$_temp0';
  }

  @override
  String get songsInstrument => 'Instrument';

  @override
  String get songsInstrumentation => 'Instrumentation';

  @override
  String get songsInvalidLink => 'The link is not valid';

  @override
  String get songsInvalidShareLink => 'Invalid share link.';

  @override
  String get songsLastPlayed => 'Last played';

  @override
  String songsLastPlayedOn(Object date, Object conductor) {
    return 'Last played on $date | $conductor';
  }

  @override
  String get songsLastSung => 'Last sung';

  @override
  String songsLastSungOn(Object date, Object conductor) {
    return 'Last sung on $date | $conductor';
  }

  @override
  String get songsLink => 'Link';

  @override
  String get songsLinkCopied => 'The link was copied to the clipboard';

  @override
  String get songsLyrics => 'Lyrics';

  @override
  String get songsLyricsWarning => 'Warning: lyrics format';

  @override
  String songsLyricsWarningMessage(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files were',
      one: '$count file was',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'are not PDFs',
      one: 'is not a PDF',
    );
    return '$_temp0 categorized as \"Lyrics\" but $_temp1. Players and singers therefore can\'t see them in their overview of current pieces.';
  }

  @override
  String get songsMapNumberName => 'Please map columns for number and name.';

  @override
  String get songsMappingIntro =>
      'Map the columns of your file to the piece fields. Number and name are required.';

  @override
  String get songsMedium => '2 - Medium';

  @override
  String get songsMissingInstruments => 'Missing instruments';

  @override
  String get songsName => 'Name';

  @override
  String get songsNameAsc => 'Name ↑';

  @override
  String get songsNameDesc => 'Name ↓';

  @override
  String get songsNoCategories => 'No categories have been created yet.';

  @override
  String get songsNoCategory => 'No category';

  @override
  String get songsNoFiles => 'No files yet.';

  @override
  String get songsNoGroupPdfs => 'No group PDFs found to print';

  @override
  String get songsNoGroupsWithPeople => 'No groups with assigned people found';

  @override
  String get songsNoScoresCurrent =>
      'No scores found for this group in the current pieces.';

  @override
  String get songsNoScoresGroup => 'No scores for this group.';

  @override
  String get songsNotDefined => 'Not defined';

  @override
  String get songsNotImported => 'Pieces not imported';

  @override
  String get songsNotPlayedYet => 'Not played yet · ';

  @override
  String get songsNotSungYet => 'Not sung yet · ';

  @override
  String get songsNothingToImport => 'No pieces to import.';

  @override
  String get songsNumber => 'Number';

  @override
  String get songsNumberAsc => 'Number ↑';

  @override
  String get songsNumberDesc => 'Number ↓';

  @override
  String get songsNumberShort => 'No.';

  @override
  String get songsNumberTaken => 'This number is already taken';

  @override
  String get songsOnlyGroupsWithFiles => 'Only groups with files are shown.';

  @override
  String get songsOpenExternalLink => 'Open external score link';

  @override
  String get songsOpenFile => 'Open file';

  @override
  String get songsOrchestra => 'Orchestra';

  @override
  String get songsOther => 'Other';

  @override
  String get songsOtherFreeText => 'Other (free text)';

  @override
  String get songsPerGroup => '1 per group';

  @override
  String get songsPerPerson => 'Everyone (1 per person)';

  @override
  String songsPlannedOn(Object date) {
    return 'Planned on $date';
  }

  @override
  String get songsPlayRecording => 'Play recording';

  @override
  String get songsPrefix => 'Prefix';

  @override
  String get songsPrefixHelper =>
      'E.g. to mark Christmas songs (e.g. C for Christmas -> C1)';

  @override
  String get songsPrefixOptional => 'Prefix (optional)';

  @override
  String get songsPrint => 'Print';

  @override
  String get songsPrintFile => 'Print file';

  @override
  String get songsPrintGroupPdfs => 'Print group PDFs';

  @override
  String get songsPrintOptions => 'Print options';

  @override
  String songsPrintPrepared(Object summary) {
    return 'Print prepared: $summary';
  }

  @override
  String get songsPrintScores => 'Print scores';

  @override
  String get songsRecording => 'Recording';

  @override
  String get songsReplaceAndAdd => 'Replace & add';

  @override
  String songsReplaces(Object name) {
    return 'Replaces: $name';
  }

  @override
  String get songsSendTelegram => 'Send via Telegram';

  @override
  String get songsSendingFile => 'Sending file...';

  @override
  String get songsShowCurrent => 'Show current pieces';

  @override
  String get songsSolo => 'Solo';

  @override
  String get songsSongCategories => 'Piece categories';

  @override
  String songsSongsCount(Object count) {
    return 'Pieces ($count)';
  }

  @override
  String get songsSourceInstance => 'the source instance';

  @override
  String get songsUnknownCategory => 'Unknown category';

  @override
  String get songsUpload => 'Upload';

  @override
  String get songsUploadAnyway => 'Upload anyway';

  @override
  String songsUploadDone(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files uploaded.',
      one: '$count file uploaded.',
    );
    return '$_temp0';
  }

  @override
  String get songsUploadFile => 'Upload file';

  @override
  String get songsUploadFiles => 'Upload files';

  @override
  String get songsUploadInfo =>
      '- The instrumentation is updated automatically from the selected instruments after uploading.<br>- Add synonyms to the instruments (<a href=\"/tabs/settings/instruments\">group settings</a>) to improve automatic file matching.<br>- Uploading several files can take a while depending on file size and connection. Please do not close the window until the upload is finished.';

  @override
  String songsUploadPartialFail(Object failed, Object total) {
    return '$failed of $total file(s) could not be uploaded.';
  }

  @override
  String songsUploadProgress(Object done, Object total) {
    return '$done of $total files uploaded';
  }

  @override
  String get songsUploading => 'Uploading file...';

  @override
  String get songsWhichReplace => 'Which files should be replaced?';

  @override
  String get songsWithSolo => 'With solo';

  @override
  String get songsWithSoloSinging => 'With solo singing';

  @override
  String get statsActiveMembers => 'Active members';

  @override
  String get statsAdditionalFields => '🧩 Additional fields';

  @override
  String get statsAgeChart => 'Age distribution 🎂';

  @override
  String get statsAgeDistribution => '🎂 Age distribution';

  @override
  String statsAllCount(Object count) {
    return 'All ($count)';
  }

  @override
  String get statsAttendancePercent => 'Attendance %';

  @override
  String get statsAvgAgeChart => 'Average age per instrument';

  @override
  String get statsAvgAgeInstrument => '📊 Average age per instrument';

  @override
  String get statsAvgAttendance => 'Ø attendance';

  @override
  String get statsBest => 'Best attendance';

  @override
  String get statsCount => 'Count';

  @override
  String get statsEventsInPeriod => 'Events in period';

  @override
  String get statsFieldAllGroups => 'All groups';

  @override
  String get statsFieldGroupFilter => 'Group';

  @override
  String get statsFieldIncludePaused => 'Include paused people';

  @override
  String get statsFieldNoPersons => 'There are no people for this selection.';

  @override
  String get statsFieldNoValue => 'Not specified';

  @override
  String statsFieldPerGroupChart(Object field) {
    return '$field by group (in %)';
  }

  @override
  String get statsFieldSelect => 'Field';

  @override
  String statsFieldTooltip(num count, Object perc) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '$count person',
    );
    return '$_temp0 ($perc%)';
  }

  @override
  String get statsFilterTenants => 'Filter instances';

  @override
  String statsFlutterAbsencesCount(Object count) {
    return '$count absences';
  }

  @override
  String get statsFlutterNoBirthdays => 'No birthdays available';

  @override
  String get statsFlutterNoData => 'No data available';

  @override
  String get statsFlutterNoDataInPeriod => 'No data in the selected period';

  @override
  String get statsFlutterNoUnexcused => 'No unexcused absences';

  @override
  String statsFlutterOrganisation(Object name) {
    return 'Organisation: $name';
  }

  @override
  String statsFlutterSelectedOf(Object selected, Object total) {
    return '$selected of $total selected';
  }

  @override
  String statsFlutterTenantsCount(Object count) {
    return '$count instances';
  }

  @override
  String get statsHistoryChart => 'Attendance history (last 20 events)';

  @override
  String get statsInstrumentChart => 'Attendance rate by instrument';

  @override
  String get statsLeft => 'Left';

  @override
  String get statsMembers => '👥 Members';

  @override
  String get statsOrgTenants => 'Instances of the organisation';

  @override
  String get statsOverview => '📊 Attendance overview';

  @override
  String get statsPausing => 'Paused';

  @override
  String get statsPerInstrument => '🎻 Attendance per instrument';

  @override
  String get statsPeriod => '📅 Period';

  @override
  String get statsPersonCount => 'Number of people';

  @override
  String get statsPersonsAllTenants => 'People across all instances';

  @override
  String statsPersonsCount(Object count) {
    return 'People ($count)';
  }

  @override
  String statsPieLabel(Object label, Object perc) {
    return '$label ($perc%)';
  }

  @override
  String get statsStatusChart => 'Status distribution (in %)';

  @override
  String get statsStatusDistribution => '📉 Status distribution';

  @override
  String get statsTenants => 'Instances';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsTop20 => '🏆 Top 20 attendance';

  @override
  String get statsTop20Chart => 'Top 20 – attendance elite 🏆';

  @override
  String get statsTrend => '📈 Attendance trend';

  @override
  String get statsUnexcused => '⚠️ Unexcused absences';

  @override
  String get statsUnexcusedAbsences => 'Unexcused absences';

  @override
  String get statsUnexcusedChart => 'Unexcused absences';

  @override
  String get statsWorst => 'Lowest attendance';

  @override
  String get statsYears => 'Years';

  @override
  String get svcActivate => 'Activate';

  @override
  String get svcAddAttendanceFailed => 'Could not add the event';

  @override
  String get svcAddCategoryFailed => 'Could not add the category';

  @override
  String get svcAddGroupCategoryFailed => 'Could not add the group category';

  @override
  String get svcAddPersonAttendancesFailed =>
      'Could not add the attendance entries';

  @override
  String get svcAddShiftFailed => 'Could not add the shift';

  @override
  String get svcAddSongCategoryFailed => 'Could not add the piece category';

  @override
  String get svcAddSongHistoryFailed =>
      'Could not add the songs to the history';

  @override
  String get svcAddTypeFailed => 'Could not add the event type';

  @override
  String get svcAddUserToTenantFailed =>
      'Could not add the user to the instance';

  @override
  String get svcApplyToPlannedFailed => 'Could not apply to planned events';

  @override
  String get svcAssignFailed => 'Could not assign';

  @override
  String get svcCheckShiftUsageFailed =>
      'Could not check where the shift is used';

  @override
  String get svcCleanupAttendancesFailed =>
      'Could not clean up the attendance entries';

  @override
  String get svcConfirmFailed => 'Could not confirm';

  @override
  String get svcCreateChurchFailed => 'Could not create the church';

  @override
  String get svcCreateOrgFailed => 'Could not create the organisation';

  @override
  String get svcCreatePublicLinkFailed => 'Could not create the public link';

  @override
  String get svcCreateTenantFailed => 'Could not create the instance';

  @override
  String get svcDeleteAbsenceFailed => 'Could not delete the absence';

  @override
  String get svcDeleteCategoryFailed => 'Could not delete the category';

  @override
  String get svcDeleteChurchFailed => 'Could not delete the church';

  @override
  String get svcDeleteEntryFailed => 'Could not delete the entry';

  @override
  String get svcDeleteFailed => 'Could not delete';

  @override
  String get svcDeletePersonAttendanceFailed =>
      'Could not delete the attendance entry';

  @override
  String get svcDeletePersonAttendancesFailed =>
      'Could not delete the attendance entries';

  @override
  String get svcDeleteSharedFieldValuesFailed =>
      'Could not delete the shared extra field values';

  @override
  String get svcDeleteShiftFailed => 'Could not delete the shift';

  @override
  String get svcDeleteSongFailed => 'Could not delete the piece';

  @override
  String get svcDeleteTenantFailed => 'Could not delete the instance';

  @override
  String get svcDeleteTypeFailed => 'Could not delete the event type';

  @override
  String get svcFileLoading => 'Loading file...';

  @override
  String get svcFolderIntoItself => 'A folder cannot be moved into itself.';

  @override
  String get svcInvalidFileName => 'Invalid file name.';

  @override
  String get svcInvalidFolderName => 'Invalid folder name.';

  @override
  String get svcInvalidName => 'Invalid name.';

  @override
  String get svcLater => 'Later';

  @override
  String get svcLinkFailed => 'Linking failed';

  @override
  String get svcLinkOrgFailed => 'Could not link the organisation';

  @override
  String get svcLinkPeopleFailed => 'Could not link the people';

  @override
  String get svcLoadAbsencesFailed => 'Could not load the absences';

  @override
  String get svcLoadAdminsFailed => 'Could not load the admins';

  @override
  String get svcLoadAttendancesFailed => 'Could not load the events';

  @override
  String get svcLoadAvailabilityFailed => 'Could not load the availability';

  @override
  String get svcLoadCategoriesFailed => 'Could not load the categories';

  @override
  String get svcLoadChurchesFailed => 'Could not load the churches';

  @override
  String get svcLoadGroupMembersFailed => 'Could not load the group members';

  @override
  String get svcLoadMainGroupPeopleFailed =>
      'Could not load the main group members';

  @override
  String get svcLoadOrgFailed => 'Could not load the organisation';

  @override
  String get svcLoadOrgPlansFailed => 'Could not load the organisation plans';

  @override
  String get svcLoadOrgsFailed => 'Could not load the organisations';

  @override
  String get svcLoadParentsFailed => 'Could not load the parents';

  @override
  String get svcLoadPersonAttendancesFailed =>
      'Could not load the attendance entries';

  @override
  String get svcLoadPlayersFailed => 'Could not load the members';

  @override
  String get svcLoadRolePermissionsFailed =>
      'Could not load the role permissions';

  @override
  String get svcLoadSharedFieldsFailed =>
      'Could not load the shared extra fields';

  @override
  String get svcLoadShiftPeopleFailed =>
      'Could not load the people with shifts';

  @override
  String get svcLoadShiftsFailed => 'Could not load the shifts';

  @override
  String get svcLoadTenantFailed => 'Could not load the instance';

  @override
  String get svcLoadTenantFailed2 => 'Could not load the instance';

  @override
  String get svcLoadTypesFailed => 'Could not load the event types';

  @override
  String get svcLoadUsersFailed => 'Could not load the users';

  @override
  String get svcLoadViewersFailed => 'Could not load the observers';

  @override
  String get svcMergeScoresFailed => 'Could not merge the sheet music.';

  @override
  String get svcMergingPdfs => 'Merging PDFs...';

  @override
  String get svcMessageSent => 'Message sent successfully!';

  @override
  String get svcNoDeletePermission => 'No permission to delete';

  @override
  String get svcNoPlayerFound => 'No person could be found.';

  @override
  String get svcNoPrintableScores =>
      'No printable sheet music (PDF/image) found.';

  @override
  String get svcNotification => 'Notification';

  @override
  String get svcOfflineSaved => 'Offline changes saved';

  @override
  String get svcOnlyOneMainGroup => 'There can only be one main group';

  @override
  String get svcOrgNotFound => 'Organisation not found';

  @override
  String get svcPdfDownloaded => 'PDF downloaded – please print it manually';

  @override
  String get svcPushPrompt =>
      'Do you want to turn on push notifications? You will be informed about events, checklists and important updates.';

  @override
  String get svcPushTitle => 'Push notifications';

  @override
  String get svcRemoveOrgFailed => 'Could not remove the organisation';

  @override
  String get svcRenameOrgFailed => 'Could not rename the organisation';

  @override
  String get svcRevokePublicLinkFailed => 'Could not revoke the public link';

  @override
  String get svcSaveAbsenceFailed => 'Could not save the absence';

  @override
  String get svcSaveBrandingFailed => 'Could not save the branding';

  @override
  String get svcSaveDefaultFieldsFailed => 'Could not save the default fields';

  @override
  String get svcSaveFailed => 'Could not save';

  @override
  String get svcSaveGemeindeAppFailed =>
      'Could not save the Gemeinde App settings';

  @override
  String get svcSaveOrgFieldsFailed =>
      'Could not save the organisation extra fields';

  @override
  String get svcSavePlanTemplatesFailed => 'Could not save the plan templates';

  @override
  String get svcSaveSharedFieldsFailed =>
      'Could not save the shared extra fields';

  @override
  String get svcScores => 'Sheet music';

  @override
  String get svcSearchTargetPeopleFailed =>
      'Could not search the people in the target instance';

  @override
  String get svcSendFeedbackFailed => 'Could not send the feedback';

  @override
  String get svcSendMessageFailed =>
      'Could not send the message, please try again later!';

  @override
  String get svcSendQuestionFailed => 'Could not send the question';

  @override
  String get svcShow => 'Show';

  @override
  String get svcSignUpFailed => 'Could not sign up';

  @override
  String get svcSignedUrlFailed => 'Could not create a signed URL.';

  @override
  String get svcTransferAbsencesFailed => 'Could not transfer the absences';

  @override
  String get svcTransferPersonAttendancesFailed =>
      'Could not transfer the attendance entries';

  @override
  String get svcUnassignFailed => 'Could not remove';

  @override
  String get svcUpdateAttendanceFailed => 'Could not update the attendance';

  @override
  String get svcUpdateCategoryFailed => 'Could not update the category';

  @override
  String get svcUpdateCategoryOrderFailed =>
      'Could not update the category order';

  @override
  String get svcUpdateChurchFailed => 'Could not update the church';

  @override
  String get svcUpdateConfigFailed =>
      'Could not update the configuration, please try again later.';

  @override
  String get svcUpdateEntryFailed => 'Could not update the entry';

  @override
  String get svcUpdateExtraFieldsFailed => 'Could not update the extra fields';

  @override
  String get svcUpdateFieldFailed => 'Could not update the field';

  @override
  String get svcUpdateGroupFailed => 'Could not update the group';

  @override
  String get svcUpdateRolePermissionFailed =>
      'Could not update the role permission';

  @override
  String get svcUpdateSettingsFailed => 'Could not update the settings';

  @override
  String get svcUpdateShiftFailed => 'Could not update the shift';

  @override
  String get svcUpdateTenantDataFailed => 'Could not update the instance data';

  @override
  String get svcUpdateTenantUserFailed => 'Could not update the instance user';

  @override
  String get svcUpdateTypeFailed => 'Could not update the event type';

  @override
  String get tabsDashboard => 'Dashboard';

  @override
  String get tabsEvents => 'Events';

  @override
  String get tabsMembers => 'Members';

  @override
  String get tabsMore => 'More';

  @override
  String get tabsMyEvents => 'My events';

  @override
  String get tabsOrg => 'Org';

  @override
  String get tabsOverview => 'Overview';

  @override
  String get tabsPeople => 'People';

  @override
  String get tabsSongs => 'Pieces';

  @override
  String tasksAssignedTo(Object name) {
    return 'Assigned to $name';
  }

  @override
  String get tasksAssignedToYou => 'Assigned to you';

  @override
  String tasksAssigneesSelected(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people selected',
      one: '1 person selected',
    );
    return '$_temp0';
  }

  @override
  String get tasksCreated => 'Task created';

  @override
  String get tasksDeleteConfirm => 'Delete task?';

  @override
  String get tasksDeleteFailed => 'Delete failed';

  @override
  String get tasksDeleteMessage => 'The task will be removed permanently.';

  @override
  String get tasksDeleted => 'Task deleted';

  @override
  String get tasksDescription => 'Description';

  @override
  String get tasksDescriptionOptional => 'Description (optional)';

  @override
  String get tasksDetails => 'Details';

  @override
  String get tasksDone => 'Done';

  @override
  String get tasksDoneThanks => 'Done, thanks!';

  @override
  String tasksDueLabel(Object label) {
    return 'Due $label';
  }

  @override
  String get tasksDueOn => 'Due on';

  @override
  String get tasksEnterTitle => 'Please enter a title';

  @override
  String tasksEventFrom(Object type, Object date) {
    return '$type on $date';
  }

  @override
  String get tasksFlutterAllTasks => 'All tasks';

  @override
  String get tasksFlutterEditTask => 'Edit task';

  @override
  String get tasksFlutterNewTask => 'New task';

  @override
  String get tasksFlutterNoDate => 'No date';

  @override
  String get tasksFlutterReopen => 'Reopen';

  @override
  String tasksFlutterShowAllCount(Object count) {
    return 'Show all ($count)';
  }

  @override
  String get tasksInProgress => 'In progress';

  @override
  String get tasksMarkDone => 'Mark as done';

  @override
  String get tasksMyTasks => 'My tasks';

  @override
  String get tasksNoDue => 'No due date';

  @override
  String get tasksNoPersonFound => 'No person found';

  @override
  String get tasksNobody => 'Nobody';

  @override
  String get tasksNotAssigned => 'Not assigned yet';

  @override
  String get tasksNotAvailable =>
      'This task no longer exists or you can\'t see it.';

  @override
  String tasksNotify(Object name) {
    return 'Notify $name';
  }

  @override
  String get tasksNotifyHint => 'Right away via push or Telegram';

  @override
  String tasksOpenCount(Object count) {
    return '$count open';
  }

  @override
  String get tasksOrigin => 'Origin';

  @override
  String tasksOverdueCount(Object count) {
    return '$count overdue';
  }

  @override
  String tasksOverdueLabel(Object label) {
    return 'Overdue $label';
  }

  @override
  String get tasksOverdueSuffix => '· overdue';

  @override
  String get tasksPerson => 'person';

  @override
  String get tasksPriority => 'Priority';

  @override
  String get tasksProtocol => 'Minutes';

  @override
  String get tasksReminderOther =>
      'The responsible person gets a reminder 2 days before the due date and another one if the task becomes overdue.';

  @override
  String get tasksReminderSelf =>
      'You get a reminder 2 days before the due date and another one if the task becomes overdue.';

  @override
  String get tasksResponsible => 'Responsible';

  @override
  String get tasksSaveFailed => 'Task could not be saved';

  @override
  String get tasksSaved => 'Saved';

  @override
  String get tasksSearchPerson => 'Search person';

  @override
  String get tasksStatusCompleted => 'Done';

  @override
  String get tasksStatusFailed => 'Status could not be changed';

  @override
  String get tasksStatusInProgress => 'In progress';

  @override
  String get tasksStatusOpen => 'Open';

  @override
  String get tasksTask => 'Task';

  @override
  String get tasksTitle => 'Title';

  @override
  String get tasksTopic => 'Topic';

  @override
  String get tasksWhatToDo => 'What needs to be done?';

  @override
  String get tasksWhoWhen => 'Who & by when';

  @override
  String get teachersAdd => 'Add teacher';

  @override
  String get teachersContact => 'Contact';

  @override
  String get teachersEdit => 'Edit teacher';

  @override
  String get teachersFillAll => 'Please fill in all fields...';

  @override
  String get teachersFlutterDelete => 'Delete teacher';

  @override
  String teachersFlutterDeleteConfirm(Object name) {
    return 'Do you really want to delete \"$name\"?';
  }

  @override
  String get teachersFlutterDeleted => 'Teacher deleted';

  @override
  String get teachersFlutterLoadFailed => 'Teachers could not be loaded';

  @override
  String get teachersInstruments => 'Instruments';

  @override
  String teachersPlayerCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '$count member',
    );
    return '$_temp0';
  }

  @override
  String get teachersPlayers => 'Members';

  @override
  String get teachersPrivate => 'Private teacher';

  @override
  String get teachersTitle => 'Teachers';

  @override
  String get teachersUpdate => 'Update teacher';

  @override
  String get teachersUpdated => 'Teacher updated!';

  @override
  String get teamOrgAcceptSuggestion => 'Accept suggestion';

  @override
  String get teamOrgAcceptedByLeaders => 'Accepted by the leadership';

  @override
  String get teamOrgAddTopics => 'Add topics';

  @override
  String teamOrgAllCount(Object count) {
    return 'All · $count';
  }

  @override
  String get teamOrgAllDecided => 'All suggestions have been decided.';

  @override
  String get teamOrgChange => 'Change';

  @override
  String get teamOrgChangeDate => 'Change date of this event';

  @override
  String get teamOrgChosenEvent => 'Selected event';

  @override
  String get teamOrgCreateEvent => 'Create event';

  @override
  String get teamOrgCreateTask => 'Create task';

  @override
  String get teamOrgCreateTopic => 'Create topic';

  @override
  String teamOrgDaysAgo(Object count) {
    return '$count days ago';
  }

  @override
  String get teamOrgDecisionFailed => 'Decision could not be saved';

  @override
  String get teamOrgDescPlaceholder => 'What is it about? (optional)';

  @override
  String get teamOrgDoneDisappear =>
      'Completed tasks disappear from the list after 30 days.';

  @override
  String get teamOrgDraft => 'Draft';

  @override
  String teamOrgEditedOn(Object text, Object date) {
    return '$text · changed on $date';
  }

  @override
  String get teamOrgEmptyAll =>
      'No tasks yet. Create the first one with + or directly from minutes.';

  @override
  String get teamOrgEmptyMine => 'You have no tasks. All done!';

  @override
  String get teamOrgEmptyMineAssigned =>
      'No tasks are assigned to you right now. Enjoy the calm!';

  @override
  String get teamOrgEmptyPerson => 'Nothing open here.';

  @override
  String get teamOrgFilter => 'Filter';

  @override
  String get teamOrgFlutterAnd => 'and';

  @override
  String teamOrgFlutterCreateType(Object name) {
    return 'Create $name';
  }

  @override
  String get teamOrgFlutterMember => 'Member';

  @override
  String teamOrgFlutterNewSuggestions(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new suggestions',
      one: '$count new suggestion',
    );
    return '$_temp0';
  }

  @override
  String get teamOrgGroupNone => 'No date';

  @override
  String get teamOrgGroupOverdue => 'Overdue';

  @override
  String get teamOrgGroupWeek => 'This week';

  @override
  String get teamOrgLeadersPlan =>
      'The leadership plans topics and agendas. You are not in any group with minutes & agenda.';

  @override
  String teamOrgMineCount(Object count) {
    return 'Mine · $count';
  }

  @override
  String teamOrgMinutes(Object min) {
    return '$min min';
  }

  @override
  String get teamOrgMySuggestions => 'My suggestions';

  @override
  String get teamOrgNextEvent => 'Next event';

  @override
  String get teamOrgNoHits => 'No results';

  @override
  String get teamOrgNoOpenTopics => 'No open topics. Create a new one with +.';

  @override
  String get teamOrgNoProtocolEvent =>
      'No event with minutes & agenda scheduled.';

  @override
  String teamOrgNoProtocolMatch(Object search) {
    return 'No minutes match “$search”.';
  }

  @override
  String get teamOrgNoProtocols => 'No minutes yet';

  @override
  String get teamOrgNoProtocolsHint =>
      'You write minutes directly in the event: open the event and tap “Minutes”.';

  @override
  String get teamOrgNoPublished => 'No minutes published yet';

  @override
  String get teamOrgNoPublishedHint =>
      'As soon as the leadership publishes minutes, you\'ll find them here.';

  @override
  String get teamOrgNoTopsYet => 'No topics on the agenda yet.';

  @override
  String get teamOrgNobodyAssigned => 'Nobody assigned';

  @override
  String get teamOrgNobodyResponsible => 'Nobody responsible yet';

  @override
  String get teamOrgNothingSuggested => 'You haven\'t suggested anything yet.';

  @override
  String teamOrgOpenCount(Object count) {
    return '$count open';
  }

  @override
  String get teamOrgOpenTopic => 'Open topic';

  @override
  String get teamOrgOutcomeDecided => 'Decided';

  @override
  String get teamOrgOutcomeDiscussed => 'Discussed';

  @override
  String teamOrgPersonInformed(Object name) {
    return '$name will be informed. A short reason helps.';
  }

  @override
  String get teamOrgPlanForWhich => 'Plan for which event?';

  @override
  String get teamOrgPlannedLower => 'planned';

  @override
  String get teamOrgPostponedLower => 'postponed';

  @override
  String get teamOrgProposal => 'Suggestion';

  @override
  String get teamOrgPublished => 'Published';

  @override
  String teamOrgPublishedOn(Object date) {
    return 'Published on $date';
  }

  @override
  String get teamOrgReasonOptional => 'Reason (optional)';

  @override
  String get teamOrgReject => 'Decline';

  @override
  String get teamOrgRejectSuggestion => 'Decline suggestion';

  @override
  String get teamOrgRemoveFailed => 'Topic could not be removed';

  @override
  String get teamOrgRemoveFromEvent => 'Remove from this event';

  @override
  String get teamOrgRemovedStays =>
      'Removed from the event, stays in the topic store';

  @override
  String get teamOrgReview => 'Review';

  @override
  String get teamOrgSearchProtocols => 'Search event or date';

  @override
  String get teamOrgSendSuggestion => 'Send suggestion';

  @override
  String teamOrgShowDone(Object count) {
    return 'Show completed ($count)';
  }

  @override
  String get teamOrgShowOlderDone => 'Show older completed';

  @override
  String teamOrgSince(Object date) {
    return 'since $date';
  }

  @override
  String get teamOrgSubmittedByMembers => 'Submitted by members';

  @override
  String teamOrgSubmittedOn(Object date) {
    return 'Submitted on $date';
  }

  @override
  String get teamOrgSuggestHint =>
      'Got something for the next meeting? The leadership decides whether it goes on the agenda.';

  @override
  String get teamOrgSuggestTopic => 'Suggest topic';

  @override
  String get teamOrgSuggestionAccepted => 'Accepted';

  @override
  String get teamOrgSuggestionFailed => 'Suggestion could not be sent';

  @override
  String get teamOrgSuggestionRejected => 'Declined';

  @override
  String get teamOrgSuggestionSent => 'Suggestion sent';

  @override
  String get teamOrgSuggestionWaiting => 'Pending';

  @override
  String get teamOrgSuggestions => 'Suggestions';

  @override
  String get teamOrgSuggestionsHint =>
      'Accepted suggestions go to the topic store. Whoever suggested it is informed of your decision.';

  @override
  String get teamOrgTabProtocols => 'Minutes';

  @override
  String get teamOrgTabTasks => 'Tasks';

  @override
  String get teamOrgTabTopics => 'Topics';

  @override
  String get teamOrgTasksLoadFailed => 'Tasks could not be loaded';

  @override
  String get teamOrgThePerson => 'The person';

  @override
  String get teamOrgTitle => 'Team organisation';

  @override
  String get teamOrgTitlePlaceholder => 'e.g. New music stands';

  @override
  String get teamOrgToday => 'today';

  @override
  String get teamOrgTodayCap => 'Today';

  @override
  String get teamOrgTomorrow => 'Tomorrow';

  @override
  String teamOrgTopName(Object n, Object name) {
    return 'Item $n · $name';
  }

  @override
  String get teamOrgWhichPriority =>
      'With which priority should the topic go to the topic store?';

  @override
  String get teamOrgYesterday => 'yesterday';

  @override
  String get teamsChoose =>
      'Choose which Attendix instance to show in this channel.';

  @override
  String get teamsNoAccount =>
      'No Attendix account found. Please log in to the Attendix tab first.';

  @override
  String get teamsOnlyInTeams =>
      'This page is only used inside Microsoft Teams.';

  @override
  String get teamsSaveFailed => 'Configuration could not be saved';

  @override
  String get teamsSetup => 'Set up Attendix tab';

  @override
  String get tenantRegisterAcceptTerms =>
      'Accept terms of use and privacy policy';

  @override
  String get tenantRegisterAcceptTermsToast =>
      'Please accept the terms of use and privacy policy.';

  @override
  String get tenantRegisterAccount => 'Account';

  @override
  String get tenantRegisterAlreadyRegistered =>
      'You are already registered in this instance.';

  @override
  String get tenantRegisterBirthDate => 'Date of birth';

  @override
  String get tenantRegisterBirthDateRequired =>
      'Please enter a valid date of birth.';

  @override
  String get tenantRegisterChoosePicture =>
      'Choose a profile photo (max. 15 MB)';

  @override
  String get tenantRegisterChurchNamePlaceholder => 'Name of your church';

  @override
  String get tenantRegisterChurchNameRequired =>
      'Please enter the name of your church.';

  @override
  String get tenantRegisterChurchNotListed =>
      'Church not listed? Please enter its name';

  @override
  String get tenantRegisterChurchRequired => 'Please choose a church.';

  @override
  String get tenantRegisterConfirmCode => 'Confirm code';

  @override
  String get tenantRegisterEmailAddress => 'Email address';

  @override
  String tenantRegisterFailed(Object error) {
    return 'Registration failed: $error';
  }

  @override
  String tenantRegisterFieldAccept(Object field) {
    return 'You must agree to \"$field\" to continue.';
  }

  @override
  String tenantRegisterFieldDate(Object field) {
    return 'Please enter a valid date for the field \"$field\".';
  }

  @override
  String tenantRegisterFieldNumber(Object field) {
    return 'Please enter a valid number for the field \"$field\".';
  }

  @override
  String tenantRegisterFieldRequired(Object field) {
    return 'Please fill in the field \"$field\".';
  }

  @override
  String tenantRegisterFieldValue(Object field) {
    return 'Please enter a valid value for the field \"$field\".';
  }

  @override
  String get tenantRegisterFinish => 'Complete registration';

  @override
  String get tenantRegisterFirstName => 'First name';

  @override
  String get tenantRegisterFlutterCreateChurchFailed =>
      'Error creating the church.';

  @override
  String get tenantRegisterFlutterGroupRequired => 'Group is required';

  @override
  String get tenantRegisterFlutterInvalidLink => 'Invalid registration link.';

  @override
  String get tenantRegisterFlutterLoadChurchesFailed =>
      'Error loading churches';

  @override
  String tenantRegisterFlutterLoadError(Object error) {
    return 'Error while loading: $error';
  }

  @override
  String get tenantRegisterFlutterLoadGroupsFailed => 'Error loading groups';

  @override
  String get tenantRegisterFlutterMaxSize => 'Max. 15 MB';

  @override
  String get tenantRegisterFlutterMinFiveChars => 'At least 5 characters';

  @override
  String get tenantRegisterFlutterRegisterFailedRetry =>
      'Registration failed. Please try again.';

  @override
  String get tenantRegisterFlutterRegistrationAt => 'Registration at';

  @override
  String get tenantRegisterFlutterSignInExisting =>
      'Sign in with your existing account.';

  @override
  String get tenantRegisterFlutterTermsAccept => ' accept';

  @override
  String get tenantRegisterFlutterTermsLink =>
      'Terms of use and privacy policy';

  @override
  String get tenantRegisterFlutterToLogin => 'Go to sign in';

  @override
  String get tenantRegisterHaveAccount => 'Already have an account? Click here';

  @override
  String get tenantRegisterIntro =>
      'Use this form to register for the instance shown above.';

  @override
  String get tenantRegisterInvalidLink => 'Invalid sharing link.';

  @override
  String get tenantRegisterLastName => 'Last name';

  @override
  String get tenantRegisterMoreInfo => 'Further information';

  @override
  String get tenantRegisterNameRequired =>
      'Please enter your first and last name.';

  @override
  String get tenantRegisterNoChurchFound => 'No church found.';

  @override
  String get tenantRegisterNoGroups =>
      'Registration is not possible right now: the administrator has not created any groups yet. Please try again later.';

  @override
  String get tenantRegisterNoGroupsToast =>
      'Registration not possible: no groups are available.';

  @override
  String get tenantRegisterNotListed => 'Not listed';

  @override
  String get tenantRegisterNotes => 'Notes (optional)';

  @override
  String get tenantRegisterPasswordMismatch => 'The passwords do not match.';

  @override
  String get tenantRegisterPasswordTooShort =>
      'The password must be at least 6 characters long.';

  @override
  String get tenantRegisterPersonalData => 'Personal details';

  @override
  String get tenantRegisterPhone => 'Mobile number';

  @override
  String get tenantRegisterPhoneRequired =>
      'Please enter a valid phone number.';

  @override
  String get tenantRegisterPictureFailed =>
      'Could not change the photo, please try again later';

  @override
  String get tenantRegisterPictureRequired => 'Please choose a profile photo.';

  @override
  String get tenantRegisterPictureTooLarge =>
      'The selected image is too large. Please choose an image under 15 MB.';

  @override
  String get tenantRegisterPleaseChoose => 'Please choose';

  @override
  String get tenantRegisterReplacePicture => 'Replace photo';

  @override
  String get tenantRegisterSearchChurch => 'Search church';

  @override
  String tenantRegisterSignedInAs(Object email) {
    return 'You are signed in as $email.';
  }

  @override
  String get tenantRegisterSuccessHeader => 'Registration successful';

  @override
  String get tenantRegisterSuccessJoined =>
      'Your registration was successful! You are now part of the instance.';

  @override
  String get tenantRegisterSuccessNewConfirm =>
      'Your account has been created. Please confirm your email so you can sign in. If no email arrives, please check your spam folder. After that you can sign in.';

  @override
  String get tenantRegisterSuccessNewPending =>
      'Your account has been created and is waiting for an administrator to approve it. Please confirm your email so you can sign in. If no email arrives, please check your spam folder.';

  @override
  String get tenantRegisterSuccessPending =>
      'Your registration was successful! Please wait for an administrator to approve it.';

  @override
  String get tenantRegisterTitle => 'Registration';

  @override
  String get tenantSelectFlutterCreatedAt => 'Created on';

  @override
  String get tenantSelectFlutterDangerZone => 'Danger zone';

  @override
  String get tenantSelectFlutterDeleteAllData =>
      'All data of this instance will be permanently deleted.';

  @override
  String get tenantSelectFlutterDeleteTenant => 'Delete instance';

  @override
  String get tenantSelectFlutterDeleteTenantHint =>
      'Permanently delete this group';

  @override
  String get tenantSelectFlutterDeleted => 'Instance deleted';

  @override
  String get tenantSelectFlutterDetailsLoadFailed =>
      'Error loading the instance details';

  @override
  String get tenantSelectFlutterDetailsTitle => 'Instance details';

  @override
  String get tenantSelectFlutterEmptyText =>
      'You are not assigned to any instance yet. Please contact an administrator or create a new instance.';

  @override
  String get tenantSelectFlutterEmptyTitle => 'No instances';

  @override
  String get tenantSelectFlutterEnterNameToConfirm =>
      'Please enter the name of the instance to confirm the deletion:';

  @override
  String get tenantSelectFlutterInfo => 'Information';

  @override
  String get tenantSelectFlutterLoadFailed => 'Error while loading';

  @override
  String get tenantSelectFlutterNewTenant => 'New instance';

  @override
  String get tenantSelectFlutterNoRole => 'No role';

  @override
  String get tenantSelectFlutterNotFound => 'Instance not found';

  @override
  String get tenantSelectFlutterRegion => 'Region';

  @override
  String get tenantSelectFlutterTenantSelection => 'Instance selection';

  @override
  String get tenantSelectFlutterYourRole => 'Your role';

  @override
  String get termsAcceptAfter => '.';

  @override
  String get termsAcceptAria => 'Accept terms of use and privacy policy';

  @override
  String get termsAcceptBefore => 'I accept the terms of use and have read the';

  @override
  String get termsAcceptContinue => 'Accept and continue';

  @override
  String get termsBeforeStart => 'Just before we start';

  @override
  String get termsIntro =>
      'To use Attendix, we need your one-time consent to our terms of use and privacy policy.';

  @override
  String get termsPleaseAccept =>
      'Please accept the terms of use and privacy policy.';

  @override
  String get termsPrivacy => 'privacy policy';

  @override
  String get termsRead => 'Read privacy policy & imprint';

  @override
  String get termsSafe => 'Your data is safe';

  @override
  String get termsSafeText =>
      'We only store the data needed to run the app and do not pass it on to third parties.';

  @override
  String get termsSaveFailed => 'Error saving. Please try again.';

  @override
  String get termsSessionExpired =>
      'Your session has expired. Please log in again.';

  @override
  String get termsTitle => 'Privacy & use';

  @override
  String get termsUsage => 'What is your data used for?';

  @override
  String get termsUsageText =>
      'Only to manage your attendance and for communication within your group or choir.';

  @override
  String get typeSettingsActive => 'Active';

  @override
  String get typeSettingsActiveHelper =>
      'If you disable this option, the type is no longer offered when creating attendance.';

  @override
  String get typeSettingsActiveReminders => 'Active reminders';

  @override
  String get typeSettingsAddField => 'Add field';

  @override
  String get typeSettingsAddNoteField => 'Add note field';

  @override
  String get typeSettingsAddReminder => 'Add reminder';

  @override
  String get typeSettingsAddTodo => 'Add to-do';

  @override
  String get typeSettingsAfter1Day => 'after 1 day';

  @override
  String get typeSettingsAfter2Days => 'after 2 days';

  @override
  String get typeSettingsAfter3Days => 'after 3 days';

  @override
  String get typeSettingsAfter7Days => 'after 7 days';

  @override
  String get typeSettingsAgenda => 'Agenda';

  @override
  String get typeSettingsAgendaExists => 'An agenda placeholder already exists';

  @override
  String get typeSettingsAgendaPlaceholder => 'Agenda placeholder';

  @override
  String get typeSettingsAllDay => 'All day';

  @override
  String get typeSettingsAllDayHelper =>
      'If you enable this option, attendance of this type has no time but a duration.';

  @override
  String get typeSettingsAppearance => 'Appearance';

  @override
  String get typeSettingsAttendanceTypes => 'Attendance types';

  @override
  String get typeSettingsAvailableStatus => 'Available attendance statuses';

  @override
  String get typeSettingsChecklist => 'Checklist';

  @override
  String get typeSettingsChecklistHelper =>
      'Enable the checklist to define to-dos for this type. They are added automatically to new events.';

  @override
  String get typeSettingsCircleHint =>
      'You define the circle of people as usual via relevant groups or under “Filter” with an additional field (e.g. yes/no field “Sound”). Duties count towards the attendance rate, but only for assigned people.';

  @override
  String get typeSettingsColor => 'Colour';

  @override
  String get typeSettingsColorHint =>
      'The colour only matters for the calendar (when creating attendance).';

  @override
  String get typeSettingsConfigureReminders => 'Configure reminders';

  @override
  String get typeSettingsCountForAvg => 'Count for Ø';

  @override
  String get typeSettingsCountForAvgHelper =>
      'If enabled, this type counts towards the attendance average.';

  @override
  String get typeSettingsCreateFailed => 'Error creating the attendance type';

  @override
  String get typeSettingsCreated => 'Attendance type created';

  @override
  String get typeSettingsCustom => 'Custom';

  @override
  String get typeSettingsCustomDots => 'Custom...';

  @override
  String typeSettingsDaysBeforeN(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '$count day before',
    );
    return '$_temp0';
  }

  @override
  String get typeSettingsDeadline => 'Deadline';

  @override
  String get typeSettingsDefaultDays => 'Default duration (in days)';

  @override
  String get typeSettingsDefaultStatus => 'Default attendance status';

  @override
  String get typeSettingsDeleteFailed => 'Error deleting the attendance type';

  @override
  String get typeSettingsDeleteType => 'Delete attendance type';

  @override
  String typeSettingsDeleteTypeMessage(Object name) {
    return 'Do you really want to delete the attendance type “$name”? All attendance of this type will be deleted too. This cannot be undone.';
  }

  @override
  String get typeSettingsDeleted => 'Attendance type deleted';

  @override
  String get typeSettingsDiscardChanges => 'Discard changes?';

  @override
  String get typeSettingsDiscardMessage =>
      'You have already entered data. Do you really want to discard it?';

  @override
  String get typeSettingsDutyHelper =>
      'For duties like sound engineering: a fixed number of people is assigned per event. Only those assigned are expected; everyone else in the circle is a stand-in.';

  @override
  String get typeSettingsDutyMode => 'Duty mode';

  @override
  String get typeSettingsDutyRoster => 'Duty roster';

  @override
  String get typeSettingsDutyViewActive => 'Duty roster view is active';

  @override
  String get typeSettingsEditField => 'Edit field';

  @override
  String get typeSettingsEditTodo => 'Edit to-do';

  @override
  String get typeSettingsEnableChecklist => 'Enable checklist';

  @override
  String get typeSettingsEnableLocation => 'Enable location / navigation';

  @override
  String get typeSettingsEnd => 'End';

  @override
  String get typeSettingsEnterFieldLabel => 'Please enter a field label';

  @override
  String get typeSettingsEnterItem => 'Please enter a programme item.';

  @override
  String get typeSettingsEnterName =>
      'Please enter a name for the attendance type.';

  @override
  String get typeSettingsEnterTodo => 'Please enter a text for the to-do';

  @override
  String get typeSettingsEventReminder => 'Event reminder';

  @override
  String get typeSettingsEventReminderHelper =>
      'If this option is enabled, reminders exist and notifications are on, people get an event reminder.';

  @override
  String get typeSettingsEventReminders => 'Event reminders';

  @override
  String get typeSettingsExtraFilter => 'Additional field filter';

  @override
  String get typeSettingsExtraFilterHelper =>
      'Only people with the selected field value are included when creating attendance of this type.';

  @override
  String get typeSettingsFieldLabel => 'Field label';

  @override
  String get typeSettingsFieldLabelPh => 'e.g. Bring instrument?';

  @override
  String get typeSettingsFilter => 'Filter';

  @override
  String get typeSettingsFlutterAllGroupsHint =>
      'Empty = applies to all groups';

  @override
  String get typeSettingsFlutterCreateType => 'Create type';

  @override
  String typeSettingsFlutterCreatedNamed(Object name) {
    return 'Attendance type \"$name\" created';
  }

  @override
  String get typeSettingsFlutterDeadlineLabel =>
      'Deadline (hours before, optional)';

  @override
  String get typeSettingsFlutterDeadlinePh => 'e.g. 24 for 1 day';

  @override
  String get typeSettingsFlutterDurationMinutes => 'Duration (minutes)';

  @override
  String get typeSettingsFlutterDurationPh => 'e.g. 10';

  @override
  String get typeSettingsFlutterExtraField => 'Additional field';

  @override
  String get typeSettingsFlutterExtraFilterHint =>
      'Only include players with this additional field value';

  @override
  String get typeSettingsFlutterFieldNamePh => 'e.g. warm-up, break';

  @override
  String get typeSettingsFlutterHidden => 'Hidden';

  @override
  String typeSettingsFlutterMinutes(Object minutes) {
    return '$minutes min.';
  }

  @override
  String get typeSettingsFlutterNamePh =>
      'e.g. rehearsal, concert, dress rehearsal';

  @override
  String get typeSettingsFlutterNamePhShort => 'e.g. rehearsal, concert';

  @override
  String get typeSettingsFlutterNewField => 'New field';

  @override
  String get typeSettingsFlutterNewType => 'New attendance type';

  @override
  String get typeSettingsFlutterNoTypes => 'No attendance types available';

  @override
  String get typeSettingsFlutterNotFound => 'Type not found';

  @override
  String get typeSettingsFlutterPlanHeadingPh => 'e.g. rehearsal plan';

  @override
  String get typeSettingsFlutterReorder => 'Change order';

  @override
  String get typeSettingsFlutterSaveOrderFailed =>
      'Error while saving. Please try again.';

  @override
  String get typeSettingsFlutterTodoPh => 'e.g. prepare sheet music';

  @override
  String typeSettingsFlutterTotalMinutes(Object minutes) {
    return 'Total: $minutes min.';
  }

  @override
  String get typeSettingsFlutterTypeTitle => 'Attendance type';

  @override
  String typeSettingsFlutterUsageWarning(Object count) {
    return 'Used in $count event(s). Changes affect existing entries.';
  }

  @override
  String get typeSettingsFlutterWithProgramme => 'With programme';

  @override
  String get typeSettingsFreeTextPh => 'Enter free text...';

  @override
  String get typeSettingsH12 => '12 h before';

  @override
  String get typeSettingsH24 => '24 h before';

  @override
  String get typeSettingsH48 => '48 h before';

  @override
  String get typeSettingsH6 => '6 h before';

  @override
  String get typeSettingsH72 => '72 h before';

  @override
  String get typeSettingsHideName => 'Hide name';

  @override
  String get typeSettingsHideNameHelper =>
      'If you enable this option, the name of this type is hidden in the list. Only the additional info (if any) is shown.';

  @override
  String get typeSettingsHighlight => 'Highlight';

  @override
  String get typeSettingsHighlightHelper =>
      'If you enable this option, this type is shown in bold in the list.';

  @override
  String get typeSettingsHoursBefore => 'Hours before event';

  @override
  String typeSettingsHoursBeforeN(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours before',
      one: '$count hour before',
    );
    return '$_temp0';
  }

  @override
  String typeSettingsHoursBeforeStart(Object count) {
    return '$count hour(s) before the event starts';
  }

  @override
  String get typeSettingsHoursPlaceholder => 'e.g. 12 for 12 hours before';

  @override
  String get typeSettingsHowEvery5 =>
      'Reminders are checked and sent <strong>every 5 minutes</strong>.';

  @override
  String get typeSettingsHowMax =>
      'At most <strong>3 reminders</strong> per event type.';

  @override
  String get typeSettingsHowRemaining =>
      'The reminder is sent as soon as the <strong>remaining time</strong> matches the configured value.';

  @override
  String get typeSettingsHowReminders => 'How reminders work';

  @override
  String get typeSettingsInfo => 'Info';

  @override
  String get typeSettingsInfoOptional => 'Info text (optional)';

  @override
  String get typeSettingsInfoOptionalDots => 'Info text (optional)...';

  @override
  String get typeSettingsInsertPlaceholder => 'Insert placeholder';

  @override
  String get typeSettingsLearnMore => 'Learn more';

  @override
  String get typeSettingsLocationHelper =>
      'If enabled, events of this type can have a location, shown as a navigation link in Google Maps or Apple Maps.';

  @override
  String get typeSettingsManageSongs => 'Manage pieces';

  @override
  String get typeSettingsMax3 => 'At most 3 reminders per type';

  @override
  String get typeSettingsMaxReached =>
      'Maximum of 3 reminders reached. Remove one to add a new one.';

  @override
  String get typeSettingsMinPh => 'min';

  @override
  String get typeSettingsMulti => 'Multiple choice';

  @override
  String get typeSettingsName => 'Name';

  @override
  String get typeSettingsNeededPeople => 'People needed';

  @override
  String get typeSettingsNewTodo => 'New to-do';

  @override
  String get typeSettingsNoDeadline => 'No deadline';

  @override
  String get typeSettingsNoFilter => 'No filter';

  @override
  String get typeSettingsNoReminders => 'No reminders configured';

  @override
  String get typeSettingsNoRemindersYet => 'No reminders configured yet';

  @override
  String get typeSettingsNoSignupFields => 'No sign-up fields configured';

  @override
  String get typeSettingsNoTodos => 'No to-dos yet';

  @override
  String get typeSettingsNormalView => 'No, normal view';

  @override
  String get typeSettingsNote => 'Note';

  @override
  String get typeSettingsNotePh => 'Enter note...';

  @override
  String get typeSettingsNotifyGroup => 'Notify group on cancellation';

  @override
  String get typeSettingsNotifyGroupHelper =>
      'If an assigned person cancels and the duty is understaffed, everyone in the circle gets a message.';

  @override
  String get typeSettingsOff => 'Off';

  @override
  String get typeSettingsOption => 'Option';

  @override
  String get typeSettingsOptions => 'Options';

  @override
  String get typeSettingsOptionsComma => 'Options (comma-separated)';

  @override
  String get typeSettingsOptionsPh => 'Option A, Option B, Option C';

  @override
  String get typeSettingsOrderSaved => 'Order saved';

  @override
  String get typeSettingsOrgPlanDefault =>
      'Run sheet is an organisation plan by default';

  @override
  String get typeSettingsPerformer => 'Performer';

  @override
  String get typeSettingsPerformerPh => 'Enter performer...';

  @override
  String get typeSettingsPlaceholderHint =>
      'The “Agenda” placeholder in the default run sheet decides where topics are inserted. Without it they go to the end.';

  @override
  String get typeSettingsPlanHeading => 'Run sheet heading';

  @override
  String get typeSettingsPositiveInt => 'Please enter a positive whole number';

  @override
  String get typeSettingsPostponedHelper =>
      'At the next event of this type, postponed topics are listed first when adding topics.';

  @override
  String get typeSettingsProgrammeItem => 'Programme item';

  @override
  String get typeSettingsProgrammeItemPh => 'Enter programme item...';

  @override
  String get typeSettingsProtocolAgenda => 'Minutes & agenda';

  @override
  String get typeSettingsProtocolHelper =>
      'Events of this type get an agenda in the run sheet and minutes. The relevant groups decide who belongs.';

  @override
  String get typeSettingsQuickSelect => 'Quick select';

  @override
  String get typeSettingsRelevantGroups => 'Relevant groups';

  @override
  String get typeSettingsRelevantGroupsHelper =>
      'Only the relevant groups are included when creating attendance of this type. If no group is selected, all groups are included.';

  @override
  String get typeSettingsRemindUnconfirmed => 'Remind if unconfirmed';

  @override
  String get typeSettingsReminderExists => 'This reminder already exists';

  @override
  String get typeSettingsReminders => 'Reminders';

  @override
  String typeSettingsRemindersActive(Object count) {
    return '$count reminder(s) active';
  }

  @override
  String get typeSettingsRunSheet => 'Run sheet';

  @override
  String get typeSettingsSameTime => 'At the same time';

  @override
  String get typeSettingsSavingOrder => 'Saving order...';

  @override
  String get typeSettingsSelectFieldType => 'Please select a field type';

  @override
  String get typeSettingsSelfAssign => 'Self sign-up allowed';

  @override
  String get typeSettingsSelfAssignHelper =>
      'People in the circle can take open duties themselves.';

  @override
  String get typeSettingsSignupFields => 'Sign-up fields';

  @override
  String get typeSettingsSingle => 'Single choice';

  @override
  String get typeSettingsSongPlaceholder => 'Piece placeholder';

  @override
  String typeSettingsSongPlaceholderN(Object n) {
    return 'Piece placeholder $n';
  }

  @override
  String get typeSettingsSongsHelper =>
      'If you enable this option, you can add pieces when creating attendance of this type; they are relevant for upcoming rehearsals and automatically included in the rehearsal plan.';

  @override
  String get typeSettingsStart => 'Start';

  @override
  String get typeSettingsStartAllDay =>
      'Start time of the run sheet for all-day events';

  @override
  String get typeSettingsStartShort => 'Start';

  @override
  String get typeSettingsSuggestPostponed => 'Suggest postponed topics';

  @override
  String get typeSettingsTenantNameBefore => 'Instance name before pieces';

  @override
  String get typeSettingsTenantNameHelper =>
      'If enabled, the instance name is shown before every piece in the run sheet.';

  @override
  String get typeSettingsText => 'Text';

  @override
  String get typeSettingsTimesHint =>
      'The times can be adjusted individually in each attendance later';

  @override
  String get typeSettingsTitleHelper =>
      'This title is shown when exporting a run sheet. If there is type info, it is shown in brackets after it (e.g. Rehearsal plan (Cantata rehearsal)).';

  @override
  String get typeSettingsTodoPlaceholder => 'Enter to-do text...';

  @override
  String get typeSettingsTodoTextPh => 'To-do text...';

  @override
  String get typeSettingsTopicMinutes => 'Default duration per topic (min.)';

  @override
  String get typeSettingsTopicsHere => 'Topics are inserted here';

  @override
  String get typeSettingsTwoOptions => 'Please enter at least 2 options';

  @override
  String get typeSettingsTwoStatus =>
      'Please select at least two available statuses.';

  @override
  String get typeSettingsType => 'Type';

  @override
  String get typeSettingsTypes => 'Types';

  @override
  String get typeSettingsTypesIntro =>
      'Manage your own attendance types. You can set individual names, a default status, rehearsal templates and start and end times, and configure attendance for specific groups only.';

  @override
  String get typeSettingsUpdate => 'Update';

  @override
  String get typeSettingsUpdateFailed => 'Error updating the attendance type';

  @override
  String get typeSettingsUpdated => 'Attendance type updated';

  @override
  String get typeSettingsUrgentHelper =>
      'One urgent push to everyone in the circle and the leadership.';

  @override
  String get typeSettingsUrgentIfOpen => 'Urgent if still open';

  @override
  String get typeSettingsUseDutyView => 'Use duty roster view?';

  @override
  String get typeSettingsUseDutyViewMessage =>
      'Are duties the norm for you? Then “My events” shows everyone in the duty team their duties, open duties and numbers instead of the attendance rate first. You can change this any time under More → Settings.';

  @override
  String get typeSettingsUseIt => 'Yes, use it';

  @override
  String get typeSettingsValidHours =>
      'Valid values: 0–168 hours (max. 1 week before)';

  @override
  String get typeSettingsValue => 'Value';

  @override
  String get typeSettingsViewFailed => 'Could not switch the view';

  @override
  String get typeSettingsYesNo => 'Yes / No';

  @override
  String get usageActive7 => 'Active (7d)';

  @override
  String get usageActiveTenants => 'Active instances';

  @override
  String get usageDays30 => '30 days';

  @override
  String get usageDays7 => '7 days';

  @override
  String get usageDays90 => '90 days';

  @override
  String get usageDevices => 'Devices';

  @override
  String get usageDistribution => 'Event distribution';

  @override
  String get usageEventsPerDay => 'Events per day';

  @override
  String get usageNoEvents => 'No events in the selected period.';

  @override
  String get usageTitle => 'Usage dashboard';

  @override
  String get usageTopEvent => 'Top event';

  @override
  String get usageTopEvents => 'Top events';

  @override
  String get usageTopTenants => 'Top instances';

  @override
  String get usageTotalEvents => 'Total events';

  @override
  String voiceLeaderFlutterMemberCount(Object count) {
    return '$count members';
  }

  @override
  String voiceLeaderFlutterMoreCount(Object count) {
    return '+$count more';
  }

  @override
  String get voiceLeaderFlutterNoGroup =>
      'You are not assigned to a section yet.';

  @override
  String get voiceLeaderFlutterVoiceGroup => 'Section';

  @override
  String get voiceLeaderLoadFailed => 'Error loading the group members.';

  @override
  String get voiceLeaderMyVoice => 'My section';

  @override
  String get voiceLeaderNoContact => 'No contact details';

  @override
  String get voiceLeaderNoMembers => 'No members found in your section.';

  @override
  String get voiceLeaderNoProfile => 'No member profile found.';

  @override
  String get voiceLeaderProfilePicture => 'Profile picture';

  @override
  String get voiceLeaderSfShort => 'SL';

  @override
  String get voiceLeaderUpcomingAbsences => 'Upcoming absences:';

  @override
  String get welcomeTourBack => 'Back';

  @override
  String get welcomeTourDoneBody => 'Enjoy the new app!';

  @override
  String get welcomeTourDoneTipFeedback =>
      'Missing something? “Send feedback” reaches us directly.';

  @override
  String get welcomeTourDoneTipHelp =>
      'Answers to your questions are under “More” › “Help”.';

  @override
  String get welcomeTourDoneTipReopen =>
      'You can find the tour again at any time under “More” › “Tour of the app”.';

  @override
  String get welcomeTourDoneTitle => 'All set';

  @override
  String get welcomeTourEventsBody =>
      '“My events” and “Events” are now one. Under “Events” you find “Upcoming” and “Past” and answer right in the list.';

  @override
  String get welcomeTourEventsBodyLead =>
      'Under “Events” you find “Upcoming” and “Past”. This is where you create new events, and inside an event you take attendance.';

  @override
  String get welcomeTourEventsBodyParent =>
      'Under “Events” you see your children’s events and sign them in or out there.';

  @override
  String get welcomeTourEventsTipAbsence =>
      'Away for longer? Enter it once under “More” › “Report absence”.';

  @override
  String get welcomeTourEventsTipPlans =>
      'Run sheets without an event are there too, under “Run sheets”.';

  @override
  String get welcomeTourEventsTitle => 'All events in one tab';

  @override
  String get welcomeTourFinish => 'Let’s go';

  @override
  String get welcomeTourFreshBody =>
      'In one minute we’ll show you where to find things.';

  @override
  String get welcomeTourFreshEyebrow => 'Welcome to Attendix';

  @override
  String get welcomeTourFreshTitle => 'Great to have you here';

  @override
  String get welcomeTourGroupsBody =>
      'Tap the group name at the top of every main page. Everything the app shows always belongs to the group currently selected.';

  @override
  String get welcomeTourGroupsTitle => 'Switch groups with one tap';

  @override
  String get welcomeTourManageBody =>
      'You find it under “More” and, on the phone, via the slider icon at the top right of “Today”. Its search finds every setting.';

  @override
  String get welcomeTourManageTip =>
      'Some things now sit where you need them: approvals in the “Members” tab, export and certificates in “Insights”.';

  @override
  String welcomeTourManageTitle(Object name) {
    return 'Administration is now called “$name”';
  }

  @override
  String get welcomeTourMoreAbsence => 'Report absence';

  @override
  String get welcomeTourMoreAppearance => 'Colour themes and dark mode';

  @override
  String get welcomeTourMoreAssistant => 'Chat assistant: just ask';

  @override
  String get welcomeTourMoreBody =>
      'This is where everything that only concerns you lives, for example:';

  @override
  String get welcomeTourMoreCalendar => 'Subscribe to events in your calendar';

  @override
  String get welcomeTourMoreNotifications => 'Notifications per group';

  @override
  String get welcomeTourMorePractice => 'Metronome and tuner';

  @override
  String get welcomeTourMoreTitle => 'There’s new stuff under “More”';

  @override
  String get welcomeTourMovedBody =>
      'Faster, tidier and the same on every device. Everything important is still there, some things have a new place.';

  @override
  String get welcomeTourMovedEyebrow => 'Welcome to the new app';

  @override
  String get welcomeTourMovedPointData =>
      'Your groups, events, pieces and data have moved with you. You don’t need to do anything.';

  @override
  String get welcomeTourMovedPointDevices =>
      'New: Attendix is now also available as a Windows app. The app also runs on iPhone, iPad, Android, Mac and in the browser.';

  @override
  String get welcomeTourMovedPointTour =>
      'In one minute we’ll show you what has changed the most.';

  @override
  String get welcomeTourMovedTitle => 'Attendix has been completely rebuilt';

  @override
  String get welcomeTourNext => 'Next';

  @override
  String welcomeTourProgress(Object current, Object total) {
    return 'Step $current of $total';
  }

  @override
  String get welcomeTourReopen => 'Tour of the app';

  @override
  String get welcomeTourReopenHint => 'The biggest changes in one minute';

  @override
  String get welcomeTourSkip => 'Skip';

  @override
  String get welcomeTourStart => 'Start the tour';

  @override
  String get welcomeTourTodayBody =>
      'Instead of the dashboard you see your next event right away and accept or decline it with one tap.';

  @override
  String get welcomeTourTodayBodyLead =>
      'Instead of the dashboard you see the next event, who has accepted and what needs your attention right now.';

  @override
  String get welcomeTourTodayTipBell =>
      'The bell at the top right holds your notifications.';

  @override
  String get welcomeTourTodayTipCustomize =>
      'At the very bottom, “Customize Today” lets you choose what you see on “Today”.';

  @override
  String get welcomeTourTodayTitle => '“Today” is your start page';

  @override
  String get windowsAppAdDownload => 'Download now';

  @override
  String get windowsAppAdMessage =>
      'Get the Windows app: its own window with an entry in the Start menu, and you open scores directly in Sibelius or Word. The installer needs no administrator rights.';

  @override
  String get windowsAppAdTitle => 'Attendix is now available for Windows';

  @override
  String get windowsAppMeDownload => 'Download Windows app';
}
