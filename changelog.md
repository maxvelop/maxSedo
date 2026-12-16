# Changelog

Was sich für Nutzer von maxsedo ändert, je Version. Die Anleitung steht in
[installation.md](installation.md).


## 10.2.0 — 16.12.2026 · Agent 10.1.8

### Hub
- **Eine eigene Adresse im LAN über macvlan:** mit `HUB_WEITERE_ADRESSEN` nennt das Zertifikat des
  Hubs auch die Adresse im internen Netz, über die der eigene Rechner ihn erreicht, und erneuert sich
  weiter selbst ([installation.md](installation.md), „Netz“).

### Backup
- **Die einheitliche Kopie von SQLite-Datenbanken gelingt wieder.** Seit 9.6 brach sie mit einem
  Fehler ab; ein Plan mit dieser Wahl sicherte die Datenbank nicht.

### Aktualisieren
Erst den Hub, dann jeden Agenten auf 10.1.8 („Agent Update“) — die Behebung im Backup steckt im
Agenten. Die Datenbank bleibt, wie sie ist: zurück auf 10.1.0 geht es über den Tag
(Abschnitt 4, „Zurück zu einer früheren Version“).

## 10.1.0 — 14.12.2026 · Agent 10.1.7

### Alarme
- **Seite „Alarme“** mit aktiven Alarmen, Verlauf, Regeln, Dienst-Checks, Wartungsfenstern und
  Stummschaltungen. Eigene Regeln für CPU, RAM, Platz, Last, Temperatur, Netz, Dienste, Container,
  Backups und Checks; quittieren mit Kommentar; Wiederholung, solange niemand quittiert.
- **Dienst-Checks** (Website, Port, Ping) vom Hub oder von einem Host aus.
- **Benachrichtigungen an Microsoft Teams, Matrix und Pushover;** je Kanal wählbar, welche Regeln und
  ab welchem Schweregrad.
- **Totmannschalter:** der Hub meldet sich regelmäßig bei healthchecks.io, Uptime Kuma oder einer
  eigenen Adresse; bleibt er aus, alarmiert der Dienst.
- **Hinweis, wenn eine neue Version von maxsedo erscheint** (einmal am Tag, ohne Anmeldung,
  abschaltbar in den Einstellungen).

### Protokoll und Syslog
- Das **Protokoll** spricht Sätze („Container web auf host-a neu gestartet“), filtert nach Konto,
  Host, Art, Ergebnis und Zeitraum, sucht im ganzen Bestand, zeigt jeden Eintrag einzeln und
  exportiert als CSV oder JSON.
- **Syslog:** das Protokoll, auf Wahl auch Alarme, an einen Syslog-Server (UDP, TCP oder TLS).

### Hosts und Hub
- **Hosts ohne SSH anbinden:** ein Befehl auf dem Host (Linux und Windows Server), mit Ablauf und
  Vorgaben für Name, Gruppen, Tags und Rollen. „Reparieren“ geht so auch ohne gespeicherten
  SSH-Zugang.
- **Den Hub umziehen:** Paket herunterladen, auf der neuen Maschine übernehmen, Agenten schicken
  ([installation.md](installation.md), „Den Hub auf eine neue Maschine umziehen“).

### VMs
- **VMs auf einen anderen Host ziehen.** An einer ausgeschalteten VM: „Zu anderem Host …“ —
  kopieren oder verschieben, mit Vorschau (Platz, Netze je Karte, Maschinentyp, Snapshots,
  Autostart). Die Daten gehen über den Hub, leere Bereiche bleiben leer, jede Platte wird am Ziel
  geprüft; Abbrechen geht jederzeit. Beim Verschieben wird die Quelle erst nach geprüfter Ankunft
  gelöscht. Funktioniert zwischen Hosts mit libvirt und zwischen Windows Servern mit Hyper-V.

### Sprache
- **Die Oberfläche auf Englisch.** Gewählt wird im Kontomenü unter „Sprache“; ohne Wahl gilt die
  Sprache des Browsers (der erste Wunsch mit Deutsch oder Englisch, sonst Englisch). Deutsch bleiben
  die Sätze des Protokolls und Meldungen des Hubs, in die ein Wert eingesetzt ist.
- Auf Deutsch stehen Mengen jetzt richtig in der Einzahl („1 Datei“ statt „1 Dateien“).

### Aktualisieren
Erst den Hub, dann jeden Agenten auf 10.1 („Agent Update“). Dienst-Checks über einen Host, der Umzug
des Hubs und das Ziehen von VMs brauchen den Agenten 10.1 — beim Ziehen auf beiden Hosts, unter Linux
dazu `qemu-img` und `qemu-storage-daemon` (wie für das Sichern von VMs als Ganzes); einem älteren
Agenten bietet der Hub sie nicht an. Bestehende Alarme laufen als vorgegebene Regeln weiter, offene
Alarme stehen im Verlauf, und jeder Kanal bekommt die neuen Kategorien „Regel“, „Dienst-Check“ und
„Neue Version“ dazu (abwählbar). Der Hub fragt einmal am Tag `ghcr.io` nach neuen Versionen — wer das
nicht will: **Einstellungen → Neue Versionen** aus. Syslog sendet erst, wenn er unter
**Einstellungen → Syslog** eingestellt ist. Die Oberfläche folgt ab jetzt der Sprache des Browsers;
wer Deutsch möchte und einen englischen Browser hat, wählt es einmal im Kontomenü.

**Von 8.10 kommend** (veröffentlicht sind 8.10.0 und 10.1.0; die Versionen dazwischen gibt es nicht
als Tag, ihre Abschnitte unten beschreiben, was sich geändert hat):
- **Neue Hauptversion:** der Tag `8` bringt 10.1 nicht. In `compose.yml` im Ordner des Hubs die
  Zeile `image:` von `ghcr.io/maxvelop/maxsedo-hub:8` auf `ghcr.io/maxvelop/maxsedo-hub:10` ändern,
  dann `sudo docker compose pull && sudo docker compose up -d`. Danach je Host **Agent-Update**
  (Agent 10.1.7).
- Jeder meldet sich einmal neu an. Das bestehende Konto ist Administrator; weitere Konten und Rollen
  legt er unter **Einstellungen → Benutzer** an.
- **Hinter einem Reverse-Proxy** gehören seine Adresse und die des Proxys in eine
  `compose.override.yml` (`MAXSEDO_ORIGINS`, `MAXSEDO_PROXIES`; [installation.md](installation.md),
  „Hinter einem Reverse-Proxy") — sonst weist der Hub Schreibzugriffe über den Proxy ab.
- Was ein Host für eine neue Funktion braucht, sagt maxsedo an der Stelle und bietet es unter
  „Software" an: `virt-install` für Hardware und Klonen von VMs, der SSH-Client für Backup-Ziele über
  SFTP, `rear` für das Systemabbild, `qemu-storage-daemon` für VMs im Backup und zum Ziehen,
  libguestfs für „Dateien aus dem Gast".
- Nach dem Einrichten des Backups das **Notfall-Kit** holen und getrennt von den Sicherungen
  ablegen. Eine als App installierte Oberfläche zeigt das neue Symbol erst nach erneutem
  Installieren. Die Oberfläche folgt der Sprache des Browsers.

**Zurück:** über den Tag in einer `compose.override.yml` ([installation.md](installation.md),
„Zurück zu einer früheren Version"). Die Agenten bleiben 10.1.7; wie ein älterer Hub mit ihnen
arbeitet, ist nicht gemessen.
- **Auf 8.10.0:** ein Hub 8.10.0 öffnet die Datenbank von 10.1, Hosts und Konten bleiben, und ein
  späteres Update auf 10.1 öffnet sie wieder (gemessen). 8.10.0 kennt aber keine Rollen und keinen
  zweiten Faktor: jedes Konto hat dort alle Rechte, auch ein Leser, und kein Code wird verlangt
  (gemessen). Löschen Sie vorher jedes Konto außer den Administratoren. Backup, Alarme und Projekte
  kennt 8.10.0 nicht; einen Windows-Host vorher über **Host entfernen** abbauen.

## 10.0.0 — 14.12.2026 · Agent 9.7.0

### Konten und Rechte
- **Neue Rolle „Verwalter“.** Was bisher jeder Bediener durfte und den Host tief verändert — Befehle
  vor und nach einem Backup, das XML einer VM, USB- und PCI-Geräte durchreichen, Pools anlegen, die
  Einstellungen unter „System“ — gehört jetzt dem Verwalter. **Beim Aktualisieren werden alle
  Bediener Verwalter:** niemand verliert etwas. Neue Bediener-Konten sind wieder eingeschränkt.
- **Gruppen und Tags für Hosts**, als Spalten und Filter in der Hostliste.
- **Rechte je Host und Gruppe:** ein Konto sieht auf Wunsch nur bestimmte Hosts und Gruppen, je mit
  eigener Rolle. Das gilt überall: Listen, Live-Daten, Terminal, Backup, Protokoll.
- **API-Tokens und Registry-Zugänge** lassen sich auf Hosts und Gruppen beschränken.

### Anmeldung
- **Passkeys:** anmelden mit Fingerabdruck, Gesicht, PIN oder Sicherheitsschlüssel — ohne Passwort
  oder als zweiter Faktor nach dem Passwort (Einstellungen → Konto → Passkeys). Passkeys brauchen
  eine https-Adresse mit Namen.
- **Sitzungen:** sehen, wo Ihr Konto angemeldet ist, und Sitzungen beenden (Einstellungen →
  Sitzungen); Administratoren auch für andere Konten.
- **Anmelderichtlinie** (Einstellungen → Anmeldung): wie lange Sitzungen gelten und für welche
  Rollen ein zweiter Faktor Pflicht ist.
- **Anmeldung über OIDC:** Keycloak, Authentik, Microsoft Entra ID und andere unter Einstellungen →
  „Anmeldung über OIDC“; Gruppen den Rollen zuordnen; wahlweise „Nur über OIDC anmelden“
  (Administratoren behalten das Passwort als Notweg). Anleitung:
  [installation.md](installation.md), „Anmeldung über OIDC“.

### Eigener Name und HTTPS
- **Eigener Name und Zertifikat** unter „Einstellungen → Hub“: von der CA des Hubs, hochgeladen
  oder automatisch über Let's Encrypt, ZeroSSL oder eine eigene ACME-CA (HTTP-01 oder DNS-01 mit
  Cloudflare, Hetzner, deSEC, DuckDNS, RFC 2136). Agenten verbinden sich weiter wie bisher.
- **Pfadpräfix:** hinter einem Reverse-Proxy unter einem Pfad wie `/maxsedo` betreibbar
  (`MAXSEDO_BASE_PATH`).
- **Schnellerer Start:** die Oberfläche lädt jede Seite erst, wenn sie gebraucht wird.
- **Am Telefon und Tablet** lassen sich alle Auswahlpunkte und Kästchen mit dem Finger treffen.

### Aktualisieren
- **Neue Hauptversion:** der Tag `9` bringt 10.0 nicht. In der Compose-Datei die Zeile `image:` von
  `ghcr.io/maxvelop/maxsedo-hub:9` auf `ghcr.io/maxvelop/maxsedo-hub:10` ändern, dann
  `sudo docker compose pull && sudo docker compose up -d`; danach je Host **Agent-Update** (der
  Agent bleibt 9.7.0 — nur wer noch einen älteren hat).
- Nach dem Update meldet sich jeder einmal neu an.
- Wer die Pflicht des zweiten Faktors einschaltet: API-Tokens von Konten ohne Faktor ruhen, bis
  dort ein Faktor eingerichtet ist.
- Für Let's Encrypt über HTTP-01 muss Port 80 des Hubs aus dem Internet erreichbar sein (in
  `compose.override.yml` `ports: ["80:80"]` oder den Proxy `/.well-known/acme-challenge/`
  weiterreichen lassen); sonst DNS-01. Eine als App installierte Oberfläche nach dem Einschalten
  eines Präfixes einmal neu installieren. Neue Benachrichtigung „Zertifikat über ACME“ (vorgewählt).
- Zurück auf 9.x: ein Hub vor 10.0 kennt die Rolle „Verwalter“ nicht — solche Konten melden sich
  dort ohne Rechte an. Vorher die Verwalter wieder zu Bedienern machen oder einen Administrator
  benutzen. Ein Hub 9.7 öffnet die Datenbank von 10.0; Gruppen und Tags bleiben darin und
  erscheinen nach dem Update wieder (gemessen).

## 9.7.0 — 14.12.2026 · Agent 9.7.0

### Backup
- **Schnappschuss je Dateisystem (Linux):** auf btrfs, LVM und ZFS sichert ein Plan aus einem
  Schnappschuss — alle Dateien vom selben Augenblick, auch bei laufenden Diensten. Andere
  Dateisysteme liest er weiter im laufenden Betrieb und sagt es im Lauf.
- **VMs als Ganzes:** VMs von libvirt und Hyper-V samt Platten, Firmware und Einstellungen sichern,
  auch im laufenden Betrieb. Zurück als neue VM, an den Ursprung oder einzelne Dateien aus dem Gast.
  „Dateien aus dem Gast“ braucht auf einem Linux-Host libguestfs (unter „Voraussetzungen“).
- **Systemabbild:** Windows Server über die Windows Server-Sicherung, zurück über die
  Windows-Wiederherstellung. Linux mit Relax-and-Recover (Paket `rear`, unter Debian 13 aus
  `trixie-backports`): ein Rettungsmedium im Stand, das die Platten wie im Original anlegt und den
  Stand über den Hub zurückholt; dafür stellt der Administrator einen Rettungscode aus.
  Gemessen: eine leere VM startet nach der Rettung mit dem Stand des Originals — Linux mit
  denselben Kennungen von Platten und Partitionen, Windows mit derselben Maschinenkennung.
- **Rollen:** den Rettungscode stellt der Administrator aus (mit dem Passwort des Kontos
  bestätigt); er gilt zwei Stunden bis zur ersten Verbindung, und er lässt sich widerrufen.

### Aktualisieren
Erst den Hub, dann jeden Agenten auf 9.7 („Agent Update"). Einem Agenten vor 9.7 bietet die
Oberfläche Schnappschuss, VMs und Systemabbild nicht an; seine Pläne laufen wie bisher. Für das
Systemabbild unter Linux braucht der Host das Paket `rear` (Debian 13 aus `trixie-backports`, ab
2.9) und unter UEFI `efibootmgr`; für VMs von libvirt `qemu-storage-daemon` (Paket
`qemu-utils` bzw. `qemu-tools`), für „Dateien aus dem Gast“ libguestfs (`libguestfs-tools` bzw.
`libguestfs`); unter Windows für das Systemabbild das Feature
„Windows Server-Sicherung“.

Zurück auf die Vorversion geht über deren Tag. Ein Hub 9.6 öffnet die Datenbank von 9.7 (gemessen);
Pläne mit Schnappschuss, VMs oder Systemabbild blendet er aus und führt sie nicht aus, sie bleiben
aber erhalten und erscheinen nach dem Update wieder. Die Stände solcher Pläne bleiben im Repository
und sind mit restic lesbar.

## 9.6.0 — 13.12.2026 · Agent 9.6.0

### Backup
- **Lagebild:** ein neuer Reiter unter **Backup** zeigt je Host, ob er geschützt ist — auch Hosts
  ohne Plan —, mit letztem Stand, nächstem Lauf, Zielen, letzter Prüfung und letzter Stichprobe.
- **Plan-Assistent:** fünf Vorlagen (ganzer Host nachts, Docker-Projekte mit Datenbanken,
  Konfiguration, Arbeitsdaten stündlich, Langzeit-Archiv), Ordner und Ausschlüsse im Ordnerbaum des
  Hosts wählen, die Größe eines Plans vorab schätzen.
- **Neue Ziele:** SMB-Freigabe mit eigenem Benutzer (Linux und Windows, ohne Einhängen), WebDAV
  (Nextcloud, ownCloud, SharePoint, NAS), Google Drive und OneDrive mit Anmeldung bei Google bzw.
  Microsoft. Der Agent bringt dafür rclone mit. Google Drive ist am echten Dienst gemessen (Sichern, Zurückholen, Prüfen, Vergessen). OneDrive: am echten
  Dienst noch nicht gemessen.
- **Vorlagen für Ziele:** Hetzner Storage Box (SFTP über Port 23, SMB, WebDAV; mit Unterkonten),
  Synology DSM 7.2 (SMB, SFTP, restic-REST-Server, WebDAV) und Nextcloud. Storage Box und Synology:
  am echten Dienst noch nicht gemessen.
- **S3 mit Object Lock:** die Probe am Ziel liest die Sperre des Buckets und sagt, ob sie zu „Wer
  bewahrt auf?" und zur Sperrfrist passt. Backblaze B2 über S3 braucht einen Anwendungsschlüssel.
- **Bandbreite je Ziel:** höchstens hoch- und herunterladen, in Mbit/s.
- **3-2-1:** ein Plan kopiert jeden Stand auf ein zweites Ziel, mit derselben Aufbewahrung.
- **Mehrere Läufe je Host:** je Repository einer, bis zu drei zugleich; ein Plan auf ein anderes
  Ziel wartet nicht mehr auf den laufenden.
- **Wartungsfenster je Plan:** Prüfung, Stichprobe und das Freigeben von Platz laufen nur darin.
- **Datenbanken als Dump:** Postgres, MySQL/MariaDB, MongoDB und Redis in Container-Plänen im
  laufenden Betrieb, je Datenbank ein eigener Stand; SQLite-Dateien als stimmige Kopie. Ein Dump
  lässt sich in den laufenden Container zurückspielen.
- **Zurückholen:** Zeitleiste der Stände, Suche über alle Stände, Vergleich zweier Stände,
  Herunterladen einer Datei oder eines Ordners (zip) im Browser, ein Container mit einem Klick und
  „genau auf den Stand" mit Vorschau dessen, was gelöscht würde.
- **Stand festhalten:** die Aufbewahrung behält ihn, bis Sie ihn loslassen.
- **Probe-Wiederherstellung (Stichprobe):** wöchentlich oder monatlich holt der Agent zufällige
  Dateien zurück und liest sie gegen ihre Prüfsummen.
- **Totmann-Ping** je Plan an healthchecks.io, Uptime Kuma oder eine eigene Adresse.
- **Wochenbericht** montags ab 8 Uhr über die Kanäle der Benachrichtigungen.
- **Der Hub sichert sich selbst:** Plan „Der Hub selbst" — Datenbank aus dem laufenden Betrieb und
  CA, ohne den Schlüssel der Zugangsdaten. Wie der Hub daraus zurückkommt:
  [installation.md](installation.md), „Den Hub zurückholen".
- **Notfall-Kit:** eine Textdatei mit allem, was jede Sicherung ohne maxsedo öffnet, und getrennt
  davon dem Schlüssel des Hubs.
- **Schlüssel erneuern:** ein Repository bekommt ein neues, eigenes Passwort; das alte öffnet es
  danach nicht mehr.
- **Repository einbinden:** die Stände eines Hosts aus einer früheren Installation wieder lesen
  und zurückholen.

- **Rollen:** Herunterladen aus einem Stand, Schlüssel erneuern, Repository einbinden, das
  Notfall-Kit (mit dem Passwort des Kontos bestätigt), der Plan „Der Hub selbst", eine neue
  Ping-Adresse und „Wochenbericht jetzt senden" gehören dem Administrator.
- **Neu nach außen:** der Hub spricht mit Google (`accounts.google.com`, `oauth2.googleapis.com`,
  `www.googleapis.com`) und Microsoft (`login.microsoftonline.com`, `graph.microsoft.com`, für US Government und China deren Adressen), nur
  beim Anmelden eines Ziels, und mit der Ping-Adresse eines Plans.

### Aktualisieren
Erst den Hub, dann jeden Agenten auf 9.6 („Agent Update"). Ein Agent vor 9.6 sichert weiter wie
bisher, aber ohne die neuen Ziele, Kopie, Dumps, Stichprobe, Assistent, Suche, Vergleich,
Herunterladen, Container mit einem Klick, „genau", Festhalten, Schlüssel und Einbinden; die
Bandbreite lässt er aus, und er nimmt je Host einen Lauf.

Den Wochenbericht abonniert ein bestehender Kanal nicht von selbst: unter **Einstellungen →
Benachrichtigungen** am Kanal „Wochenbericht des Backups" anhaken. Neue Kanäle haben ihn
vorgewählt.

Nach dem Update das **Notfall-Kit** holen und getrennt von den Sicherungen ablegen; nach jeder
Schlüsselrotation und jedem neuen Ziel neu.

Zurück auf die Vorversion geht über deren Tag. Dann gilt:
- Ein Repository, dessen Schlüssel erneuert wurde, und ein eingebundenes mit eigenem Passwort
  öffnet ein Hub vor 9.6 nicht — er leitet das Passwort aus dem des Ziels ab. Lesbar bleiben sie
  mit restic und dem Notfall-Kit.
- Ob ein Hub vor 9.6 die Datenbank von 9.6 öffnet: nicht gemessen. 9.6 legt nur neue Spalten an;
  wie ein älterer Hub Pläne und Ziele der neuen Arten behandelt, ist nicht gemessen.

## 9.5.0 — 13.12.2026 · Agent 9.5.0

### Windows
- **Windows 10 und 11 als Host** (Pro, Enterprise, Education; ab Windows 10 1809). Windows Home
  und Windows Server 2016 lehnt das Anbinden mit dem Grund ab.
- **Übersicht:** Edition und Build, Aktivierung, Domäne oder Arbeitsgruppe, Zeitquelle, warum
  Windows einen Neustart verlangt, Microsoft Defender und BitLocker je Laufwerk (nur Zustand und Art
  der Schutzvorrichtung, nie ein Schlüssel).
- **Updates mit Richtlinie:** was eine Gruppenrichtlinie für Windows Update vorgibt (WSUS,
  Automatik, Zeitplan, Aufschub), die Update-Dienste, der Verlauf; Updates ausblenden und wieder
  einblenden. Die Wartung im Fenster installiert nur, wenn keine Richtlinie selbst installiert.
- **Komponenten:** Rollen als Baum, Capabilities, auf Windows 10 und 11 die optionalen Features,
  Programme über winget (für alle Benutzer) — mit Vorschau und Schutzliste wie bei den Rollen.
- **Netz bearbeiten** je Netzkarte (IPv4, IPv6, DNS, Suffix, MTU, Routen) mit Rückkehr nach 60 s
  ohne „Behalten".
- **Speicher:** Datenträger, Partitionen und Volumes, Speicherpools, SMB-Freigaben mit Rechten und
  die Einstellungen des SMB-Servers. Was das System trägt, lässt sich nicht löschen oder
  formatieren; was ein Gerät leert, verlangt den eingetippten Namen.
- **Terminal** als echtes Pseudo-Terminal von Windows (ConPTY): Pfeiltasten, Vervollständigung,
  Strg+C, Editoren.
- **Remote-Desktop des Hosts im Browser** über den Agenten — RDP darf in der Firewall gesperrt
  bleiben; ein Administrator schaltet ihn ein und aus, nie gegen eine Gruppenrichtlinie.

### Behoben
- **Windows-Komponenten:** Capabilities, optionale Features und Programme aus winget ließen sich
  nicht öffnen — die Ansicht sprang zu den Paketen zurück.
- **VM anlegen** scheiterte auf Hosts mit libvirt (seit 8.13) mit „The PCI controller with
  index='0' must be model='pcie-root'".
- **Ein Klon einer VM aus einem Cloud-Image** bekam kein Netz: er richtet sich jetzt beim ersten
  Start selbst ein — eigener Hostname, eigene SSH-Hostschlüssel und machine-id, Netz für seine MAC.
- **VM löschen** meldete nach dem Ausschalten ein gebliebenes AppArmor-Profil.
- **Windows:** die Software-Liste zeigt die offenen Updates (KB) und Features ohne Version; das
  Detail einer Hyper-V-VM und der Download der Ereignisse scheiterten auf Windows Server.

### Aktualisieren
Nach dem Hub jeden Agenten auf 9.5 bringen („Agent Update"); was ein Agent davor nicht kann, bietet
der Hub für seinen Host nicht an. Ein Windows 10 oder 11 bindet erst ein Hub 9.5 an. Zurück auf 9.4.0
geht wie gewohnt über den Tag; die Datenbank ändert sich nicht.


## 9.4.0 — 13.12.2026 · Agent 9.4.0

### Virtuelle Maschinen
- **Neuer Assistent für VMs** (libvirt und Hyper-V): Quelle, Profil, Ressourcen, Prüfen. Eine VM
  entsteht aus einem Cloud-Image, einer ISO (auch im Dialog hochladen oder laden), einem
  vorhandenen Abbild (qcow2, raw, VMDK, VHDX, OVA) oder leer mit Netzstart. Das Profil „Windows"
  bringt Secure Boot, TPM 2.0, die passenden Geräte und die virtio-win-Treiber mit.
- **Mehrere Platten, CPU-Topologie, Brücken und VLAN**, „danach starten"; dieselben Felder im
  Reiter Hardware.
- **Optionen je VM:** Schutz vor Löschen, Startreihenfolge beim Hochfahren des Hosts, Vorlage,
  Umbenennen.
- **Pausieren, Speichern, Reset, Herunterfahren mit Frist.**
- **Vorlagen und verknüpfte Klone**; Speicher-Pools auf NFS, LVM und ZFS; Platten verschieben;
  Netze bearbeiten (DHCP-Bereich, feste Adressen).
- **Konsole:** Tastenkombinationen wie Strg+Alt+Entf, Text einfügen, Skalierung, Vollbild und ein
  eigenes Fenster.
- **Hyper-V:** Konsole im Browser wie VMConnect — angemeldet wird mit einem Windows-Konto, das
  Passwort sieht der Hub nie; dazu Speichern, Prüfpunkt-Typ, Integrationsdienste, dynamischer
  Speicher, Konfigurationsversion und TPM.

- **Rollen:** einen Pool auf NFS, LVM oder ZFS und eine Hyper-V-VM mit einer vorhandenen Platte
  legt nur der Administrator an.
- **Hyper-V-Konsole über http:** die Anmeldung ginge unverschlüsselt durchs Netz — die Oberfläche
  sagt es und verbindet nur nach Ihrem ausdrücklichen Ja; sicher ist sie über https.

### Behoben
- Einige Ablehnungen des Agenten (etwa beim Bearbeiten einer Netzschnittstelle) erschienen als
  Serverfehler statt mit ihrem Grund.

### Aktualisieren
Nach dem Hub jeden Agenten auf 9.4 bringen („Agent Update"): erst dann gibt es den neuen
Assistenten und die Hyper-V-Konsole. Zurück auf 9.3.1 geht wie gewohnt über den Tag; die Datenbank
ändert sich nicht.

## 9.3.1 — 13.12.2026 · Agent 9.3.1

### Behoben
- Ein lokales Konto oder eine Gruppe löschen schlug immer fehl („den Namen eintippen“) — jetzt
  wird gelöscht.
- Windows-Firewall: nahm man eine Änderung zurück, nachdem man zuvor eine andere behalten hatte,
  war auch die behaltene wieder weg. Das ist behoben.
- Auf Hosts, die cloud-init eingerichtet hat, galt der Anmeldebenutzer nicht als Konto mit sudo;
  maxsedo hielt darum ein anderes Konto für das letzte mit Adminrechten.
- Neue SSH-Schlüssel legt maxsedo mit den üblichen Rechten an (Ordner `.ssh` 700, Datei 600).

### Aktualisieren
Nach dem Hub jeden Agenten auf 9.3.1 bringen („Agent Update“). Zurück auf 9.3.0 geht über den Tag;
die Datenbank ist unverändert.

## 9.3.0 — 12.12.2026 · Agent 9.3.0

### Der Host
- **Neue Reiter:** System (Name und Zeit, Benutzer und Gruppen, Prozesse), Dienste & Aufgaben,
  Netz & Sicherheit (Schnittstellen, Routen und DNS, Firewall, offene Ports), Dateien und Journal —
  auf Windows mit den Wörtern von Windows (Lokale Benutzer, Geplante Aufgaben, Windows-Firewall,
  Ereignisanzeige). Die Docker-Netze eines Hosts stehen jetzt bei den Containern.
- **Firewall** von ufw, firewalld, nftables oder Windows bearbeiten. Jede Änderung an Firewall, Netz
  und SSH kehrt nach 60 s von selbst zurück, wenn Sie sie nicht behalten — und maxsedo sperrt nie
  den Weg zum Hub und zu SSH.
- **Benutzer, Gruppen, sudo und SSH-Schlüssel**; Timer, Cron und geplante Aufgaben mit
  Kalender-Assistent und „jetzt ausführen"; Prozesse beenden.
- **Journal und Ereignisanzeige** mit Zeitspanne, Stufe, Unit oder Kanal, ID und Suche, auch zum
  Herunterladen.
- **Datei-Explorer** für den ganzen Host: Geheimnisse wie Schlüssel und Passwörter zeigt er nie.
- **Automatische Updates und geplanter Neustart** (Linux) in einem Wartungsfenster, mit
  Benachrichtigung; Paketquellen (hinzufügen nur über https mit Signaturschlüssel, für apt, dnf,
  zypper, pacman und apk), gehaltene Pakete und der Verlauf.
- **Zeitserver** eintragen, die Uhr ohne Abgleich stellen.
- **Speicher:** ZFS-Platte ersetzen, Eigenschaften, Rollback, Pool importieren; NFS- und
  SMB-Laufwerke einhängen; Swap; SMART-Selbsttest.
- Ordner herunterladen geht jetzt auch auf Alpine-Hosts ohne GNU tar.
- Neue Schreibwege darf nur der Administrator; Dateien, Journal und Prozesse sehen Bediener und
  Administrator.

### Aktualisieren
Nach dem Hub jeden Agenten auf 9.3 bringen („Agent Update"): erst dann erscheinen die neuen Reiter
eines Hosts. Zurück auf 9.2.1 geht wie gewohnt über den Tag; die neue Tabelle stört 9.2.1 nicht.

## 9.2.1 — 12.12.2026 · Agent 9.2.0

### Behoben
- Im Deploy-Verlauf stand als Auslöser manchmal „unbekannt" statt Webhook, Konto oder Token.
- „Container bearbeiten" an einem Container eines Compose-Projekts meldete einen Serverfehler statt
  des Hinweises, die Compose-Datei zu ändern.

### Aktualisieren
Nichts zu tun; der Agent bleibt 9.2.0. Zurück auf 9.2.0 geht wie gewohnt über den Tag.


## 9.2.0 — 12.12.2026 · Agent 9.2.0

### Projekte
- **Neue Seite „Projekte":** jedes Compose-Projekt eines Hosts, auch eines ohne laufende Container,
  mit Start, Stopp, Neustart, Pull, Deploy und Down als Einheit. Down samt Volumes verlangt den
  eingetippten Projektnamen.
- **Vorschau vor dem Deploy:** was neu entsteht, was sich ändert und welche Dienste verwaist sind
  — die verwaisten können Sie mit entfernen lassen.
- **Verlauf und Rücksprung:** jeder Deploy steht mit Auslöser im Verlauf; auf den Stand eines
  früheren Deploys (Dateien samt `.env`, Images) kommen Sie mit einem Klick zurück.
- **Assistent** mit zehn Vorlagen, eigener Datei oder einem `docker run`-Befehl, der zu Compose
  wird; Variablen landen in einer `.env`, die nur der Besitzer lesen kann.
- **Variablen bearbeiten** direkt in der Oberfläche; Kommentare und Reihenfolge der `.env` bleiben.
- **Git als Quelle** (https mit Token oder ssh mit Deploy-Key) mit Abfrage im Takt, und ein
  **Webhook** je Projekt für GitHub, GitLab, Gitea oder Ihre CI.
- **Automatische Updates** je Projekt: melden (Vorgabe), automatisch nur im Wartungsfenster, mit
  Regeln für neue Versionen (nur Patch, Minor oder auch Major) und „Version ignorieren".
- **Projekte außerhalb von `/srv/docker`:** weitere Orte gibt ein Administrator je Host frei.

### Dateien, Volumes, Images, Container
- **Dateimanager** für Projekte und Volumes: anlegen, hochladen, herunterladen, umbenennen,
  löschen; Systempfade und die Daten des Hubs selbst sind geschützt.
- **Volumes** mit Größe und Nutzern; neue Volumes auch auf NFS oder SMB; unbenutzte löschen.
- **Images** mit eigener Seite (Schichten), Ziehen mit Fortschritt, taggen und Tags entfernen.
- **Container bearbeiten** (Umgebung, Ports, Labels, Neustart …) — misslingt es, ist der alte
  Container zurück; Grenzen ändern, umbenennen; Terminal mit Shell und Benutzer; Logs mit
  Zeitspanne und zum Herunterladen.
- **Netze** mit IPv6, IP-Bereich und Modus.

### Zugänge
- **Private Registries:** Zugänge unter „Einstellungen → Registries"; sie gelten für Pull,
  Deploy und die Update-Prüfung.
- **API-Tokens** für Skripte und CI, mit Rolle und Ablauf; die Beschreibung der API steht unter
  `/api/openapi.json`.
- **Agent-Update in Wellen:** erst ein Host, dann die übrigen; bei einem Fehler hält der Lauf an.

### Aktualisieren
Wie immer über „Deploy" am Container `maxsedo-hub` oder `docker compose pull && docker compose up -d`,
danach die Agenten aktualisieren (die neuen Funktionen brauchen Agent 9.2). Die Datenbank bekommt
neue Tabellen; ein Hub 9.1.0 öffnet sie weiter.

## 9.1.0 — 12.12.2026 · Agent 9.1.0

### Sicherheit
- **Fremde Seiten schreiben nicht mehr mit:** der Hub nimmt Schreibzugriffe und Kanäle (Terminal,
  Logs, Ereignisse) nur von seiner eigenen Adresse an. Eine andere Seite im selben Browser kann über
  Ihre Anmeldung nichts mehr auslösen. Hinter einem Reverse-Proxy: `MAXSEDO_ORIGINS` (unten).
- **Die Sitzung gehört zur Adresse:** läuft neben dem Hub auf demselben Rechner ein anderer Dienst,
  sieht der Browser ihm das Sitzungs-Cookie mit — benutzen kann er es nicht mehr.
- **Kritische Handlungen verlangen das Passwort** noch einmal (und den Code, wo eingeschaltet):
  Konten anlegen, Rollen und fremde Passwörter ändern, einen zweiten Faktor abschalten, Konten
  löschen. Die Bestätigung gilt zehn Minuten.
- **Sitzungen enden** nach sieben Tagen ohne Anfrage und spätestens 30 Tage nach der Anmeldung.
  Einen zweiten Faktor einzuschalten beendet die anderen Sitzungen des Kontos.
- Logs öffnet erst die Rolle Bediener; jedes Öffnen steht im Protokoll, ebenso Handgriffe über
  `docker exec … dist/admin/…`. Ein Konto, das das Protokoll flutet, steht dort zusammengefasst.
- Leser sehen keine Knöpfe mehr, die sie nicht drücken dürfen; an einem Host, der offline ist,
  sind die Knöpfe aus und sagen, warum.

### Backup
- **Zurückholen an den Ursprung mit Schutzliste:** der Agent, die Daten des laufenden Hubs und
  `/proc`, `/sys`, `/dev`, `/run` kommen nie zurück; Name, Schlüssel, Netz und Datenträger des
  Hosts sowie die Verwaltung von Docker und libvirt nur, wenn Sie sie einzeln wählen. Container,
  deren Daten zurückkommen, stoppt der Lauf und startet sie danach wieder. Der Lauf nennt, was er
  ausließ.
- **Wer bewahrt auf?** am Ziel: maxsedo, der Speicher (er nimmt nur an — maxsedo vergisst dort
  nichts; auch ein WORM-Ordner des NAS) oder maxsedo nach einer Sperrfrist (S3 Object Lock, B2
  File Lock).
- **Benachrichtigungen** auch für einen überfälligen Plan, einen abgebrochenen Lauf, einen Stand
  mit Lücken und eine gescheiterte Prüfung, Wiederherstellung oder Bereinigung; „läuft wieder nach
  Plan" entwarnt.
- Ein Container, der Systembäume des Hosts einhängt (`/`, `/etc`, `/boot` und ähnliche, etwa ein
  Monitor), sichert sie nicht mehr mit; seine Volumes bleiben im Stand.
- „Der ganze Host" liest die Dateien der VMs unter libvirt nicht mehr mit (Platten samt
  Basis-Ketten, NVRAM, Medien) und nennt sie im Lauf; eine laufende VM schriebe während des Lesens.
- **Container-Pläne je Compose-Projekt:** ein Plan nennt Projekte; ihre Container liest jeder Lauf
  neu, auch einen später hinzugekommenen. Fehlt ein genannter Container, sichert der Lauf den Rest
  und meldet, was fehlt, statt ganz zu scheitern. Der Container von maxsedo selbst wird nie
  gesichert.
- Ein **gescheiterter Lauf nach Plan** wird nach 5, 10 und 20 Minuten wiederholt, statt bis zum
  nächsten Termin zu warten.
- Images im Stand behalten ihren Namen und Tag (`docker load` stellt sie benannt wieder her).
- Ein Ziel auf demselben Datenträger wie eine gesicherte Quelle weist jeder Lauf ab — auch unter
  Windows. Ein Repository, das am Ziel fehlt, obwohl dorthin schon gesichert wurde, lässt den Lauf
  scheitern, statt still ein neues anzulegen. Das Passwort eines Ziels mit Ständen ist nicht mehr
  änderbar (die Stände wären sonst unlesbar).
- Liegt Docker nicht unter `/var/lib/docker`, gelten die Ausschlüsse dort auch für den echten Ort.
- **Windows:** legt VSS keine Schattenkopie an, gilt der Stand als lückenhaft und sagt es (restic
  las dann im laufenden Betrieb). An den Ursprung kommen nie der Ordner von Windows, Auslagerungs-
  und Ruhezustandsdatei, Schattenkopien und der Papierkorb zurück.
- Der Dialog eines Ziels warnt bei `http://` für REST-Server und S3. Die Schlüssel eines
  SFTP-Rechners fragt nur ein Administrator ab.
- Bei einer Sperrfrist am Speicher vergisst maxsedo einen Stand einen Tag nach Ablauf der Frist —
  der Speicher sperrt ab dem Hochladen.

### Container und Images
- Ein Image mit mehreren Tags: **Tag entfernen** nimmt nur diesen Tag ab; die Liste nennt alle.
- Die Suche trifft auch Image und Projekt (Container), Subnetz und Container (Netze) und Tags.
- Logs eines Containers mit TTY erscheinen ungeteilt; nach einem Abriss setzen Logs nach der
  letzten Zeile fort, statt Zeilen auszulassen.
- Der Reiter **Dateien** legt neue Dateien an (`.env` und Schlüssel mit Modus 600) und arbeitet nur
  im Projektordner des Containers; `/srv/docker` darf ein symbolischer Link sein; fehlt der Ordner,
  legt das erste Projekt ihn an.
- Pausierte Container lassen sich fortsetzen und stoppen; Projektordner mit Großbuchstaben lassen
  sich löschen; **Deploy** ist für ein Projekt außerhalb von `/srv/docker` aus, statt zu scheitern.

### Hosts und Pakete
- **„Alle installieren"** entfernt keine Pakete mehr nebenbei; die Vorschau nennt bei jedem
  Paketmanager, was dazukommt und was ginge, und die Schutzliste gilt. **Aufräumen** ist ein eigener
  Knopf.
- „Neustart nötig" vergleicht den laufenden mit dem neuesten installierten Kernel.
- Dienste: Stoppen, Neustart und Autostart aus warten, bis ein Lauf auf dem Host fertig ist.
  Auf Windows gibt es alle vier Starttypen (Automatisch, verzögert, Manuell, Deaktiviert), und
  beim Stopp des Agenten enden laufende Updates und Backups geordnet.
- Ein Logical Volume lässt sich löschen, auch wenn `/etc/fstab` es über UUID oder LABEL nennt.
- Hyper-V: Prüfpunkte werden über ihre Kennung zurückgesetzt und gelöscht — auch zwei mit
  demselben Namen. Eine neue VM der Generation 2 mit ISO startet von der Platte, solange sie leer
  ist, von der ISO; scheitert das Anlegen, ist die neue Platte wieder weg. Kritische Zustände
  (pausiert, gespeichert mit Fehler) erscheinen als solche.
- **Windows:** Windows-Updates, die eine Eingabe am Server verlangen, sind markiert und werden nicht
  angeboten; exklusive Updates installieren einzeln, und jedes Ergebnis steht im Lauf. Entfernen
  geht nur an Rollen und Features; Hyper-V lässt sich mit VMs darauf nicht entfernen. Der
  Neustart-Dialog nennt, was mit laufenden VMs geschieht. Warnungen beim Stoppen von sshd, WinRM,
  Remotedesktop, WMI und Hyper-V. Die CPU eines Hyper-V-Hosts kommt aus dem Hypervisor, das Netz
  ohne doppelte vEthernet-Karten; Dienst-Logs lesen die Quelle des Dienstes und öffnen sich jetzt auch
  (vorher schloss der Hub den Kanal jedes Windows-Dienstes). Angebunden werden nur Windows Server ab 2019.
- Fehlermeldungen des Hubs sind deutsch und tragen einen Code.

### Aktualisieren
- „Deploy" am Container `maxsedo-hub`, danach je Host **Agent-Update** auf 9.1.0. An den Ursprung
  zurückholen geht erst mit einem Agenten 9.1.
- Alle Sitzungen beginnen neu: einmal neu anmelden.
- **Hinter einem Reverse-Proxy** gehören seine Adresse und die des Proxys in eine
  `compose.override.yml` (`MAXSEDO_ORIGINS`, `MAXSEDO_PROXIES`;
  [installation.md](installation.md), „Hinter einem Reverse-Proxy") — sonst weist der Hub
  Schreibzugriffe über den Proxy ab.
- Ist Port 443 belegt, nimmt das Installskript 8443 (`HUB_TLS_PORT` in der `.env`).
- Die Datenbank bekommt neue Spalten. **Zurück auf 9.0:** sie bleibt lesbar; Ziele mit „Der
  Speicher bewahrt auf" oder einer Sperrfrist behandelt 9.0 wie gewöhnliche Ziele und vergäße dort.

## 9.0.0 — 10.12.2026 · Agent 9.0.0

### Neu
- **Windows Server als Host** — Windows Server 2019, 2022 und 2025 werden angebunden wie ein
  Linux-Host: über SSH (OpenSSH von Windows) mit einem Administrator. Der Agent läuft dort als
  Windows-Dienst. Sie sehen Auslastung, Hardware samt Zustand der Platten, Dienste, Netzkarten,
  das Ereignisprotokoll und die installierten Programme; Sie schalten Dienste, installieren
  Windows-Updates, fügen Rollen und Features hinzu oder entfernen sie (mit Vorschau), arbeiten im
  PowerShell-Terminal und starten den Host neu. Was der Host braucht:
  [installation.md](installation.md), „Windows Server als Host".
- **Hyper-V** — auf einem Windows Server mit der Rolle Hyper-V zeigt der Reiter **VMs** die
  Hyper-V-VMs: schalten, anlegen, ändern, Prüfpunkte anlegen, zurücksetzen und löschen, VMs löschen
  (nur die angehakten Platten), virtuelle Switches anlegen und löschen.
- **Backup für Windows** — Ordner und ganze Laufwerke, mit einer Schattenkopie (VSS); als Ziel auch
  ein eigenes Laufwerk oder eine Freigabe. Zurückholen in einen Ordner oder an den Ursprung.
- Prüfen mit einem falschen Passwort meldet jetzt „Das Passwort des Repositorys stimmt nicht"
  statt eines gefundenen Fehlers.

### Aktualisieren
- **Neue Hauptversion:** über den Tag `8` kommt 9.0 nicht. In `compose.yml` im Ordner des Hubs
  die Zeile `image:` von `ghcr.io/maxvelop/maxsedo-hub:8` auf `ghcr.io/maxvelop/maxsedo-hub:9`
  ändern, dann `sudo docker compose pull && sudo docker compose up -d` (oder „Deploy" am Container
  `maxsedo-hub`, nachdem die Zeile geändert ist).
- Danach je Host **Agent-Update** auf 9.0.0. Für Linux-Hosts ändert sich nichts an der Bedienung.
- Die Datenbank bleibt, wie sie ist.
- **Zurück auf 8.15:** vorher jeden Windows-Host über **Host entfernen** abbauen — 8.15 kennt
  keinen Windows-Agenten. Dann den Tag `8.15.0` wie unter „Zurück zu einer früheren Version".

## 8.15.0 — 10.12.2026 · Agent 8.12.1

### Neu
- **Mehrere Benutzer mit Rollen** — unter „Einstellungen → Benutzer" legt ein Administrator Konten
  an: **Leser** sehen den Zustand aller Hosts und lösen nichts aus (den Inhalt von Projektdateien
  wie `.env` lesen sie nicht), **Bediener** bedienen Hosts, Container, VMs,
  Pakete, Backups, Terminal und Konsole, **Administratoren** verwalten dazu Benutzer, Hosts samt
  Zugängen, Backup-Ziele, Benachrichtigungen und Einstellungen. Ein neues Konto meldet sich mit
  einem vorläufigen Passwort an und setzt dann ein eigenes. Was eine Rolle nicht darf, ist in der
  Oberfläche ausgegraut — und der Hub weist es ab.
- **Zweiter Faktor** — unter „Einstellungen → Konto": mit einer Authenticator-App (QR-Code), dazu
  zehn Wiederherstellungscodes für den Fall, dass das Telefon fehlt. Ein Administrator kann den
  Faktor eines anderen Kontos abschalten.
- **Protokoll** — wer hat wann was ausgelöst: jede Aktion, jede Anmeldung, jedes geöffnete Terminal,
  ein Jahr lang. Nur für Administratoren.
- **Benachrichtigungen** — über Webhook (auch Slack, Mattermost, Discord), ntfy, Gotify, Telegram
  oder E-Mail: Host offline, Backup gescheitert, Platte voll, SMART, RAID, Container unhealthy,
  Dienste, gesperrte Anmeldung, Zertifikat läuft ab. Jeder Alarm wird einmal gemeldet und
  entwarnt, wenn er vorbei ist; aktive Alarme stehen auch in der Übersicht.
- **Verläufe über 7, 30 und 90 Tage** in der Übersicht eines Hosts, mit Mittel und Spitze.

### Aktualisieren
- Der Hub aktualisiert sich wie gewohnt über „Deploy" am Container `maxsedo-hub`. Der Agent bleibt
  8.12.1.
- Ihr bestehendes Konto ist Administrator. Die Datenbank bekommt neue Tabellen.
- **Zurück auf 8.14:** die Datenbank bleibt lesbar, aber 8.14 kennt keine Rollen und keinen zweiten
  Faktor — jedes Konto hätte dort alle Rechte, und kein Code würde verlangt. Löschen Sie vorher
  jedes Konto außer den Administratoren.
- Ein Notfall ohne Telefon und ohne Wiederherstellungscode:
  `docker exec maxsedo-hub node dist/admin/anmeldung.js 2fa-aus <benutzer>`.

## 8.14.0 — 10.12.2026 · Agent 8.12.1

### Neu
- **Netz eines Hosts bearbeiten** — im Reiter „Netzwerke" unter „Schnittstellen": Brücken, VLANs
  und Bonds anlegen, ändern und entfernen, mit Adressen, Gateway, DNS, MTU und Ports. maxsedo
  schreibt in die Konfiguration, die der Host benutzt: netplan, `/etc/network/interfaces` oder
  NetworkManager.
  - **Zurück nach 60 Sekunden:** eine Änderung gilt sofort. Drücken Sie nicht „Behalten", stellt
    der Host nach 60 s den vorigen Stand wieder her — auch dann, wenn er maxsedo nach der Änderung
    nicht mehr erreicht. So schneidet ein Tippfehler keinen Host ab.
- **Reiter „Speicher"** an jedem Linux-Host: Platten und Partitionen, Einhängepunkte, LVM,
  RAID (mdadm), ZFS und Freigaben (NFS, SMB).
  - Eine leere Platte formatieren und einhängen (auf Wahl dauerhaft), LVM-Gruppen und -Volumes
    anlegen und vergrößern, ein RAID anlegen und prüfen, einen ZFS-Pool, Datasets und Snapshots
    anlegen, Ordner per NFS oder SMB freigeben.
  - maxsedo beschreibt nur Platten, die nichts tragen und nicht die Systemplatte sind, und löscht
    nur, was niemand benutzt. Ein freigegebener Ordner lässt sich erst nach dem Entfernen der
    Freigabe aushängen. Was
    Daten kostet, verlangt den eingetippten Namen. Ganze Pools, Volume-Gruppen und RAIDs löscht
    maxsedo nicht.
  - Fehlt ein Werkzeug (etwa `lvm2`, `mdadm`, `zfsutils-linux`, `samba`), nennt der Reiter das
    Paket; installiert wird es unter „Software".

### Aktualisieren
- Der Hub aktualisiert sich wie gewohnt über „Deploy" am Container `maxsedo-hub`. Danach je Host
  „Agent Update": Netz bearbeiten und Speicher brauchen den Agenten 8.12.1.
- Die Datenbank ändert sich nicht.

## 8.13.0 — 09.12.2026 · Agent 8.11.0

### Neu
- **Jede VM hat eine eigene Seite** — ein Klick auf die Zeile im Reiter „VMs" eines Hosts. Das
  gilt auch für VMs, die nicht mit maxsedo angelegt wurden.
  - **Konsole:** der Bildschirm der VM im Browser, mit Strg+Alt+Entf, Vollbild und „Nur ansehen".
    Die Verbindung läuft über maxsedo; am Host wird kein Port geöffnet.
  - **Hardware:** vCPUs, Arbeitsspeicher, Platten (neu, vorhandenes Volume, entfernen,
    vergrößern), CD-ROM und eingelegte ISO, Netzkarten, Startreihenfolge, VNC, TPM und
    durchgereichte USB- und PCI-Geräte. Was im Betrieb nicht geht, gilt ab dem nächsten Start —
    maxsedo sagt es. Ein PCI-Gerät, das der Host selbst benutzt, lässt sich nicht durchreichen.
  - **Snapshots:** anlegen, zurücksetzen, löschen. Geht es bei einer VM nicht, steht der Grund
    dabei.
  - **Klonen** einer ausgeschalteten VM.
  - **XML:** die Beschreibung der VM lesen und bearbeiten; gespeichert wird nur, wenn sich die VM
    inzwischen nicht geändert hat.
- **Netze und Speicher von libvirt** im Reiter „VMs": Netze anlegen (NAT, isoliert, an eine
  Brücke), starten, stoppen und löschen; Pools und Volumes anlegen und löschen; eine ISO von
  einer https-Adresse laden oder aus dem Browser hochladen.
- **Eine VM löschen, die nicht mit maxsedo angelegt wurde:** ihre Definition, dazu nur die Platten,
  die Sie anhaken. Eine Platte, die eine andere VM benutzt, und eine VM mit Snapshots löscht
  maxsedo nicht.

### Geändert
- Neue VMs speichern ihre UEFI-Variablen als qcow2; nur so lassen sich Snapshots anlegen. Eine
  bestehende VM stellen Sie auf ihrer Seite unter „Übersicht" um („NVRAM auf qcow2 umstellen",
  ausgeschaltet).
- „libvirt installieren" bringt die UEFI-Firmware und swtpm mit und schaltet das Netz `default` an.
- Löschen und Zurücksetzen verlangen den eingetippten Namen auch an der Schnittstelle (Feld
  `bestaetigung`), nicht nur im Dialog.
- Der XML-Editor nimmt nichts Neues an, was am Host wirkt und am Reiter „Hardware" vorbei ginge:
  keine Einträge im Namensraum qemu, Platten nur aus einem Pool oder als freie Platte des Hosts,
  Geräte nur, wenn der Host sie nicht benutzt. Was schon in der VM steht, bleibt bearbeitbar.
- USB-Geräte, die der Host benutzt (eine eingehängte Platte, eine Netzkarte in Betrieb), lassen
  sich nicht durchreichen; Platten in einem ZFS-Pool erkennt maxsedo.
- Die VM, in der der Hub läuft, lässt sich in maxsedo nur starten.

### Aktualisieren
- Der Hub aktualisiert sich wie gewohnt über „Deploy" am Container `maxsedo-hub`. Danach je Host
  mit libvirt „Agent Update": die neuen Teile brauchen den Agenten 8.11.0. Für „Hardware" und
  „Klonen" braucht der Host `virt-install` bzw. `virtinst`; fehlt es, sagt maxsedo es dort und
  bietet die Installation unter „Software" an.
- Die Datenbank ändert sich nicht.

## 8.12.0 — 09.12.2026 · Agent 8.10.0

### Neu
- **Backup:** Hosts und Container sichern, prüfen und zurückholen — mit
  [restic](https://restic.net), verschlüsselt und dedupliziert. Die neue Seite „Backup" führt
  Ziele, Pläne, Läufe und Stände; jeder Host hat denselben Aufbau als Reiter.
  - **Ziele** liegen außerhalb des Hosts: ein anderer Server oder ein NAS über SFTP (Synology,
    QNAP, TrueNAS, Storage Box), ein restic-REST-Server, ein S3-kompatibler Speicher, ein
    eingehängter Datenträger (USB-Platte, NFS, SMB) oder ein anderer Cloud-Speicher (Backblaze B2,
    Azure Blob, Google Cloud Storage, OpenStack Swift). Ein Ziel auf dem Datenträger des Systems,
    auf dem Host selbst oder auf dem Rechner, auf dem maxsedo läuft, nimmt maxsedo nicht an. Jeder
    Host bekommt am Ziel sein eigenes Repository mit eigenem Passwort.
  - **Pläne** sichern den ganzen Host, gewählte Ordner oder einzelne Container — je Container
    seinen Projektordner, seine Volumes, seine Beschreibung, was er außerhalb seiner Volumes
    geschrieben hat, und nach Wahl sein Image. Ein Container läuft dabei weiter,
    wird für das Lesen angehalten oder gestoppt und danach fortgesetzt; ein Befehl vor und nach dem
    Lauf deckt Datenbanken (etwa ein Dump). Zeitplan: stündlich, täglich, an Wochentagen,
    monatlich oder nur von Hand. Ein Lauf, der fällig war, während der Host aus war, wird einmal
    nachgeholt.
  - **Aufbewahrung** je Plan: die letzten n Stände, dazu Tage, Wochen, Monate, Jahre. Vergessen
    werden nur Stände dieses Plans.
  - **Zurückholen:** einen Stand durchsuchen, ganz oder in Teilen in einen neuen Ordner holen oder
    an den Ursprung — dort erst nach dem Eintippen des Hostnamens. Die Stände eines Hosts lassen
    sich auch über einen anderen Host lesen und dorthin holen, wenn der erste nicht mehr läuft.
  - **Prüfen:** das Repository wird nach Plan geprüft (wöchentlich die Struktur, monatlich dazu
    ein Teil der Daten) und auf Wunsch von Hand, auch vollständig.
  - Ein Plan, dessen letzter Lauf scheiterte, abbrach, überfällig ist oder nicht jede Datei lesen
    konnte („mit Lücken"), und einer, dessen Repository die Prüfung nicht bestand, steht auf der
    Übersicht unter den Hinweisen und am Reiter des Hosts.
- **Passwort des Ziels:** Sie vergeben es je Ziel. maxsedo speichert es verschlüsselt und zeigt es
  nie wieder an — bewahren Sie es außerhalb auf. Ohne das Passwort ist keine Sicherung lesbar,
  auch nicht für uns. Wie sich eine Sicherung ohne maxsedo zurückholen lässt, steht in der
  [Anleitung](installation.md) unter „Backup".

### Aktualisieren
- Der Hub aktualisiert sich wie gewohnt über „Deploy" am Container `maxsedo-hub`. Danach je Host
  „Agent Update": Backup braucht den Agenten 8.10.0, der restic mitbringt; auf dem Host muss nichts
  installiert werden. Für ein Ziel über SFTP braucht der Host den SSH-Client (Paket
  `openssh-client` bzw. `openssh-clients`); fehlt er, sagt maxsedo es beim Anlegen des Ziels.
- Für ein Ziel über S3 legen Sie den Bucket am Speicher an; das Repository darin legt maxsedo an.
- Ein Hub 8.11.0 öffnet die Datenbank von 8.12.0; die Tabellen des Backups lässt er liegen.


## 8.11.0 — 09.12.2026 · Agent 8.9.0

### Neu
- **Tabellen:** jede Tabelle lässt sich nach einer Spalte gruppieren („Gruppieren" neben
  „Spalten"), zeigt 50, 100, 150, 200, 250, 500 oder alle Zeilen (oben und unten rechts) und hat
  eine Auswahl mit Aktionen für mehrere Zeilen. Der Browser merkt sich die Einstellung je Tabelle.
- **Dienste:** mehrere Dienste auf einmal starten, neu starten, stoppen oder ihren Autostart
  schalten; die Aktionen eines Dienstes stehen sichtbar in seiner Zeile. Dienste, deren Start den
  Host herunterfährt oder schlafen legt (etwa `systemd-poweroff.service`), startet maxsedo nicht —
  dafür gibt es „Host neu starten".
- **Bestätigungen:** eine Aktion für mehrere Einträge nennt vor dem Ausführen jeden Eintrag.
- **Software:** der Abschnitt „maxsedo auf diesem Host" zeigt, was der Agent braucht, was nur der
  Anzeige dient und die Rollen Docker und libvirt — auch was fehlt, mit „Installieren". Die Liste
  darunter führt nur installierte Pakete. Statt „Voraussetzung" und „Werkzeug" gibt es ein
  Kennzeichen „maxsedo"; Pakete ohne Kennzeichen gehören zum System oder zu Ihnen.
- **Hardware:** je Datenträger Hersteller, Modell, Firmware, Seriennummer, Temperatur,
  Betriebsstunden, Verschleiß und der Zustand laut SMART; RAID-Verbünde (md) und ZFS-Pools;
  Board, BIOS, Startart und Secure Boot; Speichermodule mit freien Steckplätzen; CPU mit Caches und
  Sicherheitslücken; Netzkarten mit Treiber und Firmware; PCI- und USB-Geräte. In einer VM steht,
  was virtuell ist, statt „unbekannt". Für SMART braucht der Host `smartmontools`, für Module und
  Board `dmidecode`, für die Firmware der Netzkarten `ethtool` — alles bietet der Abschnitt unter
  Software an.
- **Docker-Netze:** anlegen (bridge, macvlan, ipvlan), löschen und Container verbinden oder
  trennen. Gelöscht wird nur ein Netz, an dem kein Container hängt — auch kein gestoppter, er
  startete sonst nicht mehr; `bridge`, `host` und `none` bleiben. Ein bridge-Netz auf dem Subnetz,
  in dem der Host selbst steht, lehnt maxsedo ab: der Host verlöre damit sein Netz.
- **Neues Logo** in der Oberfläche, als Favicon und als App-Symbol.

### Behoben
- **Helles Theme:** die Reiter im Dock (Terminal, Logs, Aufgaben) und farbige Log-Zeilen waren
  kaum lesbar.
- **Menüs in Tabellen:** ein geöffnetes Menü (Sortieren am Spaltenkopf, Aktionen einer Zeile)
  schloss sich von selbst, sobald neue Werte vom Host eintrafen.

### Aktualisieren
- Nach dem Update des Hubs je Host „Agent Update" (Agent 8.9.0). Bis dahin zeigt ein Host die
  Hardware im bisherigen Umfang, und Netze lassen sich dort nicht bearbeiten.
- Die Rollen Docker und libvirt stehen jetzt im Reiter Software des Hosts, nicht mehr in seinen
  Einstellungen.
- Eine installierte App zeigt das neue Symbol erst nach erneutem Installieren.
- Zurück auf 8.10.0: den Tag `:8.10.0` in einer `compose.override.yml` festlegen
  ([installation.md](installation.md), „Zurück zu einer früheren Version"); die Datenbank bleibt lesbar. Ein Agent 8.9.0
  arbeitet mit einem Hub 8.10.0 weiter.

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
  ([installation.md](installation.md), „Zurück zu einer früheren Version"); die Datenbank bleibt lesbar. Nur auf x86_64:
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
