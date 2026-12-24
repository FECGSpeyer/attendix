// Help articles of features that exist only in the Flutter app (not in the
// Ionic content that help_content.dart is generated from). Edited by hand;
// tool/help/build_help.mjs does not touch this file.

import 'help_content.dart';
import 'help_content_en.dart';
import 'help_models.dart';

const List<HelpArticle> appHelpArticles = [
  HelpArticle(
    id: "new-app-tour",
    title: "Die neue App: Was ist anders, und wo finde ich was?",
    categoryId: "getting-started",
    keywords: [
      "neue app", "neu", "umzug", "umstieg", "update", "rundgang", "tour", "einführung", "willkommen",
      "dashboard", "heute", "meine termine", "termine", "verwaltung", "mein orchester", "mein chor",
      "meine gruppe", "gruppe wechseln", "mehr", "was ist neu", "geändert", "wo ist",
    ],
    body: "Attendix ist komplett neu gebaut. Deine Gruppen, Termine, Werke und Daten sind mit umgezogen, du musst nichts tun. Beim ersten Start zeigt dir die App einen kurzen Rundgang mit den größten Änderungen. Du findest ihn jederzeit wieder unter „Mehr“ › „Rundgang durch die App“.\n\n**Die größten Änderungen:**\n- **„Heute“ statt Dashboard:** Die Startseite zeigt deinen nächsten Termin, und du sagst mit einem Tipp zu oder ab. Oben rechts liegt die Glocke mit deinen Benachrichtigungen. Als Leitung siehst du, wer zugesagt hat und was deine Aufmerksamkeit braucht, und bestimmst über „Heute anpassen“, was auf „Heute“ steht.\n- **Ein Reiter für alle Termine:** „Meine Termine“ und „Termine“ sind jetzt eins. Unter „Termine“ gibt es „Kommend“ und „Vergangen“, du antwortest direkt in der Liste. Länger weg? Trag es einmal unter „Mehr“ › „Abwesenheit eintragen“ ein.\n- **Die Verwaltung heißt jetzt „Mein Orchester“** (im Chor „Mein Chor“, sonst „Meine Gruppe“). Du findest sie unter „Mehr“ und auf dem Handy über das Regler-Symbol oben rechts auf „Heute“. Die Suche dort findet jede Einstellung, auch die, die jetzt an anderer Stelle sitzen, zum Beispiel Freigaben im Reiter „Mitglieder“ oder Export und Urkunden in der „Auswertung“.\n- **Gruppe wechseln:** Tippe oben auf jeder Hauptseite auf den Namen der Gruppe.\n- **Unter „Mehr“** liegt alles, was nur dich betrifft: Abwesenheit, Benachrichtigungen je Gruppe, Kalender-Abo, Darstellung mit Farbwelten und Dunkelmodus und, wenn eingeschaltet, der Chat-Assistent sowie Metronom und Stimmgerät.\n\n**Auf jedem Gerät:** Die App läuft auf iPhone, iPad, Android, Mac und neu auch unter Windows (siehe „Attendix auf dem Computer“) und im Browser. Auf Tablet und Computer steht links eine Seitenleiste statt der Reiter unten.\n\nFehlt dir etwas oder klemmt etwas? Schreib uns über „Mehr“ › „Feedback geben“.",
  ),
  HelpArticle(
    id: "set-assistant",
    title: "Chat-Assistent: fragen, an- oder abmelden und Termine per Chat",
    categoryId: "settings",
    keywords: [
      "assistent", "chat", "ki", "ai", "künstliche intelligenz", "fragen", "frag", "anwesenheit", "quote",
      "statistik", "wer kommt", "nächster termin", "geburtstag", "werk", "zuletzt gesungen", "chatbot",
      "abmelden", "anmelden", "status", "abwesenheit", "urlaub", "verspätung", "rückgängig",
      "termin anlegen", "termine anlegen", "verschieben", "werke", "grund",
      "aufgabe", "aufgaben", "dienst", "schicht", "dienst übernehmen", "person anlegen", "neues mitglied",
      "mitteilung", "erinnerung", "erinnern", "entwurf",
      "eltern", "kind", "kinder", "kind abmelden", "spracheingabe", "sprache", "mikrofon", "diktieren",
    ],
    body: "Mit dem Chat-Assistenten stellst du Fragen in eigenen Worten, statt dich durch Listen zu klicken, und meldest dich mit einem Satz an oder ab. Du findest ihn als farbige Karte ganz oben unter „Mehr“, sobald ein [[Administrator]] ihn für deine [[Instanz]] eingeschaltet hat. Er ist noch in der Beta.\n\n**Das kannst du fragen:**\n- „Wie war meine Anwesenheit in den letzten 3 Monaten?“\n- „Wie oft war Jonas dieses Jahr da?“, „Wie war Jonas bei Vorträgen?“ oder „Wie ist die Quote im Tenor?“ (nur [[Administrator]], [[Verantwortlicher]] und [[Beobachter]], wie die Prozente in der Personenliste)\n- „Wer kommt am Sonntag?“, „Wer war letzten Sonntag da?“ oder „Wer hat sich für Mittwoch noch nicht gemeldet?“ (nur Leitung und [[Helfer]]; wer in der Anwesenheit nur die eigene Gruppe sieht, sieht auch hier nur sie)\n- „Wann ist die nächste Probe?“ (für Mitglieder über alle Instanzen mit eingeschaltetem Assistenten)\n- „Wer hat diesen Monat Geburtstag?“ (nur [[Administrator]] und [[Verantwortlicher]], wie auf „Heute“)\n- „Wann haben wir ‚Großer Gott‘ zuletzt gesungen?“ (nicht für [[Elternteil|Eltern]])\n- „Wie melde ich mich ab?“ (zeigt passende Hilfeartikel)\n\n**Das kannst du ändern:**\n- Dich selbst an- oder abmelden oder eine Verspätung melden: „Melde mich für Sonntag ab, ich bin krank“, „Ich komme Mittwoch später, Stau“, „Melde mich nächste Woche überall ab“. Für Entschuldigt und Verspätung braucht der Chat einen Grund, wie beim Abmelden in der App; fehlt er, fragt er danach. Das gilt für alle deine [[Instanz|Instanzen]], in denen der Assistent eingeschaltet ist, wie in der Übersicht. Es gelten dieselben Regeln wie unter „Meine Termine“ (Anmeldefrist, Anmeldefelder), und die Leitung der jeweiligen Instanz bekommt wie gewohnt Bescheid.\n- Eine geplante Abwesenheit eintragen: „Ich bin vom 3. bis 10. März im Urlaub“, wenn deine Rolle das darf.\n- Als Leitung oder [[Helfer]] den Status anderer setzen: „Jonas und Marie waren am Mittwoch da“, „Tenor am Sonntag entschuldigt, Chorfreizeit“, für dieselben Personen wie auf der Terminseite. Nur [[Administrator]] und [[Verantwortlicher]] tragen auch Abwesenheiten anderer ein: „Lena ist bis Ende Januar im Ausland“.\n- Als [[Elternteil|Eltern]] deine Kinder an- oder abmelden: „Melde Lena für Sonntag ab, sie ist krank“ oder „Meine Kinder kommen Mittwoch später, Arzttermin“. Das geht nur für deine eigenen Kinder und nur für ihre kommenden Termine, mit denselben Regeln wie im Elternbereich. Auch hier braucht Entschuldigt oder Verspätung einen Grund, und die Leitung bekommt wie gewohnt Bescheid.\n\n**Termine (wer Termine anlegen oder bearbeiten darf):**\n- Termine anlegen: „Leg jeden Mittwoch im Dezember eine Probe um 19:30 an“. Höchstens 20 auf einmal, ab heute bis 6 Monate voraus. An Tagen, die schon einen Termin dieses Typs haben, legt er keinen zweiten an. Gibt es mehrere Termintypen, fragt er nach dem Typ. Anlegen darf, wer es auch auf der Terminseite darf.\n- Termine verschieben: „Verschieb die Probe am Mittwoch auf Donnerstag“ oder „Die Probe am Sonntag beginnt um 10 Uhr“. Das läuft wie „Datum ändern“: Frist und Checkliste wandern mit, die Status bleiben, und wer am neuen Tag eine Abwesenheit eingetragen hat, wird entschuldigt.\n- Werke zum Termin: „Setz ‚Großer Gott‘ und Nr. 12 auf die Probe am Sonntag“. Die Werke kommen dazu; nur wenn du sagst, dass es genau diese sein sollen, ersetzt er die Liste.\n\n**Aufgaben, Dienste, Personen und Mitteilungen:**\n- „Welche Werke singen wir Sonntag?“ zeigt die Werke eines Termins (Mitglieder sehen die Werke ihrer eigenen Termine).\n- „Welche Aufgaben sind bei mir offen?“ listet deine offenen Aufgaben, wenn die Teamorganisation eingeschaltet ist.\n- Aufgabe anlegen: „Thomas klärt bis Freitag den Raum“ (nur [[Administrator]] und [[Verantwortlicher]], mit Teamorganisation). Fälligkeit ab heute bis 6 Monate voraus. Thomas bekommt erst eine Nachricht, wenn du nach dem Speichern auf „Benachrichtigen“ tippst.\n- Dienst übernehmen: „Ich mache Sonntag den Aufbau“. Das geht nur für dich selbst und wie bei „Ich übernehme“: Der Dienst muss das Selbst-Eintragen erlauben, du musst zum Dienstteam gehören, und es muss noch ein Platz frei sein.\n- Person anlegen: „Neues Mitglied Anna Müller, Sopran, Geburtstag 3.4.2008“ (nur [[Administrator]] und [[Verantwortlicher]]). Der Chat speichert nichts, sondern öffnet das normale Formular „Person anlegen“ mit den Angaben. Dort prüfst du alles und speicherst selbst.\n- Erinnerung oder Mitteilung: „Erinner die Tenöre an Sonntag“ oder „Schreib allen, die sich für Mittwoch noch nicht gemeldet haben“ (nur [[Administrator]] und [[Verantwortlicher]]). Der Chat schreibt nur einen Entwurf mit Termin und deinen eigenen Worten und öffnet damit die normale Mitteilungsseite. Gesendet wird erst, wenn du dort selbst auf Senden tippst.\n\n**So bleibt es sicher:** Bevor etwas gespeichert wird, zeigt der Chat genau, welche Termine sich ändern, und du tippst auf „Speichern“ oder „Abbrechen“. Ab 11 Änderungen fragt er ein zweites Mal. Nach dem Speichern kannst du alles mit „Rückgängig“ zurücknehmen. Bei neuen Terminen löscht „Rückgängig“ genau die eben angelegten wieder; das dürfen wie auf der Terminseite nur [[Administrator]] und [[Verantwortlicher]]. Pro Nachricht gehen höchstens 30 Statusänderungen, nur Termine von 14 Tagen zurück bis 6 Monate voraus, und Abwesenheiten ab heute bis 6 Monate voraus. Archivierte Termine ändert der Chat nicht. Termine, Personen oder Aufgaben löschen, Rollen oder Einstellungen ändern und Mitteilungen direkt senden geht über den Chat nicht. Bei einer neuen Aufgabe löscht „Rückgängig“ genau diese Aufgabe, bei einem übernommenen Dienst bist du danach wieder frei. Du kannst nie mehr ändern als sonst in der App.\n\nGibt es mehrere Personen mit dem Namen, fragt der Assistent nach, wen du meinst. Du kannst auf Deutsch, Englisch, Russisch oder Spanisch schreiben.\n\n**Spracheingabe:** Tippe auf das Mikrofon neben dem Eingabefeld und sprich deinen Satz. Der Text erscheint im Feld, und erst wenn du auf Senden tippst, geht er los. Auf iPhone, iPad und Mac erkennt das Gerät die Sprache selbst; auf Android und im Browser nutzt es den Spracherkennungsdienst des Systems bzw. des Browsers. Beim ersten Mal fragt das Gerät nach dem Zugriff aufs Mikrofon.\n\n**Einschalten:** Der Assistent ist in jeder [[Instanz]] zuerst ausgeschaltet. Ein [[Administrator]] schaltet ihn pro Instanz ein und auch wieder aus, unter „Mehr“ › „Verwaltung“ › „Rollen und Rechte“ › „Was Mitglieder sehen“ › „Chat-Assistent (Beta)“. Danach können ihn alle in der Instanz nutzen. Solange er aus ist, sieht ihn niemand in der Instanz. Bist du in mehreren Instanzen, zählt die gerade geöffnete; andere Instanzen nutzt der Assistent nur, wenn er dort auch eingeschaltet ist.\n\n**Datenschutz:** An den KI-Dienst geht nur deine getippte Nachricht, dazu das heutige Datum und die Namen der Gruppen und Termintypen. Personen, Anwesenheiten und andere Daten verlassen Attendix nicht: Die Antworten berechnet die App selbst, und du siehst dabei nur, was du auch sonst sehen darfst. Der Chat wird nicht gespeichert. Pro Person und pro Instanz gibt es ein Tageslimit.",
  ),
  HelpArticle(
    id: "people-rate-period",
    title: "Anwesenheitsquote für einen Zeitraum oder eine Terminart",
    categoryId: "people",
    keywords: [
      "quote", "anwesenheit", "prozent", "zeitraum", "dieses jahr", "letzte monate", "saison", "terminart",
      "termintyp", "probe", "vortrag", "auftritt", "filter", "anwesenheitsquote", "durchschnitt",
    ],
    body: "In der Mitgliederliste steht neben jeder Person ihre Anwesenheit in Prozent. Normal zählt sie alle Termine seit Saisonbeginn, deren Terminart zur Anwesenheitsquote zählt. Du kannst die Quote auch für einen kürzeren Zeitraum oder nur eine Terminart sehen, zum Beispiel „Dieses Jahr“ oder nur Vorträge.\n\nTippe in „Mitglieder“ auf „Filter“. Unter „Anwesenheit zählen“ wählst du „Saison“, „Dieses Jahr“, „3 Monate“, „12 Monate“ oder „Eigener …“ für Von und Bis. Darunter legst du bei „Terminart“ fest, ob alle zählenden Termine oder nur eine Terminart zählen.\n\nDie Prozente, der Durchschnitt über jedem Abschnitt der Liste und die Sortierung nach Anwesenheit richten sich dann nach deiner Auswahl. Oben steht die Auswahl als „Quote: …“; mit dem X entfernst du sie wieder. Hatte eine Person im gewählten Zeitraum keine passenden Termine, steht bei ihr keine Zahl. Die Auswahl gilt nur für dich und bleibt, bis du die App schließt oder die [[Instanz]] wechselst.\n\nDie Prozente sehen [[Administrator]], [[Verantwortlicher]] und [[Beobachter]]. Dieselbe Frage kannst du auch dem Chat-Assistenten stellen, z. B. „Wie war die Anwesenheit im Tenor dieses Jahr?“.",
  ),
  HelpArticle(
    id: "org-area",
    title: "Bereich der Organisation: Termine aller Gruppen sehen",
    categoryId: "other",
    keywords: [
      "organisation",
      "organisationsverantwortliche",
      "alle gruppen",
      "jahresplan",
      "monatsplan",
      "übersicht",
      "kalender",
      "gemeinde",
      "jugend",
      "ablaufplan",
      "mitgliederliste",
      "drucken",
      "pdf",
      "export",
      "leitung",
    ],
    body:
        "Als Organisationsverantwortliche siehst du Termine, Ablaufpläne und Mitglieder aller Gruppen deiner [[Organisation]] an einem Ort. Ändern kannst du dort nichts, das bleibt Sache der Gruppen.\n\n**Öffnen:** Tippe oben auf den Namen der Gruppe, um die Gruppe zu wechseln. Über den Gruppen steht der Abschnitt „Organisation“ mit deiner Organisation. Tippe darauf, und du bist im Bereich der Organisation. Über denselben Wechsler kommst du zurück zu deinen Gruppen.\n\n**Die vier Reiter:**\n- **Heute:** die Karte „Heute in der Organisation“ mit allen Terminen von heute und darunter die nächsten zwei Wochen.\n- **Termine:** alle Termine als „Liste“ oder als „Monat“, mit Filter nach Gruppe. Tippe auf einen Termin, um seinen Ablaufplan zu lesen.\n- **Gruppen:** alle Gruppen mit Mitgliederzahl und nächstem Termin, dazu die „Mitglieder“ aller Gruppen. Wer in mehreren Gruppen ist, steht nur einmal da. Gezeigt werden Name, Gruppe, Stimme oder Instrument und Rolle, keine Kontaktdaten. Tippst du auf eine Person, siehst du je Gruppe ihre Anwesenheit der letzten 12 Monate: Quote, wie oft entschuldigt oder abwesend und wann sie zuletzt da war. Gezählt werden vergangene Termine, deren Termin-Art in den Durchschnitt zählt.\n- **Export:** Monat oder Jahr als PDF, siehe „Jahresplan der Organisation drucken“.\n\n**Wer darf das?** Nur Personen, die als „Organisationsverantwortliche“ eingetragen sind. Diese Rolle ist unabhängig davon, ob du in einer Gruppe Admin bist. Organisationsverantwortliche tragen unter „Gruppen“ › „Organisationsverantwortliche“ weitere Personen per E-Mail-Adresse ihres Kontos ein oder entfernen sie. Eine Person muss immer bleiben. Wer eine neue Organisation anlegt, ist automatisch Organisationsverantwortliche.\n\n**Gruppen entfernen:** Unter „Gruppen“ › „Gruppen der Organisation“ nimmst du eine Gruppe mit „Aus der Organisation entfernen“ heraus. Die Gruppe bleibt mit allen Daten bestehen, sie gehört danach nur zu keiner Organisation mehr. Ihre Leitung kann sie später wieder verknüpfen.\n\n**Was eine Gruppe zeigt,** legt ihre Leitung selbst fest, siehe „Was die Organisation von meiner Gruppe sieht“.",
  ),
  HelpArticle(
    id: "org-area-export",
    title: "Jahresplan der Organisation drucken",
    categoryId: "other",
    keywords: [
      "jahresplan",
      "monatsplan",
      "monatsübersicht",
      "drucken",
      "pdf",
      "export",
      "a3",
      "a4",
      "kalender",
      "organisation",
      "alle gruppen",
      "termin-arten",
      "filter",
      "teilen",
    ],
    body:
        "Im Bereich der [[Organisation]] erstellst du im Reiter „Export“ ein PDF mit den Terminen aller Gruppen.\n\n1. Wähle oben „Monat“ oder „Jahr“ und blättere mit den Pfeilen zum gewünschten Zeitraum.\n2. Beim Jahr wählst du das Format: „Jahresplan als Raster“ (12 Monate auf einer Seite, A3 quer) oder „Jahresplan als Liste“ (alle Termine nach Monat, A4 hoch). Ein Monat wird als „Monatsübersicht“ gedruckt (Kalenderblatt, A4 quer).\n3. Wähle die Gruppen und „Termin-Arten“, die ins PDF sollen. Blende zum Beispiel Proben aus, damit der Plan übersichtlich bleibt. Darunter siehst du, wie viele Termine im Zeitraum sind.\n4. Tippe auf „PDF teilen“ oder „Drucken“.\n\nJede Gruppe hat eine eigene Farbe und ein Kürzel, so bleibt der Plan auch schwarz-weiß lesbar. Oben steht das Logo der Organisation, wenn eines hinterlegt ist.",
  ),
  HelpArticle(
    id: "org-area-share",
    title: "Was die Organisation von meiner Gruppe sieht",
    categoryId: "settings",
    keywords: [
      "organisation",
      "freigabe",
      "teilen",
      "ausblenden",
      "termin-art",
      "in der organisation zeigen",
      "organisationsverantwortliche",
      "jahresplan",
      "sichtbar",
      "datenschutz",
    ],
    body:
        "Gehört deine Gruppe zu einer [[Organisation]], sehen die Organisationsverantwortlichen ihre Termine, Ablaufpläne und Mitglieder mit ihrer Anwesenheit, nur lesend. Einzelne Zusagen, Notizen und Kontaktdaten sehen sie nicht.\n\nAls [[Administrator]] stellst du das in den Einstellungen der Organisation unter „Übersicht der Organisation“ ein. Alle Schalter sind zu Beginn an:\n\n- **Gruppe:** „In der Organisation zeigen“ schaltet die ganze Gruppe ab. Dann erscheinen keine Termine und keine Mitglieder.\n- **„Termin-Arten“:** Schalte einzelne Arten ab, zum Beispiel Proben. Sie erscheinen dann nicht im Bereich und nicht im Jahresplan.\n- **Einzelner Termin:** Beim Bearbeiten eines Termins steht der Schalter „In der Organisation zeigen“. Damit zeigst du einen Termin trotz ausgeblendeter Art oder blendest einen einzelnen aus. Stellst du ihn wieder so wie die Termin-Art, folgt er wieder ihr.\n\nArchivierte Termine erscheinen nie in der Organisation.",
  ),
  HelpArticle(
    id: "event-follow-up",
    title: "Nach dem Termin Unentschuldigte und Offene anschreiben",
    categoryId: "attendance",
    keywords: [
      "nachfassen", "nachhaken", "anschreiben", "offen", "offene", "keine rückmeldung", "nicht gemeldet",
      "unentschuldigt", "unentschuldigte", "nach dem termin", "abschluss", "nachricht", "mitteilung",
      "grund nachtragen", "ich war doch da", "vergessen", "erinnern",
    ],
    body:
        "Nach einem Termin kannst du alle anschreiben, die gefehlt haben, ohne sich abzumelden, oder die sich gar nicht zurückgemeldet haben. Das dürfen [[Administrator]] und [[Verantwortlicher]].\n\n**So geht's:** Öffne unter „Termine“ den vergangenen Termin. Im „Überblick“ stehen unter „Abschluss“:\n- **„Unentschuldigte anschreiben (3)“** für alle mit Status Abwesend.\n- **„Offene anschreiben (2)“** für alle, die noch auf Offen stehen, also weder zu- noch abgesagt haben und auch nicht erfasst wurden.\n\nDie Zahl sagt, wie viele es sind; darunter stehen die Namen. Tippst du auf eine Zeile, öffnet sich eine vorausgefüllte Mitteilung an genau diese Personen. Du kannst den Text ändern. Gesendet wird erst, wenn du auf Senden tippst.\n\n**Was passiert dann:** Die Personen bekommen die Nachricht in der App (und je nach Einstellung per E-Mail oder Telegram). Darin können sie „Grund nachtragen“ oder „Ich war doch da“ antworten, bis 7 Tage nach dem Termin. Die Antworten erscheinen im Termin unter „Rückmeldungen“, wo du sie bestätigst oder ablehnst.\n\nVor dem Termin erinnerst du Offene stattdessen über „Erinnerung senden“. Soll das Nachfassen von selbst passieren, richte automatische Nachrichten ein.",
  ),
  HelpArticle(
    id: "desktop-apps",
    title: "Attendix auf dem Computer: Mac- und Windows-App",
    categoryId: "getting-started",
    keywords: [
      "computer", "pc", "laptop", "desktop", "windows", "mac", "macos", "macbook", "installieren",
      "herunterladen", "download", "installer", "setup", "app für windows", "update", "aktualisieren",
      "fenster", "sibelius", "word", "noten", "browser",
    ],
    body:
        "Attendix läuft auch als App auf dem Computer, mit großen Fenstern, Seitenleiste und Tastatur. Du kannst es genauso im Browser nutzen, die Apps bringen aber ein paar Extras mit.\n\n**Mac:** Die Mac-App kommt aus dem App Store, wie auf dem iPhone.\n\n**Windows (10 und 11):** Öffnest du Attendix im Browser auf einem Windows-PC, tippe unter „Mehr“ auf „Windows-App herunterladen“ (oder lade „Attendix-Setup.exe“ unter github.com/FECGSpeyer/attendix/releases/latest) und starte die Datei. Sie installiert Attendix nur für dich, ohne Administratorrechte, mit Eintrag im Startmenü. Fragt Windows beim ersten Mal nach („Unbekannter Herausgeber“), tippe auf „Weitere Informationen“ › „Trotzdem ausführen“. Ohne Installation geht es mit „Attendix-Windows.zip“: entpacken und „Attendix.exe“ starten.\n\n**Was die Apps zusätzlich können:**\n- Das Fenster öffnet sich wieder in der Größe und an der Stelle, an der du es geschlossen hast.\n- Startest du Attendix ein zweites Mal, kommt das offene Fenster nach vorne.\n- Noten (Sibelius) und Word-Dateien eines Werks öffnest du direkt im passenden Programm. Nach dem Export der Stimmen aus Sibelius holt sich Attendix selbst nach vorne.\n- Dateien ziehst du einfach mit der Maus in die Werk-Dateien.\n- Gibt es eine neue Windows-Version, zeigt Attendix „Update installieren“. Damit lädst du den neuen Installer herunter, der die App einfach aktualisiert. Die Mac-App aktualisiert der App Store.\n\n**Noch nicht unter Windows:** Push-Mitteilungen (die bekommst du weiter auf dem Handy) und die Spracheingabe im Chat-Assistenten.",
  ),
];

const Map<String, HelpArticleTranslation> appHelpArticlesEn = {
  "new-app-tour": HelpArticleTranslation(
    title: "The new app: what's different, and where do I find things?",
    keywords: [
      "new app", "new", "move", "switch", "update", "tour", "introduction", "welcome",
      "dashboard", "today", "my events", "events", "administration", "my orchestra", "my choir",
      "my group", "switch group", "more", "what's new", "changed", "where is",
    ],
    body: "Attendix has been completely rebuilt. Your groups, events, pieces and data have moved with you, you don't need to do anything. On the first start the app shows you a short tour of the biggest changes. You can find it again at any time under “More” › “Tour of the app”.\n\n**The biggest changes:**\n- **“Today” instead of the dashboard:** The start page shows your next event, and you accept or decline with one tap. The bell at the top right holds your notifications. As a leader you see who has accepted and what needs your attention, and you choose what is on “Today” with “Customize Today”.\n- **One tab for all events:** “My events” and “Events” are now one. Under “Events” there are “Upcoming” and “Past”, and you answer right in the list. Away for longer? Enter it once under “More” › “Report absence”.\n- **Administration is now called “My orchestra”** (“My choir” in a choir, otherwise “My group”). You find it under “More” and, on the phone, via the slider icon at the top right of “Today”. Its search finds every setting, also those that now sit elsewhere, for example approvals in the “Members” tab or export and certificates in “Insights”.\n- **Switch groups:** Tap the group name at the top of every main page.\n- **Under “More”** is everything that only concerns you: absence, notifications per group, calendar subscription, appearance with colour themes and dark mode and, if switched on, the chat assistant as well as metronome and tuner.\n\n**On every device:** The app runs on iPhone, iPad, Android, Mac and now also on Windows (see “Attendix on the computer”) and in the browser. On tablet and computer a sidebar on the left replaces the tabs at the bottom.\n\nMissing something or something not working? Write to us via “More” › “Send feedback”.",
  ),
  "set-assistant": HelpArticleTranslation(
    title: "Chat assistant: ask, sign in or out and manage events by chat",
    keywords: [
      "assistant", "chat", "ai", "artificial intelligence", "questions", "ask", "attendance", "rate",
      "task", "tasks", "duty", "shift", "take over", "add person", "new member", "message", "reminder", "draft",
      "statistics", "who is coming", "next event", "birthday", "work", "last sung", "chatbot",
      "sign out", "sign in", "status", "absence", "holiday", "late", "undo",
      "create event", "create events", "move", "pieces", "reason",
      "parents", "child", "children", "sign out child", "voice input", "voice", "microphone", "dictate",
    ],
    body: "With the chat assistant you ask questions in your own words instead of clicking through lists, and sign in or out with one sentence. You find it as a coloured card at the top of “More” once an [[Administrator|administrator]] has switched it on for your [[Instanz|instance]]. It is still in beta.\n\n**You can ask:**\n- “How was my attendance in the last 3 months?”\n- “How often did Jonas come this year?”, “How was Jonas at talks?” or “What is the rate of the tenors?” (only [[Administrator|administrators]], [[Verantwortlicher|responsible persons]] and [[Beobachter|observers]], like the percentages in the people list)\n- “Who is coming on Sunday?”, “Who was there last Sunday?” or “Who hasn't answered for Wednesday yet?” (only leaders and helpers; if you only see your own group in the attendance, you only see it here too)\n- “When is the next rehearsal?” (for members across all instances with the assistant switched on)\n- “Who has a birthday this month?” (only [[Administrator|administrators]] and [[Verantwortlicher|responsible persons]], like on “Today”)\n- “When did we last sing ‘Holy God’?” (not for [[Elternteil|parents]])\n- “How do I sign out?” (shows matching help articles)\n\n**You can change:**\n- Sign yourself in or out or report being late: “Sign me out for Sunday, I'm ill”, “I'll be late on Wednesday, traffic”, “Sign me out of everything next week”. Excused and late need a reason, like signing out in the app; if it is missing, the chat asks for it. This works across all your [[Instanz|instances]] where the assistant is switched on, like the overview. The same rules as in “My events” apply (deadline, registration fields), and the leaders of each instance are notified as usual.\n- Enter a planned absence: “I'm on holiday from 3 to 10 March”, if your role may do so.\n- As a leader or [[Helfer|helper]], set the status of others: “Jonas and Marie were there on Wednesday”, “Tenors excused on Sunday, choir retreat”, for the same people as on the event page. Only [[Administrator|administrators]] and [[Verantwortlicher|responsible persons]] also enter absences of others: “Lena is abroad until the end of January”.\n- As [[Elternteil|parents]], sign your children in or out: “Sign Lena out for Sunday, she is ill” or “My children will be late on Wednesday, doctor's appointment”. This only works for your own children and only for their upcoming events, with the same rules as in the parents area. Excused or late needs a reason here too, and the leaders are notified as usual.\n\n**Events (if you may create or edit events):**\n- Create events: “Create a rehearsal every Wednesday in December at 19:30”. At most 20 at once, from today up to 6 months ahead. Days that already have an event of this type get no second one. If there are several event types, it asks which one. You may create events in the chat if you may on the events page.\n- Move events: “Move the rehearsal on Wednesday to Thursday” or “The rehearsal on Sunday starts at 10”. This works like “Change date”: deadline and checklist move along, statuses stay, and anyone with an absence on the new day is excused.\n- Pieces for an event: “Put ‘Holy God’ and no. 12 on the rehearsal on Sunday”. The pieces are added; only if you say these are exactly the pieces does it replace the list.\n\n**Tasks, duties, people and messages:**\n- “Which pieces are we singing on Sunday?” shows the pieces of an event (members see the pieces of their own events).\n- “Which tasks are open for me?” lists your open tasks if team organisation is switched on.\n- Create a task: “Thomas sorts out the room by Friday” (only [[Administrator|administrators]] and [[Verantwortlicher|responsible persons]], with team organisation). Due date from today up to 6 months ahead. Thomas only gets a message when you tap “Notify” after saving.\n- Take over a duty: “I'll do the setup on Sunday”. This only works for yourself and like “I'll take it”: the duty must allow signing up yourself, you must belong to the duty team, and a place must still be free.\n- Add a person: “New member Anna Müller, soprano, birthday 3.4.2008” (only [[Administrator|administrators]] and [[Verantwortlicher|responsible persons]]). The chat saves nothing; it opens the normal “Add person” form with the details. You check everything there and save yourself.\n- Reminder or message: “Remind the tenors about Sunday” or “Write to everyone who hasn't answered for Wednesday” (only [[Administrator|administrators]] and [[Verantwortlicher|responsible persons]]). The chat only writes a draft with the event and your own words and opens the normal message page with it. Nothing is sent until you tap Send there yourself.\n\n**How it stays safe:** Before anything is saved, the chat shows exactly which events change, and you tap “Save” or “Cancel”. From 11 changes on it asks a second time. After saving you can take everything back with “Undo”. For new events, “Undo” deletes exactly the events just created; like on the event page, only [[Administrator|administrators]] and [[Verantwortlicher|responsible persons]] may do this. At most 30 status changes per message, only events from 14 days back to 6 months ahead, and absences from today up to 6 months ahead. The chat does not change archived events. Deleting events, people or tasks, changing roles or settings and sending messages directly is not possible in the chat. For a new task, “Undo” deletes exactly that task; for a duty you took over, you are free again afterwards. You can never change more than you can elsewhere in the app.\n\nIf several people have that name, the assistant asks whom you mean. You can write in German, English, Russian or Spanish.\n\n**Voice input:** Tap the microphone next to the input field and say your sentence. The text appears in the field, and it is only sent when you tap Send. On iPhone, iPad and Mac the device recognises speech itself; on Android and in the browser the speech service of the system or browser is used. The first time, the device asks for access to the microphone.\n\n**Switching it on:** The assistant is off in every [[Instanz|instance]] at first. An [[Administrator|administrator]] switches it on per instance, and off again, under “More” › “Administration” › “Roles and rights” › “What members see” › “Chat assistant (beta)”. Then everyone in the instance can use it. While it is off, nobody in the instance sees it. If you are in several instances, the one you have open counts; the assistant only uses other instances where it is switched on too.\n\n**Privacy:** Only your typed message goes to the AI service, together with today's date and the names of the groups and event types. People, attendance and other data do not leave Attendix: the app works out the answers itself, and you only see what you may see anyway. The chat is not stored. There is a daily limit per person and per instance.",
  ),
  "people-rate-period": HelpArticleTranslation(
    title: "Attendance rate for a period or an event type",
    keywords: [
      "rate", "attendance", "percent", "period", "this year", "last months", "season", "event type",
      "rehearsal", "talk", "performance", "filter", "attendance rate", "average",
    ],
    body: "In the members list each person shows their attendance in percent. By default it counts all events since the start of the season whose event type counts for the attendance rate. You can also see the rate for a shorter period or for one event type only, for example “This year” or only talks.\n\nIn “Members”, tap “Filter”. Under “Count attendance” choose “Season”, “This year”, “3 months”, “12 months” or “Custom …” for From and To. Below, at “Event type”, choose whether all counting events or only one event type count.\n\nThe percentages, the average above each section of the list and the sort by attendance then follow your choice. At the top the choice shows as “Rate: …”; tap the X to remove it again. If a person had no matching events in the chosen period, no number is shown. The choice is only for you and stays until you close the app or switch [[Instanz|instance]].\n\n[[Administrator|Administrators]], [[Verantwortlicher|responsible persons]] and [[Beobachter|observers]] see the percentages. You can also ask the chat assistant the same question, e.g. “How was the attendance of the tenors this year?”.",
  ),
  "org-area": HelpArticleTranslation(
    title: "Organisation area: see the events of all groups",
    keywords: [
      "organisation",
      "organisation leads",
      "all groups",
      "year plan",
      "month plan",
      "overview",
      "calendar",
      "church",
      "youth",
      "run sheet",
      "member list",
      "print",
      "pdf",
      "export",
      "leaders",
    ],
    body:
        "As an organisation lead you see the events, run sheets and members of all groups of your [[Organisation|organisation]] in one place. You cannot change anything there; that stays with the groups.\n\n**Opening it:** Tap the group name at the top to switch groups. Above the groups is the section “Organisation” with your organisation. Tap it and you are in the organisation area. Use the same switcher to get back to your groups.\n\n**The four tabs:**\n- **Today:** the card “Today in the organisation” with all of today's events, and below it the next two weeks.\n- **Events:** all events as “List” or “Month”, filtered by group if you like. Tap an event to read its run sheet.\n- **Groups:** all groups with their member count and next event, plus the “Members” of all groups. Anyone in several groups appears only once. Shown are name, group, voice or instrument and role, no contact details. Tap a person to see their attendance over the last 12 months for each group: rate, how often excused or absent and when they were last there. Past events count if their event type counts towards the average.\n- **Export:** month or year as a PDF, see “Print the organisation's year plan”.\n\n**Who may do this?** Only people entered as “Organisation leads”. This role does not depend on being an admin in a group. Organisation leads add more people by the email address of their account, or remove them, under “Groups” › “Organisation leads”. One person must always remain. Whoever creates a new organisation automatically becomes an organisation lead.\n\n**Removing groups:** Under “Groups” › “Groups of the organisation”, take a group out with “Remove from organisation”. The group keeps all its data; it just no longer belongs to an organisation. Its leaders can link it again later.\n\n**What a group shows** is decided by its own leaders, see “What the organisation sees of my group”.",
  ),
  "org-area-export": HelpArticleTranslation(
    title: "Print the organisation's year plan",
    keywords: [
      "year plan",
      "month plan",
      "month overview",
      "print",
      "pdf",
      "export",
      "a3",
      "a4",
      "calendar",
      "organisation",
      "all groups",
      "event types",
      "filter",
      "share",
    ],
    body:
        "In the [[Organisation|organisation]] area, the “Export” tab creates a PDF with the events of all groups.\n\n1. Choose “Month” or “Year” at the top and use the arrows to go to the period you want.\n2. For a year, choose the format: “Year planner as grid” (12 months on one page, A3 landscape) or “Year planner as list” (all events by month, A4 portrait). A month is printed as a “Month overview” (calendar sheet, A4 landscape).\n3. Choose the groups and “Event types” for the PDF. Hide rehearsals, for example, to keep the plan clear. Below you see how many events are in the period.\n4. Tap “Share PDF” or “Print”.\n\nEach group has its own colour and abbreviation, so the plan stays readable in black and white. The organisation's logo is at the top if one is set.",
  ),
  "org-area-share": HelpArticleTranslation(
    title: "What the organisation sees of my group",
    keywords: [
      "organisation",
      "sharing",
      "share",
      "hide",
      "event type",
      "show in organisation",
      "organisation leads",
      "year plan",
      "visible",
      "privacy",
    ],
    body:
        "If your group belongs to an [[Organisation|organisation]], the organisation leads see its events, run sheets and members with their attendance, read-only. They do not see single responses, notes or contact details.\n\nAs an [[Administrator|administrator]] you set this in the organisation settings under “Organisation overview”. All switches start on:\n\n- **Group:** “Show in the organisation” switches off the whole group. Then no events and no members appear.\n- **“Event types”:** Switch off single types, rehearsals for example. They then appear neither in the area nor in the year plan.\n- **Single event:** When editing an event there is the switch “Show in the organisation”. Use it to show one event despite a hidden type, or to hide a single one. Set it back to match the event type and it follows the type again.\n\nArchived events never appear in the organisation.",
  ),
  "event-follow-up": HelpArticleTranslation(
    title: "Message the unexcused and those without a response after an event",
    keywords: [
      "follow up", "message", "open", "no response", "did not respond", "unexcused", "after the event",
      "wrap-up", "announcement", "add reason", "i was there", "forgot", "remind",
    ],
    body:
        "After an event you can message everyone who was absent without signing out, or who never responded at all. [[Administrator|Administrators]] and [[Verantwortlicher|responsible persons]] can do this.\n\n**How it works:** Under “Events”, open the past event. In “Overview” under “Wrap-up” you find:\n- **“Message the unexcused (3)”** for everyone with status Absent.\n- **“Message those without a response (2)”** for everyone still on Open, who neither accepted nor declined and was not recorded either.\n\nThe number says how many there are; the names are listed below. Tap a row to open a prefilled announcement to exactly these people. You can change the text. Nothing is sent until you tap Send.\n\n**What happens next:** The people get the message in the app (and, depending on settings, by e-mail or Telegram). In it they can answer “Add reason” or “I was there”, up to 7 days after the event. The answers appear in the event under “Responses”, where you confirm or reject them.\n\nBefore the event you remind open people with “Send reminder” instead. To follow up automatically, set up automatic messages.",
  ),
  "desktop-apps": HelpArticleTranslation(
    title: "Attendix on the computer: Mac and Windows app",
    keywords: [
      "computer", "pc", "laptop", "desktop", "windows", "mac", "macos", "macbook", "install",
      "download", "installer", "setup", "windows app", "update", "window", "sibelius", "word",
      "sheet music", "browser",
    ],
    body:
        "Attendix also runs as an app on the computer, with large windows, the sidebar and the keyboard. You can use it just as well in the browser, but the apps bring a few extras.\n\n**Mac:** The Mac app comes from the App Store, as on the iPhone.\n\n**Windows (10 and 11):** If you open Attendix in the browser on a Windows PC, click “Download Windows app” under “More” (or download “Attendix-Setup.exe” at github.com/FECGSpeyer/attendix/releases/latest) and run the file. It installs Attendix just for you, without administrator rights, with an entry in the Start menu. If Windows asks the first time (“Unknown publisher”), click “More info” › “Run anyway”. Without installing, use “Attendix-Windows.zip”: unzip it and start “Attendix.exe”.\n\n**What the apps can do in addition:**\n- The window opens again in the size and place where you closed it.\n- If you start Attendix a second time, the open window comes to the front.\n- You open scores (Sibelius) and Word files of a piece directly in the matching program. After exporting the parts from Sibelius, Attendix comes to the front by itself.\n- You simply drag files with the mouse into the files of a piece.\n- When there is a new Windows version, Attendix shows “Install update”. It downloads the new installer, which simply updates the app. The App Store updates the Mac app.\n\n**Not yet on Windows:** push notifications (you keep getting them on your phone) and voice input in the chat assistant.",
  ),
};

/// Ionic articles plus the Flutter-only ones.
const List<HelpArticle> allHelpArticles = [...helpArticles, ...appHelpArticles];

/// English translations of [allHelpArticles].
const Map<String, HelpArticleTranslation> allHelpArticlesEn = {...helpArticlesEn, ...appHelpArticlesEn};
