# Changelog

Was sich für Nutzer von maxsedo ändert, je Version. Die Anleitung steht in
[installation.md](installation.md).


## 8.10.0 — 08.12.2026 · Agent 8.8.0

### Neu
- **Installieren mit einem Befehl:** `curl -fsSL https://raw.githubusercontent.com/maxvelop/maxSedo/main/install.sh | sudo bash`
  prüft zuerst Adresse, Ordner und Ports, installiert Docker, wenn es fehlt (nicht auf einem
  Hypervisor), startet den Hub, bindet den Rechner selbst als ersten Host an und nennt Adresse und
  Einmal-Code. Jeder Schritt geht weiter auch von Hand ([installation.md](installation.md)).
- **Ohne Konto und Token:** das Image ist öffentlich. `docker login` entfällt.
- **arm64:** das Image gibt es für x86_64 und arm64 — der Hub läuft auch auf einem Raspberry Pi
  mit 64-Bit-System.
- **Lizenz:** kostenlos nutzbar, ohne Gewähr ([LIZENZ.md](LIZENZ.md)); die Lizenzen der enthaltenen
  Software stehen in [FREMDLIZENZEN.md](FREMDLIZENZEN.md).

### Behoben
- **Das Zertifikat des Hubs läuft nicht mehr aus:** der Hub erneuert es von selbst, sobald es
  weniger als 60 Tage gilt — beim Start und im laufenden Betrieb. Vorher endete nach 825 Tagen die
  Verbindung jedes Agenten. Die Hosts merken davon nichts: sie vertrauen der CA.
- **Arch Linux:** „Alle installieren" ist auch ohne anstehende Updates wählbar: der Lauf gleicht
  ab, was das System an Paketen kennt, und installiert, was seither erschienen ist. Ohne diesen
  Abgleich lehnte „Pakete hinzufügen" ein Paket ab, das das System noch nicht kannte.

### Aktualisieren
- Wer mit `docker login` installiert hat, muss nichts ändern; die Anmeldung wird nicht mehr
  gebraucht (`sudo docker logout ghcr.io` entfernt sie).
- Der Agent bleibt 8.8.0: kein Agent-Update nötig.
- Zurück auf 8.9.0: den Tag `:8.9.0` in einer `compose.override.yml` festlegen
  ([installation.md](installation.md), Abschnitt 3); die Datenbank bleibt lesbar. Nur auf x86_64:
  für arm64 gibt es kein Image vor 8.10.0.

## 8.9.0 — 07.12.2026 · Agent 8.8.0

### Neu
- **maxsedo kommt als Image:** `ghcr.io/maxvelop/maxsedo-hub:8`, nach einmal `docker login` mit
  einem freigeschalteten GitHub-Konto. Die Anleitung ist neu geschrieben.
- **Aktualisieren per Knopf:** am Container `maxsedo-hub` zeigt maxsedo „Update verfügbar";
  **Deploy** lädt die neue Version und startet den Hub neu.
- **Update-Prüfung für private Images:** mit einem `docker login` als root sieht maxsedo auch
  neue Versionen privater Images aus ghcr.io, Docker Hub und Registries, deren Anmeldedienst auf
  demselben Host läuft (nicht etwa GitLab). Eine abgelaufene Anmeldung macht öffentliche Images
  nicht blind: dann fragt maxsedo ohne.

### Verbessert
- **Hosts anbinden:** auf einem Hypervisor (Proxmox VE oder ein Host mit libvirt) ist „Docker
  mitinstallieren" nicht mehr vorgewählt — Docker kann dort VMs an einer Bridge vom Netz trennen.
  TrueNAS nennt der Dialog vor der Installation als nicht unterstützt.

### Hinweis
- Die Update-Prüfung mit Anmeldung bringt der Agent 8.8 mit — „Agent-Update" im Menü des Hosts. Die
  Erkennung von Proxmox und TrueNAS beim Anbinden gilt sofort.

## 8.8.1 — 19.11.2026

### Behoben
- **Docker aufräumen** zeigt nach dem Lauf je Host „Aufgeräumt" und den neuen Stand; die
  Zusammenfassung bleibt über „Schließen" stehen.

## 8.8.0 — 19.11.2026

### Neu
- **Docker aufräumen** wählt je Host: jede Zeile eines Hosts hat ihr eigenes Häkchen.

### Verbessert
- **Docker aufräumen** ist schneller: der Build-Cache geht in Paketen statt Eintrag für Eintrag.
- Jeder Host zeigt sein Ergebnis, sobald er fertig ist, statt auf den langsamsten zu warten.
- **Volumes mit Inhalt:** gelöscht werden nur die, die der Dialog zeigt — was erst danach verwaist,
  bleibt.

### Hinweis
- Schneller und „Volumes mit Inhalt" gibt es mit dem Agenten 8.7 — „Agent Update" am Host.

## 8.7.0 — 18.11.2026

### Neu
- **Docker aufräumen** auf der Seite Images: unbenutzte Images, Build-Cache und verwaiste
  anonyme Volumes, mit Vorschau je Host. Volumes mit Inhalt nur auf Wahl. Dazu ein Hinweis, ob
  Docker die Container-Logs rotiert.
- **Container entfernen** löscht auf Wunsch die anonymen Volumes des Containers mit.

### Behoben
- **Aufräumen unter Software** entfernt jetzt auch die Rückstände deinstallierter Pakete;
  „autoremove" allein nahm sie nicht mit.

### Hinweis
- Beides braucht den Agenten 8.6 — „Agent Update" am Host.

## 8.6.0 — 18.11.2026

### Neu
- **Dienste** je Host: alle Dienste mit Zustand und Autostart, starten, stoppen, neu starten,
  Autostart an und aus, ihr Log im Dock.
- **Pakete suchen und installieren** aus den Quellen des Hosts — mit Vorschau, was dabei
  mitkommt.
- **Pakete entfernen**, restlos und mit Vorschau. Was den Host unbedienbar machte (Grundsystem,
  der laufende Kernel, was der Agent braucht), nimmt maxsedo nicht.
- **Fehlende Rollen und Werkzeuge** direkt in der Software-Liste installieren.
- **Netzwerke ohne Docker:** die Netz-Schnittstellen jedes Hosts.
- **Einstellungen** als eigene Seite: Label-Spalten der Container, Online-Abfragen, Passwort.

### Geändert
- Ein **VM-Neustart** ist sichtbar („startet neu"), Zustandswechsel stehen sofort da.
- **Telefon und Tablet:** Kopfzeilen ohne Umbruch mit Zeichen-Knöpfen, Terminal und Logs als
  Vollbild, saubere Reiter, kleine Kästchen.
- Suchfelder zeigen den Fokus grau statt rot. Updates und fehlende Teile sind in den Listen
  hervorgehoben.

### Hinweis
- Dienste, Paketsuche und Entfernen brauchen den Agenten 8.5 — „Agent Update" am Host.


## 8.5.0 — 18.11.2026

### Neu
- **Neue Oberfläche:**
  - Himbeere als Akzent, ein weicher Schimmer über die Seite, je Host die Farbe seines Systems;
  - aufgeräumte Kopfzeilen mit festen Knöpfen (Host: Terminal · Logs · Neustart … ·
    Einstellungen · ⋯; Container: Logs · Terminal · Neu starten … · Deploy … · ⋯);
  - am Tablet eine Schiene links, am Telefon eine Leiste unten und große Schnellknöpfe.
- **Dock** am unteren Rand: Terminal, Logs und **laufende Aufgaben** (Deploys, Paket-Läufe, VM
  anlegen) mit Protokoll, während die Seite bedienbar bleibt. Strg+` öffnet und schließt es.
- **Befehlspalette** mit ⌘K oder Strg+K.
- **Tabellen** blenden Spalten aus, wenn der Platz fehlt, statt seitwärts zu laufen. Aktionen
  erscheinen, sobald Zeilen gewählt sind.
- **Bestätigungen** sagen, was passiert. Bei Kritischem tippt man den Namen ein.
- **Container-Seite** mit Steckbrief, Grenzen, Verlauf und Health Check, **Host** mit Reiter
  Hardware.
- **Abhängigkeiten als Baum:** die direkten Pakete oben, darunter aufklappbar, wer welches Paket
  mit welcher Version verlangt; die Suche öffnet die Wege zu den Treffern.
- **Editor** im Reiter Dateien:
  - mit Hervorhebung, Reitern je Datei und der Ansicht „Änderungen“;
  - wurde eine Datei auf dem Host inzwischen geändert, bleibt die eigene Fassung erhalten und
    steht gegen den Stand des Hosts.
- **App-Symbol** in Himbeere.

### Geändert
- Die Seite **Einstellungen** gibt es nicht mehr:
  - Theme, Passwort und Version stehen im Menü am Konto (unten in der Navigation);
  - SSH-Zugänge stehen an den Hosts, Label-Spalten unter „Spalten“ der Container;
  - Online-Abfragen sind ein Schalter im Reiter Abhängigkeiten.

### Aktualisieren
- Nur der Hub; die Agenten bleiben auf 8.4.0.


## 8.4.0 — 17.11.2026

### Neu
- **VMs anlegen** auf einem Host mit libvirt (x86_64): aus einem Cloud-Image (Debian 13, Ubuntu
  24.04) mit cloud-init — Benutzer und SSH-Schlüssel, kein Passwort — oder aus einer ISO eines
  Pools. Die VM liegt im Pool `maxsedo` und startet mit UEFI; der Fortschritt steht im Reiter.
- **VMs schalten:** Start, Herunterfahren, Neustart und hartes Ausschalten jeder VM, je mit
  Bestätigung. **Löschen** nur für VMs, die maxsedo angelegt hat, ausgeschaltet.
- **Konsole** einer laufenden VM (seriell) im Reiter VMs, dazu die Adresse aus dem Gast und
  **Als Host anbinden** für eine angelegte VM.
- **Projekt anlegen** in der Containerliste: ein neuer Ordner unter `/srv/docker` mit einer
  `compose.yaml`, von Docker geprüft, auf Wunsch gleich deployt.

### Aktualisieren
- Erst den Hub, dann jeden Agenten: Anlegen, Schalten und Löschen gibt es ab Agent 8.4. Für eine
  VM aus einem Cloud-Image braucht der Host `xorriso` (unter **Software** → Voraussetzungen; die
  Rolle libvirt bringt es ab jetzt mit).


## 8.3.0 — 17.11.2026

### Neu
- **Abhängigkeiten je Container:** ein Reiter zeigt die Pakete, die das Compose-Projekt in seinen
  Dateien nennt — `package.json` mit dem Lockfile von npm, pnpm, yarn oder bun, `requirements.txt`,
  `pyproject.toml` mit Poetry oder uv, Pipenv, `go.mod`, Cargo, Composer, Bundler —, je Datei mit
  der verlangten, der installierten und der neuesten Version und den bekannten
  Sicherheitsmeldungen. maxsedo zeigt nur an; Updates spielt das Projekt selbst ein.
- **Online-Abfragen** für Abhängigkeiten, in den Einstellungen abschaltbar: der Hub fragt die
  öffentlichen Register und OSV (osv.dev) mit Name und Version der Pakete. Aus: nur der Stand aus
  den Lockfiles.
- **Verläufe:** die letzten 24 Stunden von CPU, Arbeitsspeicher, Netz, Datenträgern, Last und
  Temperatur je Host und von CPU und Arbeitsspeicher je Container, als Diagramm in der Übersicht
  und als kleine Linie in den Listen. Sie liegen im Arbeitsspeicher des Hubs und beginnen nach
  seinem Neustart neu.

### Geändert
- Der Baum des Projektordners liest Ebene für Ebene: in großen Ordnern stehen die Dateien der
  obersten Ebene immer darin.

### Aktualisieren
- Erst den Hub, dann jeden Agenten. Der Baum Ebene für Ebene kommt mit Agent 8.3; mit einem Agenten
  8.2 fehlen in großen Ordnern womöglich Dateien der obersten Ebene.

## 8.2.0 — 16.11.2026

### Neu
- **Software ist eine Liste:** installierte Pakete, ihre Updates sowie Voraussetzungen und Rollen
  in einer Tabelle, mit Kennzeichen (Sicherheit, Voraussetzung, Werkzeug, Rolle) und gemeinsamen
  Filtern; was fehlt, steht als „nicht installiert" darin. Kernel und Rückstände bleiben darunter.
- **Deutsche Paketbeschreibungen**, wo der Host die Übersetzungen hat (apt mit deutscher Sprache).
- **Reiter Dateien:** der ganze Projektordner als Baum, jede Textdatei zum Bearbeiten, Deploy oben;
  die Compose-Datei ist vorgewählt.
- **Mehr Werte je Host:** Netz und Datenträger, alle Dateisysteme, Swap, Wartezeit und Steal der
  CPU, Pressure, Temperatur, fehlgeschlagene Dienste, Zeitsynchronisation; Warnungen in der
  Hostliste.

### Geändert
- Der Reiter Compose ist in Dateien aufgegangen.
- Die Belegung einer Platte rechnet wie `df`.

### Behoben
- Der Host, auf dem maxsedo selbst läuft, ließ sich über SSH nicht erreichen (macvlan).

### Aktualisieren
- Erst den Hub, dann jeden Agenten. Baum, deutsche Beschreibungen und die neuen Werte kommen ab
  Agent 8.2.

## 8.1.0 — 16.11.2026

### Neu
- **Reiter Software** je Host, an einer Stelle: die Updates wie bisher, darunter **alle
  installierten Pakete** mit installierter und verfügbarer Version, Quelle, Architektur und
  Beschreibung, mit Suche und Filtern, darunter Voraussetzungen und Rollen. Was der Paketmanager
  nicht sagt, steht als „unbekannt" (apk nennt keine Quelle je Paket).

### Geändert
- Die Update-Liste zeigt die installierte und die verfügbare Version in zwei Spalten.
- Jeder Host zeigt dieselben Reiter. Fehlt Docker oder libvirt, sagen Container, Images, Netzwerke
  und VMs, warum, und bieten die Installation an, wo sie geht; ein Host, der nicht virtualisieren
  kann, sagt das im Reiter VMs.

### Behoben
- Ein Host mit apt, der noch nie `apt update` gesehen hat, zeigte „0 Updates"; jetzt steht dort
  „unbekannt — es gibt noch keinen Paketindex".

### Aktualisieren
- Erst den Hub, dann jeden Agenten. Die Liste der installierten Pakete erscheint ab Agent 8.1.

## 8.0.0 — 16.11.2026

Die erste Version, die sich auf einer fremden Maschine installieren und an fremde Hosts anbinden
lässt.

### Neu
- **Installation auf einer neuen Maschine** mit `docs/compose.yml`: der erste Start legt Schlüssel,
  CA und Zertifikat selbst an; das erste Konto entsteht mit einem Einmal-Code aus dem Log des Hubs.
- **Jeder Host mit systemd** auf x86_64 oder aarch64: Updates über den eigenen Paketmanager des
  Hosts — apt, dnf, zypper, pacman oder apk. Der Reiter Updates zeigt nur, was der Paketmanager
  kann: pacman und Tumbleweed nur das vollständige Upgrade, Kernel und Rückstände nur bei apt.
  Was ein Paketmanager nicht sagt (Sicherheit je Paket, ob ein Neustart aussteht), steht als
  „unbekannt".
- **Voraussetzungen beim Anbinden**: der Verbindungstest zeigt, was der Host hat und was fehlt;
  das Anbinden installiert Fehlendes über den Paketmanager des Hosts und bricht ab, wenn etwas
  Nötiges nicht zu haben ist.
- **Docker und libvirt als Rollen**: beim Anbinden wählbar (Docker vorgewählt, wenn es fehlt;
  libvirt nur, wo die CPU virtualisieren kann), später in den Reitern Docker und VMs.
- **Reiter Software** je Host: Voraussetzungen und Rollen mit Version, das Node des Agenten und das
  des Hosts.
- **Host bearbeiten**: Name, SSH-Zugang neu hinterlegen oder löschen, Hostkey ansehen und
  vergessen, Agent-Token neu ausstellen.
- **Eigener Schlüssel des Hubs** je Host: gespeichert wird ein Schlüssel, den der Hub beim Anbinden
  erzeugt und in `authorized_keys` einträgt, nie das eingegebene Passwort; Host entfernen nimmt
  ihn wieder heraus.
- **Label-Spalten** der Containerliste als Einstellung: Titel, Label und Wert, bis zu acht.

### Geändert
- Der Agent bringt sein eigenes Node mit (26.13.1): der Host braucht keines, und ein vorhandenes
  bleibt unberührt. Das Agent-Bundle gibt es je Architektur; es liegt im Image des Hubs.
- Das Installskript installiert kein Node mehr (früher NodeSource) und keine Hardware-Werkzeuge
  nur unter apt, sondern die Voraussetzungen nach dem Paketmanager des Hosts.
- `HUB_HOST` ist Pflicht: ohne die Adresse startet der Hub nicht.

### Aktualisieren
- Erst den Hub, dann jeden Agenten. Ein Agent vor 8.0 aktualisiert sich wie gewohnt; der neue Stand
  stellt danach den Dienst auf sein eigenes Node um und startet dafür einmal neu, sobald auf dem
  Host nichts läuft.
- Ein Host ohne `libatomic` (selten; die schlanken Images von Debian, Fedora, Rocky und openSUSE
  tragen sie nicht) läuft nach dem Update auf seinem bisherigen Node weiter; **Software →
  Fehlende installieren** holt die Bibliothek, der nächste Neustart des Agenten nimmt dann das
  eigene Node.
- Die Spalten einer Containerliste mit Label-Spalten heißen jetzt `label-1`, `label-2`, … : eine
  gemerkte Sortierung oder Auswahl der Spalten fällt einmal auf die Vorgabe zurück.
