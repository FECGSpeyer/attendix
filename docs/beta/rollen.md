# Rollen: Wer sieht was, wer darf was

[Zurück zur Übersicht](README.md)

Jede Person hat in jeder Gruppe genau eine Rolle. Wer in zwei Gruppen ist, kann
dort verschiedene Rollen haben. Die Rolle bestimmt, welche Reiter die Person
sieht und was sie tun darf. Einige Rechte legt die Gruppe zusätzlich mit
Schaltern fest (siehe unten).

## Die Rollen

| Rolle | Kurz gesagt |
|-------|-------------|
| **Administrator** | Darf alles in der Gruppe, auch andere Admins verwalten. |
| **Verantwortlicher** | Leitet die Gruppe wie ein Admin, verwaltet aber keine Admins. |
| **Beobachter** | Sieht alles, ändert nichts. |
| **Helfer** | Ist Mitglied und erfasst zusätzlich die Anwesenheit. |
| **Stimmführer** | Ist Mitglied und sieht zusätzlich seine Stimme unter „Meine Stimme“. |
| **Stimmführer-Helfer** | Helfer, der zugleich Stimmführer ist. |
| **Mitglied** | Sagt zu oder ab, sieht eigene Termine und Noten. |
| **Elternteil** | Sieht die Termine der eigenen Kinder und meldet sie ab. |
| **Bewerber** | Hat sich angemeldet und wartet auf die Freigabe. |

In dieser Doku heißt **Leitung**: Administrator und Verantwortlicher.

Neben den Rollen der Gruppe gibt es **Organisationsverantwortliche**. Diese
Rolle gehört zur Organisation: Sie sehen Termine, Ablaufpläne und Mitglieder
aller Gruppen, die mit der Organisation teilen, nur lesend, und drucken
Monats- und Jahrespläne. Siehe [Organisationsverantwortliche](szenarien/organisationsverantwortliche.md).

## Welche Reiter sieht wer?

| Rolle | Heute | Termine | Mitglieder | Werke | Mehr | Verwaltung |
|-------|:-----:|:-------:|:----------:|:-----:|:---:|:----------:|
| Administrator | ja | alle der Gruppe | volle Liste | ja | ja | ja |
| Verantwortlicher | ja | alle der Gruppe | volle Liste | ja | ja | ja, Admins nur ansehen |
| Beobachter | ja | alle der Gruppe als Liste, ohne sie zu öffnen | volle Liste, nur lesen | ja | ja | nein |
| Helfer, Stimmführer-Helfer | ja | alle der Gruppe | einfache Liste, wenn erlaubt | ja | ja | nein |
| Stimmführer | ja | eigene | einfache Liste, wenn erlaubt | ja | ja | nein |
| Mitglied | ja | eigene | einfache Liste, wenn erlaubt | ja | ja | nein |
| Elternteil | ja | die der Kinder | nein | nein | ja | nein |
| Bewerber | Warteseite | nein | nein | nein | ja | nein |

Dazu gilt:

- **Mitglieder, einfache Liste:** Sie erscheint nur, wenn die Leitung
  „Mitglieder-Tab für alle“ eingeschaltet hat. Sie zeigt Namen und Einteilung,
  keine Stammdaten.
- **Werke:** Allgemeine Gruppen haben keinen Reiter „Werke“.
- **Heute für Bewerber:** Statt der Startseite steht dort, dass die Anmeldung
  geprüft wird.

## Wer darf was?

| Aufgabe | Wer |
|---------|-----|
| Für sich selbst zusagen, absagen, Verspätung melden | Mitglied, Stimmführer, Helfer. Die Leitung und Beobachter haben keine eigene Zusage. |
| Für ein Kind antworten | Elternteil |
| Einen Termin der Gruppe öffnen | Leitung, Helfer. Beobachter sehen nur die Liste mit den Zahlen. |
| Anwesenheit erfassen | Leitung, Helfer |
| Personen zu einem Termin hinzufügen, Offene erinnern, Vorbereitung abhaken | Leitung, Stimmführer-Helfer |
| Ablauf eines Termins bearbeiten | Leitung, Helfer |
| Termine anlegen | Leitung. Helfer nur mit dem Schalter „Termine anlegen“. |
| Mitglieder anlegen, bearbeiten, freigeben, archivieren | Leitung |
| Notizen der Leitung zu einer Person lesen | Leitung |
| Werke anlegen und bearbeiten, Noten hochladen | Leitung |
| „Gespielte Werke“ ansehen | Leitung, Helfer |
| Dateiablage lesen | Leitung, Helfer. Alle anderen außer Bewerbern nur mit „Dateiablage für alle lesbar“. |
| In die Dateiablage hochladen | Leitung |
| „Meine Stimme“ ansehen | Stimmführer, Stimmführer-Helfer (nicht in allgemeinen Gruppen) |
| Einstellungen der Gruppe ändern („Mein Orchester“ / „Mein Chor“ / „Meine Gruppe“) | Leitung |
| Admins verwalten | nur Administrator |
| Benachrichtigungen einstellen, Kalender abonnieren | alle außer Bewerbern |
| „Team“ (Besprechungen und Aufgaben) | Leitung immer. Andere, wenn die Teamorganisation an ist und sie zum Team gehören oder Aufgaben haben. |
| Chat-Assistent | alle außer Bewerbern, wenn ein Admin ihn für die Gruppe eingeschaltet hat (zuerst aus) |

## Schalter der Gruppe

Unter „Mehr“ › „Mein Orchester“ › „Rollen und Rechte“ stehen die Rollen der Gruppe
mit der Zahl ihrer Personen: „Leitung“ (Admin, Verantwortliche), „Mitglieder
und Helfer“ (Helfer, Stimmführer, Mitglied) und „Weitere Zugänge“ (Eltern,
Beobachter).

Ein Tipp auf eine Rolle öffnet ihre Seite. Sie zeigt immer dasselbe:

- „Darf immer“: was fest zur Rolle gehört.
- „Einstellbar“: die Schalter der Rolle. Jeder wird sofort gespeichert.
- „Darf nie“: was der Rolle fehlt und wer es stattdessen darf.
- „Personen“: wer die Rolle hat.

Admin und Verantwortliche haben keine Schalter. Die Rolle einer Person änderst
du bei der Person unter „Account“ › „Rolle“ (siehe L-21). Wer Stimmführer ist, legst du
ebenfalls bei der Person fest.

**Helfer**

| Schalter | Wirkung |
|----------|---------|
| „Alle Instrumente eintragen“ | Aus: Helfer erfassen nur die Anwesenheit ihres eigenen Instruments (Chor: ihrer Stimme). |
| „Termine anlegen“ | Aus: Helfer können keine neuen Termine anlegen. |
| „Notizen zu Personen sehen“ | Notizen im Termin bei der Anwesenheit. |
| „Checkliste im Termin sehen“ | Die Aufgaben, die vor einem Termin zu erledigen sind. |
| „Abwesenheit selbst eintragen“ | Sich für einen Zeitraum abmelden. |

Die Schalter gelten auch für Helfer, die Stimmführer sind. Sie sehen Notizen
und Checkliste immer.

**Stimmführer**

Stimmführer ist ein Zusatz zu Mitglied oder Helfer.

| Schalter | Wirkung |
|----------|---------|
| „Stimmführer nur ihre Stimme“ | Helfer, die Stimmführer sind, erfassen nur die Anwesenheit ihrer eigenen Stimme. Der Schalter erscheint, wenn Helfer alle Instrumente eintragen dürfen. |

**Mitglied**

| Schalter | Wirkung |
|----------|---------|
| „Alle Termine zeigen“ | Mitglieder sehen auch Termine, zu denen sie nicht eingeladen sind. |
| „Mitglieder-Tab für alle“ | Auch Mitglieder, Helfer und Stimmführer sehen die einfache Mitgliederliste. |
| „Sich selbst pausieren“ | Unter „Mehr“ pausieren und wieder zurückkommen. Gilt für alle mit eigenem Profil, auch für Helfer. |
| „Abwesenheit selbst eintragen“ | Sich für einen Zeitraum abmelden, zum Beispiel für den Urlaub. |

Die ersten beiden stehen auf der Seite unter „Sieht“, die anderen unter
„Einstellbar“. Alle gelten auch für Mitglieder, die Stimmführer sind.

**Für alle in der Gruppe**

Unten auf der Liste der Rollen, nicht bei einer einzelnen Rolle:

| Schalter | Wirkung |
|----------|---------|
| „Chat-Assistent (Beta)“ | Alle in der Gruppe können per Chat Fragen stellen und sich an- oder abmelden. Zuerst aus; solange er aus ist, sieht ihn niemand. Nur Administratoren ändern diesen Schalter. In mehreren Gruppen zählt die geöffnete, andere Gruppen nutzt der Chat nur, wenn er dort auch an ist. |
| „Dateiablage für alle lesbar“ | Sonst lesen nur Leitung und Helfer. Hochladen darf immer nur die Leitung. Nur Administratoren ändern diesen Schalter. |

## Warum sehe ich etwas nicht?

Die häufigsten Gründe:

1. **Die Rolle erlaubt es nicht.** Siehe die Tabellen oben.
2. **Ein Schalter der Gruppe ist aus.** Zum Beispiel fehlt „Abwesenheit
   eintragen“ unter „Mehr“, solange die Leitung es nicht erlaubt.
3. **Die Gruppe nutzt die Funktion nicht.** Zum Beispiel gibt es ohne
   Dienstplan keine „Offenen Dienste“ und ohne Teamorganisation kein „Team“.
4. **Du bist in dieser Gruppe nicht als Mitglied eingetragen.** Dann gibt es
   keine eigene Zusage und keine eigene Anwesenheit.
