# Supabase MCP Server (optional)

Ein MCP-Server gibt Claude Zugriff auf eine Datenbank, z. B. um Schema und Spalten mit den Freezed-Models zu vergleichen. Für die Entwicklung reicht dafür das **lokale Supabase** mit Testdaten.

## Empfehlung: lokales Supabase

Das lokale Supabase liegt unter `e2e/supabase/` und wird genauso aufgesetzt wie für die E2E-Abläufe (Docker, Supabase CLI, Testdaten; Schritte in `docs/testing.md`, Abschnitt „Run locally“):

```bash
supabase start --workdir e2e
supabase status --workdir e2e      # zeigt lokale URLs und Schlüssel
```

Dann einen MCP-Server auf die **lokale** Datenbank zeigen lassen, z. B. den lesenden Postgres-Server:

```bash
claude mcp add --transport stdio supabase-local -- \
  npx -y @modelcontextprotocol/server-postgres "<DB_URL aus supabase status>"
```

Die lokalen Schlüssel und URLs gelten nur für den eigenen Rechner und enthalten nur Testdaten. Nach der Arbeit: `supabase stop --workdir e2e --no-backup`.

## Keine Verbindung zur Produktiv-Datenbank mit vollen Rechten

- **Keinen Service Role Key** für einen MCP-Server verwenden. Er umgeht alle Zugriffsregeln (RLS) und gibt vollen Lese- und Schreibzugriff auf alle Mandanten.
- Wenn Produktivdaten wirklich nötig sind, dann höchstens mit einem **nur lesenden** Zugang und nur nach Absprache mit dem Owner.
- Zugangsdaten nie committen und nie in Doku, Issues, PRs oder Chats einfügen. Lokale Werte gehören in gitignorte Dateien (z. B. `.env`) oder direkt in die lokale MCP-Konfiguration.

## Beispiel-Fragen

```
Zeige mir die Struktur der Tabelle 'player'.
Welche Spalten hat die Tabelle 'attendance'?
Gibt es Unterschiede zwischen dem Schema und meinen Freezed-Models?
```
