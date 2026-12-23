// Help articles that describe navigation in the wording of the redesigned UI
// (Heute, Termine, Mitglieder, Werke, Ich). They replace the base article with
// the same id. Edited by hand; tool/help/build_help.mjs does not touch this
// file.

import 'help_models.dart';

/// Redesign overrides (German) by article id.
const Map<String, HelpArticleTranslation> redesignHelpArticles = {
  "settings-notifications": HelpArticleTranslation(
    title: "Benachrichtigungen einrichten",
    keywords: ["push", "telegram", "benachrichtigungen", "je gruppe", "pro gruppe", "gruppe stumm", "stummschalten", "erinnerungen", "mitteilungen"],
    body: "Unter „Mehr“ › „Benachrichtigungen“ stellst du ein, ob und wie du benachrichtigt wirst. Unter „Wie“ wählst du Push und auf Wunsch Telegram (über den @attendix_bot).\n\nUnter „Für mich“ legst du fest, wofür du Nachrichten bekommst, z. B. „Mitteilungen“ (Nachrichten der Leitung), „Terminerinnerungen“, „Dienste“ (nur wenn es beim [[Dienst-Modus]] Dienste gibt) oder „Geburtstage“. [[Administrator|Admins]] und [[Verantwortlicher|Verantwortliche]] sehen außerdem „Als Leitung“ mit Abmeldungen, Zusagen, neuen Registrierungen und [[Kritische Person|Problemfällen]].\n\n**Mehrere Gruppen:** Bist du in mehr als einer Gruppe, wählst du unter „Einstellungen für“ eine Gruppe. Die Schalter darunter gelten nur für diese Gruppe. So bekommst du zum Beispiel aus dem Chor alle Erinnerungen, aus dem Orchester nur Mitteilungen. Mit „Benachrichtigungen aus dieser Gruppe“ schaltest du eine Gruppe ganz stumm. „App-Updates“ steht unter „Für alle Gruppen“, weil es nicht zu einer Gruppe gehört.",
  ),
  "plan-copy-from-event": HelpArticleTranslation(
    title: "Ablauf von einem früheren Termin übernehmen",
    keywords: ["kopieren", "übernehmen", "letzte probe", "letztes mal", "wie letzte woche", "vorheriger termin", "ablauf kopieren", "plan kopieren", "duplizieren", "wiederverwenden", "einsingen"],
    body: "Läuft eine Probe meistens gleich ab, musst du den [[Ablaufplan]] nicht jedes Mal neu bauen. Du übernimmst einfach den Ablauf eines früheren Termins und änderst danach nur, was anders ist, zum Beispiel wer das Einsingen macht.\n\n**So geht's:** Öffne unter „Termine“ den Termin, für den du planst, und dort den Reiter „Programm“. Tippe neben „Ablauf“ auf „Bearbeiten“, dann oben auf ••• und auf **„Ablauf von anderem Termin übernehmen“**. Du siehst die früheren Termine derselben Art, die schon einen Ablauf haben, der neueste steht oben. Tippe auf einen davon.\n\nIst der Ablauf noch leer, bietet der Reiter „Programm“ den letzten Termin auch direkt an („Wie Termin am …“).\n\n**Was übernommen wird:** alle Programmpunkte mit Dauer, Ausführung, Info-Text, Werken und Programmblöcken sowie die Startzeit. Themen der Tagesordnung (TOPs) gehören zu ihrem Termin und werden nicht kopiert.\n\n**Vorhandener Ablauf:** Steht im Termin schon etwas, fragt die App vorher, ob der Ablauf ersetzt werden soll. Der frühere Termin bleibt unverändert.\n\nDanach ist der Ablauf ganz normal bearbeitbar: Tippe auf einen Punkt, um zum Beispiel die Ausführung zu ändern.",
  ),
  "gs-navigation": HelpArticleTranslation(
    title: "Wie ist die App aufgebaut?",
    keywords: ["tabs", "navigation", "menü", "übersicht", "reiter", "heute", "ich", "verwaltung", "wo finde ich", "einstellungen"],
    body: "Auf dem Handy stehen unten bis zu fünf Reiter. Welche du siehst, hängt von deiner [[Rolle]] ab. Am Computer und auf dem Tablet im Querformat stehen sie in einer Seitenleiste links (siehe „Seitenleiste auf Tablet und Computer“).\n\n- **Heute**: der nächste Termin. Die Leitung sieht dort die Rückmeldungen und was ihre Aufmerksamkeit braucht, zum Beispiel neue Anmeldungen. Mitglieder sagen dort zu oder ab. Oben rechts ist die Glocke mit deinen Benachrichtigungen.\n- **Termine**: Die Leitung sieht alle Termine der Gruppe, legt neue an und erfasst die Anwesenheit. Mitglieder sehen ihre eigenen Termine.\n- **Mitglieder**: die Personen der Gruppe mit ihren [[Stammdaten]].\n- **Werke**: die Notenbibliothek der Gruppe.\n- **Ich**: alles zu dir, zum Beispiel Abwesenheit eintragen, Benachrichtigungen, Darstellung, Sprache, Hilfe und dein Konto.\n\n**Wo finde ich was?**\n- Die Einstellungen der Gruppe stehen unter „Mehr“ › „Verwaltung“ (nur [[Administrator]] und [[Verantwortlicher]]). Die Verwaltung ist in Bereiche geteilt: Mitglieder, Zugänge und Rechte, Termine, Auswertung und Mitteilungen, Gruppe und Organisation.\n- Die Gruppe wechselst du unter „Mehr“ › „Meine Gruppen“.\n- Ausloggen und Passwort ändern stehen unter „Mehr“ › „Konto“.",
  ),
  "gs-side-panel": HelpArticleTranslation(
    title: "Seitenleiste auf Tablet und Computer",
    keywords: ["seitenleiste", "sidepanel", "sidebar", "menü", "navigation", "tablet", "ipad", "computer", "abmelden", "ausloggen", "tabbar", "leitung", "persönlich"],
    body: "Am Computer und auf dem Tablet im Querformat ersetzt eine Seitenleiste links die Reiter unten. Welche Einträge du siehst, hängt von deiner [[Rolle]] ab.\n\n- **Oben** steht die aktuelle [[Instanz|Gruppe]]. Tippe darauf, um die Gruppe zu wechseln.\n- **Übersicht**: dieselben Bereiche wie die Reiter am Handy, also Heute, Termine, Mitglieder und Werke.\n- **Leitung** (nur [[Administrator]] und [[Verantwortlicher]]): Auswertung, Mitteilungen und Verwaltung.\n- **Persönlich**: „Mehr“, „Team“ (wenn die [[Teamorganisation]] eingeschaltet ist) und die Hilfe.\n- **Eine Zahl an „Mitglieder“** zeigt der Leitung, wie viele neue Anmeldungen auf die Freigabe warten.\n\nDie Glocke mit deinen Benachrichtigungen ist oben rechts auf „Heute“. Ausloggen kannst du dich unter „Mehr“ › „Konto“.\n\nHältst du ein Tablet hochkant, stehen die Bereiche als schmale Leiste mit Symbolen am linken Rand. Auf dem Handy bleiben die Reiter unten.",
  ),
  "gs-switch-instance": HelpArticleTranslation(
    title: "Zwischen mehreren Gruppen wechseln",
    keywords: ["instanz wechseln", "gruppe wechseln", "verein wechseln", "mehrere vereine", "mehrere gruppen", "meine gruppen"],
    body: "Wenn dein Konto zu mehreren [[Instanz|Gruppen]] gehört (z. B. weil du in mehreren Vereinen aktiv bist), wechselst du unter „Mehr“ › „Meine Gruppen“: Tippe auf die Gruppe, die du öffnen möchtest. Am Computer geht das auch oben in der Seitenleiste: Tippe auf den Namen der Gruppe und wähle eine andere aus.\n\nAlle angezeigten Daten (Personen, Termine, Werke) gehören immer nur zur aktuell gewählten Gruppe.",
  ),
  "settings-switch-instance": HelpArticleTranslation(
    title: "Gruppe wechseln, favorisieren oder löschen",
    keywords: ["instanz wechseln", "gruppe wechseln", "instanz löschen", "gruppe löschen", "verein löschen", "favorit", "beitreten", "neue gruppe"],
    body: "Unter „Mehr“ › „Meine Gruppen“ siehst du alle [[Instanz|Gruppen]], zu denen dein Konto gehört. Ein Tipp auf eine Gruppe wechselt dorthin.\n\nÜber „Gruppen verwalten“ öffnest du die Seite „Gruppen“. Neben jeder Gruppe öffnet das Symbol mit den drei Punkten weitere Aktionen:\n- **Details**: deine Rolle und Angaben zur Gruppe.\n- **Als Favorit markieren**: Die Gruppe wird beim Öffnen der App bevorzugt gewählt.\n- **Gruppe löschen**: nur als [[Administrator]]. Du bestätigst mit dem vollständigen Namen der Gruppe, weil sich das Löschen nicht rückgängig machen lässt. Die geöffnete Gruppe kannst du auch ganz unten unter „Mehr“ › „Verwaltung“ mit „Gruppe löschen“ löschen.\n\nUnter „Weitere Gruppe“ trittst du mit einem Einladungslink einer Gruppe bei oder gründest eine neue. Mit „Gruppe nach der Anmeldung wählen“ fragt die App nach jeder Anmeldung, welche Gruppe du öffnen möchtest.",
  ),
  "other-dashboard": HelpArticleTranslation(
    title: "Heute (Startseite)",
    keywords: ["übersicht", "startseite", "heute", "dashboard", "geburtstag", "geburtstage", "nächster termin", "aufmerksamkeit", "glocke"],
    body: "„Heute“ ist die Startseite. Sie zeigt, was als Nächstes ansteht.\n\n**Für die Leitung** ([[Administrator]], [[Verantwortlicher]] und [[Helfer]]):\n- **Nächster Termin** mit den Rückmeldungen (zugesagt, entschuldigt, kommt später, offen) und „Anwesenheit erfassen“.\n- **Braucht deine Aufmerksamkeit**: neue Anmeldungen, [[Kritische Person|Problemfälle]], Termine ohne erfasste Anwesenheit und Abmeldungen für den nächsten Termin. Ein Tipp auf eine Zeile führt direkt dorthin.\n- **Anstehende Geburtstage** mit den Namen.\n\n**Für Mitglieder**: der nächste Termin mit deiner Antwort. Du sagst dort zu, meldest dich ab oder kündigst an, dass du später kommst.\n\nOben rechts ist die Glocke mit deinen Benachrichtigungen. Ein Punkt zeigt, dass es neue gibt. Die aktuellen Werke der nächsten Termine stehen im Reiter „Werke“ unter „Aktuell“.",
  ),
};

/// Redesign overrides (English) by article id.
const Map<String, HelpArticleTranslation> redesignHelpArticlesEn = {
  "settings-notifications": HelpArticleTranslation(
    title: "Setting up notifications",
    keywords: ["push", "telegram", "notifications", "per group", "mute group", "reminders", "announcements"],
    body: "Under “More” › “Notifications” you choose whether and how you are notified. Under “How” you pick push and, if you like, Telegram (via @attendix_bot).\n\nUnder “For me” you decide what you get notified about, e.g. “Announcements” (messages from the leaders), “Event reminders”, “Duties” (only when the [[Dienst-Modus|duty mode]] has duties) or “Birthdays”. [[Administrator|Admins]] and [[Verantwortlicher|responsible persons]] also see “As a leader” with sign-outs, sign-ins, new registrations and [[Kritische Person|problem cases]].\n\n**Several groups:** If you are in more than one group, pick a group under “Settings for”. The switches below apply to that group only. That way you can get every reminder from the choir but only announcements from the orchestra. “Notifications from this group” mutes a group completely. “App updates” is under “For all groups” because it does not belong to a group.",
  ),
  "plan-copy-from-event": HelpArticleTranslation(
    title: "Copy the run sheet from an earlier event",
    keywords: ["copy", "take over", "last rehearsal", "last time", "like last week", "previous event", "copy run sheet", "copy plan", "duplicate", "reuse", "warm-up"],
    body: "If a rehearsal usually runs the same way, you don't have to build the [[Run sheet|run sheet]] from scratch each time. Just copy the schedule of an earlier event and then change only what is different, for example who leads the warm-up.\n\n**How it works:** Under \"Events\", open the event you are planning and its \"Program\" tab. Tap \"Edit\" next to the schedule, then ••• at the top and **\"Copy run sheet from another event\"**. You see the earlier events of the same type that already have a run sheet, with the newest one at the top. Tap one of them.\n\nIf the run sheet is still empty, the \"Program\" tab also offers the last event directly.\n\n**What is copied:** all programme items with duration, leader, info text, pieces and programme blocks, plus the start time. Agenda topics belong to their event and are not copied.\n\n**Existing run sheet:** If the event already has items, the app asks first whether to replace them. The earlier event stays unchanged.\n\nAfterwards the run sheet can be edited as usual: tap an item to change its leader, for example.",
  ),
  "gs-navigation": HelpArticleTranslation(
    title: "How is the app structured?",
    keywords: ["tabs", "navigation", "menu", "overview", "today", "me", "administration", "where do i find", "settings"],
    body: "On the phone there are up to five tabs at the bottom. Which ones you see depends on your [[Rolle|role]]. On a computer and on a tablet in landscape they are in a sidebar on the left (see “Sidebar on tablet and computer”).\n\n- **Today**: the next event. Leaders see the responses there and what needs their attention, for example new registrations. Members accept or decline there. The bell with your notifications is at the top right.\n- **Events**: Leaders see all events of the group, create new ones and record attendance. Members see their own events.\n- **Members**: the people of the group with their [[Stammdaten|master data]].\n- **Works**: the group's sheet music library.\n- **Me**: everything about you, for example reporting an absence, notifications, appearance, language, help and your account.\n\n**Where do I find what?**\n- The group's settings are under “More” › “Administration” (only [[Administrator|administrators]] and [[Verantwortlicher|responsible persons]]). It is divided into areas: Members, Access and permissions, Events, Statistics and messages, Group and organisation.\n- You switch group under “More” › “My groups”.\n- Log out and change password are under “More” › “Account”.",
  ),
  "gs-side-panel": HelpArticleTranslation(
    title: "Sidebar on tablet and computer",
    keywords: ["sidebar", "side panel", "menu", "navigation", "tablet", "ipad", "computer", "log out", "tab bar", "leadership", "personal"],
    body: "On a computer and on a tablet in landscape a sidebar on the left replaces the tabs at the bottom. Which entries you see depends on your [[Rolle|role]].\n\n- **At the top** is the current [[Instanz|group]]. Tap it to switch group.\n- **Overview**: the same areas as the tabs on the phone: Today, Events, Members and Works.\n- **Leadership** (only [[Administrator|administrators]] and [[Verantwortlicher|responsible persons]]): Insights, Announcements and Administration.\n- **Personal**: “More”, “Team” (if [[Teamorganisation|team organisation]] is switched on) and Help.\n- **A number at “Members”** shows leaders how many new registrations are waiting for approval.\n\nThe bell with your notifications is at the top right of “Today”. You log out under “More” › “Account”.\n\nIf you hold a tablet upright, the areas are a narrow bar with icons on the left edge. On the phone the tabs stay at the bottom.",
  ),
  "gs-switch-instance": HelpArticleTranslation(
    title: "Switching between several groups",
    keywords: ["switch instance", "switch group", "several clubs", "several groups", "my groups"],
    body: "If your account belongs to several [[Instanz|groups]] (e.g. because you are active in several clubs), you switch under “More” › “My groups”: tap the group you want to open. On a computer you can also do this at the top of the sidebar: tap the group's name and choose another one.\n\nAll data shown (people, events, works) always belongs to the currently selected group only.",
  ),
  "settings-switch-instance": HelpArticleTranslation(
    title: "Switch, favourite or delete a group",
    keywords: ["switch instance", "switch group", "delete instance", "delete group", "favourite", "join", "new group"],
    body: "Under “More” › “My groups” you see all [[Instanz|groups]] your account belongs to. Tapping a group switches to it.\n\n“Manage groups” opens the “Groups” page. Next to each group the three dots open more actions:\n- **Details**: your role and information about the group.\n- **Mark as favourite**: the group is preferred when the app opens.\n- **Delete group**: only as an [[Administrator|administrator]]. You confirm with the full name of the group, because deleting cannot be undone. You can also delete the open group at the very bottom of “More” › “Administration” with “Delete group”.\n\nUnder “Another group” you join a group with an invitation link or start a new one. With “Choose group after signing in” the app asks after every sign-in which group you want to open.",
  ),
  "other-dashboard": HelpArticleTranslation(
    title: "Today (start page)",
    keywords: ["overview", "start page", "today", "dashboard", "birthday", "birthdays", "next event", "attention", "bell"],
    body: "“Today” is the start page. It shows what is coming up next.\n\n**For leaders** ([[Administrator|administrators]], [[Verantwortlicher|responsible persons]] and [[Helfer|helpers]]):\n- **Next event** with the responses (accepted, excused, coming later, open) and “Record attendance”.\n- **Needs your attention**: new registrations, [[Kritische Person|problem cases]], events without recorded attendance and sign-outs for the next event. Tapping a row takes you straight there.\n- **Upcoming birthdays** with the names.\n\n**For members**: the next event with your answer. You accept there, sign out or say that you will come later.\n\nThe bell with your notifications is at the top right. A dot shows that there are new ones. The current works of the next events are in the “Works” tab under “Current”.",
  ),
};
