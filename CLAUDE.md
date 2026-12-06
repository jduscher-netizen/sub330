# Trainings-App 2027 (Arbeitstitel: SUB330)

Nachfolger der SUB4-App. Persönliche Trainings-App für Jan, ersetzt im Alltag die Garmin-Connect-App. Die Garmin-App bleibt nur im Hintergrund als Brücke zwischen Uhr und Garmin-Server.

## Athletenprofil

| Wert | Stand |
|---|---|
| Laktatschwelle (LTHR) | 170 bpm |
| HFmax | 195 bpm |
| Gewicht | 85 kg, Ziel: 3 bis 4 kg Fett weniger |
| Uhr | Garmin Forerunner 970 |
| HM-Bestzeit | 1:44:42 (Marbella, 27.09.2026) |
| Marathon-Bestzeit | 3:59:09 (München, 11.10.2026) |

HF-Zonen (identisch in Garmin, Strava und App):

| Zone | bpm | Bedeutung |
|---|---|---|
| Z1 | bis 139 | Recovery |
| Z2 | 140 bis 149 | GA1 |
| Z3 | 150 bis 159 | GA2 / Grauzone |
| Z4 | 160 bis 171 | Schwelle |
| Z5 | ab 172 | VO2max |

Trainingsphilosophie: polarisiert 80/20.

## Ziele 2027

- WVV Halbmarathon Würzburg (voraussichtlich 23.05.2027): Sub 1:38 (Pace 4:38/km)
- Marathon im Oktober 2027: Sub 3:30 (Rennen noch festzulegen)
- VO2max steigern
- Kraulschwimmen lernen, Entscheidung über Triathlon 2028 im Laufe von 2027

## Wochenstruktur

- 3 bis 4 Läufe: Intervalle (VO2max), Schwelle/Tempo, Long Run, locker
- Gym mindestens 3x (Doppeleinheiten an einem Tag erlaubt)
- Padel 1x als freie Einheit, zählt als intensiv
- Rad auf dem Rollentrainer: optional, nur Z2
- Schwimmen 1 bis 2x, Technik

## Features (MVP)

### 1. Heute-Screen
- Trainingsbereitschaft wie in Garmin: Score 0 bis 100 plus Faktoren (Schlaf, Erholungszeit, HRV-Status, akute Last, Stress)
- Dazu HRV, Body Battery, Ruhepuls, VO2max
- Geplante Einheit des Tages mit Zielzone, Dauer/Distanz und Schuhempfehlung
- Bei niedriger Bereitschaft: Hinweis mit Vorschlag (lockerer laufen oder tauschen)

### 2. Trainingsplan
- Wochenansicht als Hauptansicht, dazu Phasenübersicht bis zum Rennen
- Jede Einheit mit Typ, Zone, Umfang und Status (geplant, erledigt, verpasst, verschoben)

### 3. Einfaches Umplanen
- Einheiten per Drag and Drop auf andere Tage ziehen
- Button "Tag fällt aus": App schlägt eine neue Woche vor, Jan bestätigt mit einem Tipp
- Regeln:
  - nie zwei harte Tage hintereinander (Intervalle, Schwelle, Long Run, Padel, Bein-Gym)
  - kein Bein-Gym am Tag vor Intervallen oder Long Run
  - Long Run hat Priorität vor Tempo, Tempo vor lockerem Lauf
  - verpasste lockere Einheit verfällt, harte wird verschoben oder gestrichen
  - Wochenumfang nie mehr als 10 % über Plan

### 4. Ist-Daten und Abgleich
- Garmin ist die einzige Datenquelle der App (Aktivitäten und Gesundheitswerte). Strava bleibt außen vor, weil Garmin ohnehin zu Strava synchronisiert
- Automatisches Matching geplant zu absolviert über Datum, Sportart und Dauer (Toleranz einstellbar)
- Jede Zuordnung manuell korrigierbar (Aktivität einer anderen Einheit zuweisen oder lösen)
- Sync-Status sichtbar: letzte erfolgreiche Synchronisation je Quelle, Fehlermeldung bei Problemen

### 5. Auswertung
- Zonenverteilung pro Woche (80/20-Check)
- Wochenumfang Laufen, Rad, Schwimmen, Gym
- Verlauf: VO2max, Ruhepuls, HRV, Gewicht
- Prognose HM und Marathon (Garmin Race Predictor)

## Lehren aus SUB4

- Strava-Aktivitäten wurden falsch den geplanten Einheiten zugeordnet: Matching jetzt regelbasiert und manuell korrigierbar
- Garmin-Sync war nicht nachvollziehbar: Sync-Status und Log jetzt Pflicht

## Technik

### Garmin
- Für Privatpersonen gibt es keinen offiziellen API-Zugang.
- Nutzung der inoffiziellen Python-Bibliothek `garminconnect` (python-garminconnect). Liefert Training Readiness inkl. Faktoren, HRV, Schlaf, Body Battery, Trainingsstatus, VO2max, Aktivitäten.
- Läuft nur serverseitig. Login-Tokens nie im Frontend.
- Risiko: Garmin kann Endpunkte ändern. Fehler müssen im Sync-Status sichtbar werden, die App darf dann nicht abstürzen.
- Jans Garmin-Konto hat Zwei-Faktor-Anmeldung. Ablauf:
  - Erst-Login per Workflow `garmin-login` (manuell gestartet): meldet sich mit `GARMIN_EMAIL`/`GARMIN_PASSWORD` an (`return_on_mfa=True`), Garmin schickt den Code. Jan tippt den Code in der App unter Profil › Garmin verbinden ein, die App legt ihn kurzzeitig in D1 ab. Der Workflow liest die Tabelle `garmin_mfa` bis zu 5 Minuten lang über die D1-API und schließt mit `resume_login` ab.
  - Danach speichert der Workflow die Tokens (`client.dumps()`) in der Tabelle `garmin_auth`.
  - Jeder stündliche Sync lädt die Tokens von dort (`login(tokenstore=<json>)`), schreibt erneuerte Tokens zurück und braucht kein Passwort und keinen Code.
  - Schlägt der Token-Login fehl: Sync-Status zeigt "Garmin neu verbinden", kein stiller Fehler.

### Strava
- Nicht in der App. Für Analysen im Chat nutzt Claude den Strava-Connector direkt.

### Zugangsschutz
- Eigener Login für genau einen Nutzer: Passwort aus dem Pages-Secret `APP_PASSWORD` (kommt per Deploy-Workflow aus dem gleichnamigen GitHub-Secret), danach signiertes HttpOnly-Cookie für ein Jahr (`functions/_lib/session.ts`).
- Alle `/api/*`-Endpunkte außer `/api/health`, `/api/login`, `/api/logout` verlangen das Cookie. Ohne `APP_PASSWORD` bleiben sie gesperrt (401).
- Fehlversuche werden in `login_attempts` gezählt: maximal 8 pro IP in 15 Minuten.
- Lokal: `.dev.vars` mit `DEV_NO_AUTH=1`. Beispieldaten ohne Anmeldung: `/?demo`.

### Stack (alles bei Cloudflare, ein Anbieter)
- Frontend: PWA (React + Vite), mobil zuerst, gehostet auf Cloudflare Pages
- API: Cloudflare Pages Functions (Workers) unter `/api/*`
- Datenbank: Cloudflare D1 (SQLite)
- Login: eigener Passwort-Login (siehe Zugangsschutz)
- Garmin-Sync: Python-Job per GitHub Actions Cron (stündlich 6 bis 22 Uhr), schreibt direkt über die Cloudflare-D1-API in die Datenbank (kein öffentlicher Schreib-Endpunkt)
- Deployment: GitHub Actions mit Wrangler
- Secrets ausschließlich in GitHub Secrets bzw. Cloudflare: `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, `GARMIN_EMAIL`, `GARMIN_PASSWORD`, `APP_PASSWORD`, `GH_ACTIONS_TOKEN` (fine-grained, nur dieses Repo, Actions: Lesen und Schreiben; kommt per Deploy als Pages-Secret für den Sync-Knopf), `ANTHROPIC_API_KEY` (KI-Coach)

### Datenmodell (Entwurf)
- `planned_sessions`: Datum, Typ, Zone, Umfang, Priorität, Status, verknüpfte Aktivität
- `activities`: Quelle, externe ID, Sportart, Start, Dauer, Distanz, HF-Daten, Zonenzeiten
- `daily_metrics`: Datum, Readiness-Score und Faktoren, HRV, Schlaf, Body Battery, Ruhepuls, VO2max, Gewicht
- `sync_log`: Quelle, Zeitpunkt, Ergebnis, Fehlermeldung
- `races`: Name, Datum, Distanz, Zielzeit

## Design

Konzept "Startnummer" im Look "Nachtlauf" (seit 18.10.2026, vorher grauer Asphalt): Die Trainingsbereitschaft erscheint auf dem Heute-Screen als Startnummer (helles Papier, Sicherheitsnadeln, gestrichelte Abrisskante) auf tiefem Nachtblau mit leichtem Lichtschein oben. Akzentfarbe Neon-Orange für Primärbuttons, aktiven Tab, Faktor-Balken und Sync-Knopf. Der Streifen oben hat die Farbe der Zone der heutigen Einheit. Das ist das eine auffällige Element; alles andere bleibt ruhig.

Referenz-Screens (Design-Canvas, Quelle in `design/`, noch im alten grauen Look; Farben gelten aus der Tabelle unten): https://claude.ai/artifact/9Sjd2fHqaiqrRy366v2uKt
- `design/Main.dc.html`: Heute
- `design/Plan.dc.html`: Wochenplan
- `design/Umplanen.dc.html`: Tag fällt aus
- `design/Verlauf.dc.html`: Verlauf und Datenquellen

Farben (CSS-Variablen in `src/styles.css`, Namen aus historischen Gründen "asphalt"):

| Token | Wert | Einsatz |
|---|---|---|
| asphalt | #0F1B2D | Hintergrund (Nachtblau) |
| asphalt-raised | #18263B | hervorgehobene Zeilen, Infoboxen |
| line | #25364F | Trennlinien, Balken-Hintergrund |
| text | #F2F5FA | Text auf Asphalt |
| text-muted | #9FB0C8 | Nebentext auf Asphalt |
| bib | #F6F8FB | Startnummer, Bottom Sheets |
| ink | #0F1B2D | Text auf bib und auf accent |
| accent | #FF6B2C | Primärbutton, aktiver Tab, Faktor-Balken, Sync-Knopf, Logo auf der Startnummer |
| z1 | #8EC5FF | Recovery |
| z2 | #2ED39A | GA1 |
| z3 | #FFE14D | GA2 |
| z4 | #FFA62B | Schwelle |
| z5 | #FF4D6D | VO2max |
| gym | #A9B8CC | Kraft |
| mobility | #C4A7FF | Mobility (Wochenziel) |

Schrift: Big Shoulders Display (Zahlen, Titel, Startnummer), Archivo (alle UI-Texte). Beide von Google Fonts.

Regeln:
- Zonenfarben nur für Zonen und Einheiten-Typen, nie als Deko; für Aktionen und Hervorhebung nur accent
- Inhalte als Zeilen mit Trennlinien, keine Karten-Raster
- Touch-Ziele mindestens 44 px, mobil zuerst (390 px Breite)
- Navigation unten: Heute, Plan, Gym, Verlauf, Profil (Leiste 56 px plus Safe Area, seit 19.10.2026 flacher)

## Umsetzungsreihenfolge

1. Projekt-Setup, Cloudflare (Pages, D1), Login, Datenmodell
2. Garmin-Sync (Readiness, Metriken, Aktivitäten) inkl. Sync-Log
3. Heute-Screen
4. Trainingsplan-Ansicht und Plan-Import
5. Matching und manuelle Korrektur
6. Umplanen mit Regeln
7. (entfällt vorerst) Strava-Anbindung, nur falls Garmin nicht reicht
8. Auswertungen

## Stand (18.10.2026)

- Schritt 1 erledigt: App live auf https://sub330.pages.dev (Beispieldaten: `/?demo`), D1 verbunden, Passwort-Login aktiv, Deploy per GitHub Actions bei jedem Push auf `main`.
- GitHub-Secrets vorhanden: `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, `GARMIN_EMAIL`, `GARMIN_PASSWORD`, `APP_PASSWORD`, `GH_ACTIONS_TOKEN` (seit 19.10.2026, Sync-Knopf funktioniert).
- Schritt 2 umgesetzt (Garmin-Sync), Garmin seit 18.10.2026 verbunden:
  - `sync/garmin_sync.py`: Trainingsbereitschaft inkl. Faktoren, HRV, Schlaf, Body Battery, Ruhepuls, Stress, akute Last, VO2max, Gewicht (heute und gestern) und Aktivitäten der letzten 3 Tage inkl. Zonenzeiten. Schreibt per D1-API (`sync/d1.py`, Datenbank-ID wird über den Namen `sub330` gesucht). Fehler einzelner Endpunkte brechen nicht ab, stehen aber in `sync_log`. Ohne gültige Tokens: "Garmin neu verbinden".
  - `sync/garmin_login.py`: Zwei-Faktor-Login, Fortschritt als `sync_log`-Eintrag mit `source = 'garmin_login'`
  - Workflows `garmin-login.yml` (manuell, startet danach direkt einen Sync) und `garmin-sync.yml` (nur `workflow_dispatch`). Beide in der Concurrency-Gruppe `garmin`.
  - Stündlicher Anstoß: Cloudflare Worker `sub330-cron` (`cron/`, Cron 4 bis 21 UTC, filtert auf 6 bis 22 Uhr Berlin) startet `garmin-sync` über die GitHub-API wie der Sync-Knopf (gemeinsamer Code in `functions/_lib/github.ts`). Kann er nicht starten, schreibt er den Grund in `sync_log`. Grund: GitHub hat den eigenen Zeitplan nur sporadisch ausgeführt. Deploy-Schritt mit `continue-on-error`, damit die App trotzdem veröffentlicht wird.
  - API: `GET /api/garmin` (Verbindung, letzter Login, letzte 10 Sync-Läufe), `POST /api/garmin/mfa` (Code speichern), `POST /api/garmin/sync` (startet den Workflow garmin-sync über die GitHub-API, braucht `GH_ACTIONS_TOKEN`)
  - Sync-Knopf: Tipp auf die Sync-Pille im Heute-Kopf oder "Jetzt synchronisieren" im Profil; die App wartet auf den neuen Eintrag in `sync_log` und lädt dann neu
  - UI: Profil › Garmin verbinden (Code-Eingabe, wartet auf das Ergebnis) und Sync-Protokoll
  - Tests ohne Netz: `cd sync && python -m unittest`
- Inbetriebnahme: in GitHub Actions "Garmin-Login" starten, Code in der App unter Profil eintippen.
- Plan bis zum HM steht (`plan/generate_plan.py` erzeugt `migrations/0004_plan_hm2027.sql`):
  - Laufen fest nach Tagen ab 26.10.2026 (Woche 1 von 30): Di Schwelle bzw. HM-Tempo, Do Intervalle (seit Migration 0005, Wunsch von Jan), Fr locker (nicht in Entlastungswochen), So Long Run. Wochen 1 und 2 nur locker nach dem Marathon, Entlastung in Woche 6, 9, 14, 18, 23, Testlauf 10 km in Woche 24, Rennen 23.05.2027.
  - Alles andere nur als Wochenziel ab 19.10.2026 in `week_targets` (gym, swim, padel, bike mit min/max): Jan entscheidet täglich, gezählt wird über die Garmin-Aktivitäten der Woche.
  - Plan ändern: Generator anpassen und als neue Migration ausgeben (die alte Migration nicht ändern, sie ist schon angewendet).
- Vorwoche 19. bis 25.10.: drei lockere Läufe (Di 30, Do 35, So 45 min), Migration 0006 aus `generate_plan.py --week0`.
- Plan-Screen: Wochenbilanz (Lauf-km, Läufe erledigt, harte Tage, 80/20, Wochenziele als Kacheln mit Ring, `src/components/FlexTiles.tsx`; Antippen zeigt die erledigten Tage) und pro Tag alle Garmin-Aktivitäten. Läufe werden in der Anzeige dem geplanten Lauf am selben Tag zugeordnet (vorläufig, das echte Matching ist Schritt 5).
- Heute-Screen: "Schon erledigt" (Aktivitäten von heute), Wochenziele und ein Hinweis, was heute passt (Regeln: nie zwei harte Tage hintereinander, kein Bein-Gym vor Intervallen oder Long Run), in `src/training.ts`.
- Gym-Tab: Trainingstagebuch (`gym_entries`, Migration 0007): Übung, Sätze, Wdh., Gewicht pro Tag. Bekannte Übungen schlagen die letzten Werte vor, Chips für Übungen vom letzten Mal, Antippen eines Eintrags zum Ändern oder Löschen. API `GET/POST /api/gym`, `PUT/DELETE /api/gym/:id`.
- Gewicht: Jans Waage ist nicht mit Garmin verbunden, deshalb Eingabe im Verlauf (`POST /api/weight`, schreibt `daily_metrics.weight_kg`). Der Heute-Screen ignoriert Zeilen, die nur ein Gewicht haben.
- Laufanalyse (wie bei SUB4, Garmin, Strava): Der Sync holt für Läufe und Rad zusätzlich Runden (`get_activity_splits`) und den Verlauf (`get_activity_details`, auf etwa 400 Punkte verdichtet) einmal je Aktivität, dazu Kadenz, Höhenmeter, Trainingseffekt usw. in `details_json` (Migration 0008). Aktivitätsfenster jetzt 7 Tage. Auswertung in `functions/_lib/analysis.ts`: Plan-Abgleich je Einheitstyp (locker: Anteil Z1 bis Z2; Intervalle: Z5-Zeit, erkannte Belastungen, Nachlassen; Schwelle/HM-Tempo: Z4-Zeit, Pace gegen 4:38/km; Long Run: Entkopplung), Urteil erfüllt/teilweise/verfehlt. Detailansicht `#/aktivitaet/<id>` (`src/screens/Activity.tsx`) mit Puls- und Pace-Verlauf, Zonen, Belastungen, Splits; erreichbar aus Plan, Heute und den Wochenziel-Kacheln.
- KI-Coach (`#/coach`, `src/screens/Coach.tsx`, `functions/api/coach.ts`, `functions/_lib/coach.ts`): Claude `claude-opus-5-5` mit `@anthropic-ai/sdk` in Pages Functions, Effort medium, `fallbacks: "default"` (Beta `server-side-fallback-2026-07-01`), gecachter Systemprompt mit Athletenprofil und Regeln. Nur lesende Werkzeuge: get_week, list_activities, analyze_activity, get_health, get_plan, get_gym_log. Gespräche in `coach_messages` unverändert gespeichert (inkl. Werkzeug-Aufrufe und Thinking-Blöcke, nur anhängen, nie nachträglich ändern). Pro Lauf zusätzlich "Einschätzung vom Coach" (Effort low), gespeichert in `activities.ai_comment`.
- Secret `ANTHROPIC_API_KEY` (GitHub, per Deploy als Pages-Secret). Ohne Schlüssel zeigen Coach und Einschätzung einen Hinweis. Lokal testbar gegen einen API-Nachbau über `ANTHROPIC_BASE_URL` in `.dev.vars`.
- Mobility (seit 21.10.2026): Wochenziel 2x in `week_targets` (Migration 0009, auch im Generator), ohne Garmin. Abhaken in der Mobility-Kachel (`manual_sessions`, `POST /api/manual`, `DELETE /api/manual/:id`).
- Läufe verschieben: Knopf "Verschieben" bzw. "Nachholen" an jedem offenen Lauf im Plan und auf Heute, Blatt mit den nächsten 14 Tagen und Warnungen nach den Planregeln (`src/components/MoveSheet.tsx`, `PATCH /api/session/:id`, ursprünglicher Tag in `planned_sessions.moved_from`).
- Gym-Tage Push, Pull, Legs (`gym_templates`, `gym_entries.day_type`): Tag wählen (der am längsten nicht trainierte ist "dran"), dann Übungen in fester Reihenfolge mit den Werten vom letzten Mal, die nächste offene Übung ist aufgeklappt, "Erledigt" springt weiter. Neue Übungen hängen sich an die Vorlage, Reihenfolge per "Reihenfolge und Übungen bearbeiten" (`PUT /api/gym/template`).
- Historie wird nicht nachgeladen, die App sammelt ab dem ersten Sync (Wunsch von Jan). Falls doch nötig: "Garmin-Sync" manuell mit Eingabe `days` (maximal 120).
- Nächster Schritt 3: Heute-Screen mit echten Daten prüfen und verfeinern.

## Offene Punkte (Stand 21.10.2026)

Von Jan gemerkt, in dieser Reihenfolge abarbeiten, sobald er sagt "weiter mit den offenen Punkten":

- [ ] KI-Coach freischalten: Jan legt `ANTHROPIC_API_KEY` als GitHub-Secret an und startet Deploy; danach erste echte Antworten und eine Lauf-Einschätzung gemeinsam prüfen
- [ ] Erste echte Laufanalyse prüfen: kommen Runden, Verlauf, Kadenz und Trainingseffekt von Garmin wie erwartet an (`laps_json`, `stream_json`, `details_json`)? Urteile plausibel?
- [ ] Heute-Screen mit echten Garmin-Daten prüfen und verfeinern (Schritt 3)
- [ ] Navigation unten auf dem iPhone 17 Pro Max bestätigen lassen (Höhe)
- [ ] Waage: Modell erfragen und prüfen, ob sie zu Garmin Connect exportieren kann; sonst bleibt die Eingabe im Verlauf
- [ ] Schritt 5: Matching geplant zu absolviert mit manueller Korrektur (bisher nur Anzeige-Zuordnung am selben Tag)
- [ ] Schritt 6 Rest: "Tag fällt aus" mit Wochenvorschlag (einzelne Läufe verschieben geht seit 21.10.)
- [ ] Erinnerung: `GH_ACTIONS_TOKEN` läuft im Oktober 2027 ab (Sync-Protokoll zeigt dann Fehler)

## Nebenprojekt: Haushaltskasse (`kasse/`)

Eigene kleine App für Jan und Milena: gemeinsame Ausgaben pro Monat, Abrechnung 50/50. Hat mit dem Training nichts zu tun und teilt nur das Repo.

- Eigenes Pages-Projekt `haushaltskasse` (https://haushaltskasse-2tf.pages.dev, live seit 04.11.2026), eigene D1-Datenbank `kasse`, Workflow `.github/workflows/kasse.yml` (läuft nur bei Änderungen unter `kasse/`; `deploy.yml` ignoriert diese)
- Gemeinsames Passwort: beim ersten Öffnen in der App festgelegt (PBKDF2-Hash in `settings`, `POST /api/setup` nur solange keins existiert). Ein GitHub-Secret `KASSE_PASSWORD` hätte Vorrang (Notfall, falls das Passwort vergessen ist). Danach Cookie für ein Jahr. Wer gerade bucht (Jan oder Milena), merkt sich das Gerät.
- Frontend ohne Build: `kasse/public/index.html` (HTML, CSS, JS in einer Datei). API in `kasse/functions/api/`: `GET /api/month/:yyyy-mm`, `POST /api/entries`, `PUT/DELETE /api/entries/:id`, `PUT/DELETE /api/settle/:month`, `DELETE /api/recurring/:id?month=`
- Buchungen mit Datum, Kategorie (wird aus dem Stichwort geraten), Zahler; Ausgleichszahlungen werden verrechnet; monatliche Wiederholungen (`recurring`) werden beim Abruf bis zum aktuellen Monat angelegt; ausgeglichene Monate sind gesperrt
- Design (seit 04.11.2026) nach iOS 26 Liquid Glass: Systemschrift (SF Pro, Beträge in SF Pro Rounded), Inhalte als gruppierte Listen auf #F2F2F7 bzw. Schwarz, Glas (Blur, Glanzkante) nur für die schwebende Ebene: Leiste unten (Monat wechseln, "+ Ausgabe"), Kopf beim Scrollen, Personen-Menü, Blatt, Hinweise. iOS-Systemfarben: Jan Blau, Milena Pink, Aktionen Grün, Grund flach. Seit 05.11.2026 nach Taste-Skill geprüft: Text mindestens 4,5:1 (im hellen Modus dunklere Textvarianten `--tint-text`, `--jan-text`, `--mil-text`, `--orange-text`, Primärknopf #1A7F37, leuchtendes Grün `--vivid` nur für Balken und Schalter), kein Violett (Miete-Symbol braun, Geliehen gelb), nichts unter 13 px, Lesetext 16 px, keine gesperrten Großbuchstaben, Knöpfe mit Verb und Objekt, Druck 1 px und .985, Hover nur mit Maus.
- Zweiter Tab "Rückzahlung" (`#rueckzahlung`): was Milena Jan außerhalb der Monate schuldet. Posten in `debt_entries` (Schulden: geliehen, urlaub, monat, sonstiges; oder Rückzahlung), Miete aus `rent_rules` berechnet (Jans Mehrkosten pro Monat, Milena trägt 50 %, am 1. fällig, nicht als Buchung gespeichert). API `GET/POST /api/debt`, `PUT/DELETE /api/debt/:id`, `POST /api/rent` (Mehrkosten ab Monat, 0 beendet). Ein Kassenmonat kann beim Ausgleichen "Auf Rückzahlung buchen" (`settlements.to_debt`, Posten mit `settle_month`, nur über Wieder-Öffnen änderbar).
- Startdaten aus Jans Notizen (Migration 0005): rote Liste 6.657 € (Juni +103 € als Schuld gewertet, Urlaub ursprünglich 2.216 € und Spanien 819 €, davon 500 € und 400 € schon zurückgezahlt, Migration 0006, Tage unbekannt, daher Monatsende), Miete 16 × 380 € (04/24 bis 07/25), 7 × 430 € (08/25 bis 02/26), ab 03/26 465 €, jeweils zur Hälfte. Stand 04.11.2026: 13.294,50 € offen.
- Gemeinsames Konto: Milena zahlt monatlich 200 € aufs Konto für gemeinsame Fixkosten, Jan nicht. Als monatliche Wiederholung "Gemeinsames Konto (Fixkosten)" (Ausgabe von Milena, ab 11/2026, Migration 0007), ihr Monatsbetrag sinkt dadurch um 100 €. Ändern oder beenden über die Buchung in der App.
- Aufteilung je Ausgabe (`entries.split`, Migration 0008): `half` halbe halbe (Standard), `M` nur für Milena, `J` nur für Jan. Im Blatt als Schalter "Aufteilung", nicht bei Ausgleichszahlungen und monatlichen Wiederholungen (die bleiben halbe halbe).
- Saldo (`BALANCE_SQL` in `functions/_lib/util.ts`, gleich `sums()` im Frontend): Ausgabe von Jan bringt Milenas Anteil (halbe halbe die Hälfte, nur für Milena alles, nur für Jan nichts), Ausgabe von Milena zieht Jans Anteil ab, Zahlung Jan an Milena plus, Milena an Jan minus; positiv heißt Milena schuldet Jan
- Lokal testen: Ordner `kasse` außerhalb des Repos kopieren (sonst greift `wrangler pages dev` die Konfiguration der Trainings-App), `wrangler d1 migrations apply kasse --local`, `wrangler pages dev public`

## Arbeitsweise

- Sprache in UI und Kommentaren: Deutsch
- Keine Gedankenstriche in UI-Texten
- Kleine, testbare Schritte; nach jedem Schritt kurz zeigen, was funktioniert
