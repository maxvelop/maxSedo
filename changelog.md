# Changelog

Was sich für Nutzer von maxsedo ändert, je Version. Die Anleitung steht in
[installation.md](installation.md).


## 11.4.2 — 28.12.2026 · Agent 11.4.2

Diese Version behebt, was nach einem harten Ende liegen blieb — einem Stromausfall, einem Reset oder einem
Neustart mitten in einem Vorgang. Bisher konnte danach ein Rest den nächsten Anlauf abweisen („gibt es
schon“, „liegt schon da“, „ist gesperrt“), bis jemand an der Maschine von Hand aufräumte. Jetzt räumt
maxsedo selbst auf: beim nächsten Start des Agenten oder beim nächsten Anlauf, und nur, was es selbst
angelegt hat und nichts mehr benutzt.

### Behoben
- **VM zurückholen** (libvirt und Hyper-V), an den Ursprung und als neue VM: Reste eines abgebrochenen
  Laufs weisen den nächsten nicht mehr ab. Unter Hyper-V steht eine VM, deren Zurückholen an den Ursprung
  unterbrochen wurde, danach wieder mit ihrer eigenen Platte da — oder, war der Lauf schon durch, mit dem
  zurückgeholten Stand.
- **VM als Kopie unter Hyper-V:** die Kopie hat ihren Namen und ihre getrennten Netzwerkkarten vom ersten
  Augenblick an, auch wenn der Lauf direkt danach abbricht.
- **Sicherung einer Hyper-V-VM:** ein Prüfpunkt, den Hyper-V nach einem Abbruch noch fertigstellte, blieb
  an der VM stehen. maxsedo findet ihn jetzt und gibt ihn frei.
- **„Sicherung löschen“ und „Festhalten“** scheiterten nach einem Stromausfall während einer Sicherung
  („repository is already locked“), bis wieder gesichert wurde.
- **Sicherungen nach einem Stromausfall, wenn Docker nicht antwortet:** maxsedo wartete ohne Ende, jeder
  Lauf wurde abgewiesen, und der Zeitplan stand still.
- **Systemabbild eines Windows Servers:** die Zwischenablage eines Laufs, den ein Stromausfall traf, blieb bis
  zur nächsten Sicherung liegen. Jetzt räumt sie der Agent gleich nach dem Start.
- **Eine Datenbank (SQLite) zurückholen** scheiterte nach einem unterbrochenen Versuch an dessen Rest.
- **VM anlegen, klonen, Platte verschieben, ISO laden** (libvirt): nach einem harten Ende ging derselbe
  Name nicht mehr; ein unterbrochener Klon stand als VM da, die vollständig aussah. Solche Reste entfernt
  der Agent beim nächsten Start.
- **Platte einer laufenden VM verschieben:** scheiterte das Kopieren, blieb die halbe Kopie im Zielpool
  liegen, und die Meldung nannte den Grund nicht. Jetzt wird sie entfernt, und der Grund steht da.
- **Kalte Migration:** das Ziel räumt nach einem Neustart nichts mehr unter einer VM weg, die schon
  angekommen ist; unter Hyper-V geht derselbe Name nach einem Abbruch wieder.
- **Startreihenfolge der VMs nach dem Einschalten:** eine VM, deren Start beim ersten Mal scheiterte
  (ein Netz von libvirt stand noch nicht), blieb aus. maxsedo versucht es jetzt dreimal.
- **Pakete und Updates im Wartungsfenster:** nach einem unterbrochenen Lauf endete unter Debian und
  Ubuntu jeder weitere mit „dpkg was interrupted“, unter Arch mit „could not lock database“. maxsedo
  schließt den unterbrochenen Lauf jetzt zuerst ab und nennt es im Protokoll.
- **Auto-Update mit neuem Tag:** nach einem Abbruch mitten im Update meldete jeder weitere Versuch
  „Nicht wörtlich in den Compose-Dateien … von Hand umstellen“.
- **Änderungen an Firewall, sshd und Netz mit „Behalten“:** fiel die Maschine vor der Bestätigung aus,
  galt die unbestätigte Änderung unter Windows bis zu zehn Minuten nach dem Start weiter. Jetzt kehrt
  maxsedo beim Start sofort zurück. Ein Vorgang, der dabei hängen blieb, sperrt die Maschine nicht mehr.
- **„Treiber-CD einlegen“ und neue Windows-VMs** scheiterten, wenn das Laden der Treiber-CD einmal
  unterbrochen wurde.
- **LVM:** eine Platte, die ein abgebrochenes Anlegen einer Volume Group zurückließ, lässt sich wieder
  für eine Volume Group wählen („Volume Group …“, „Um ein Gerät erweitern …“).
- **Umzug zu einem anderen Hub:** ein Agent, der mitten im Wechsel ausfiel, findet den neuen Hub.

### Aktualisieren
- Erst maxsedo, dann die Agenten aktualisieren: die Behebungen stecken in den Agenten und gelten je
  Maschine, sobald ihr Agent 11.4.2 meldet.
- Reste aus der Zeit davor kennt maxsedo nicht als seine eigenen: einen Ordner oder eine Datei, die ein
  abgebrochener Vorgang vor 11.4.2 liegen ließ, räumt es nicht von selbst. Die Meldung nennt den Pfad.

## 11.4.1 — 28.12.2026 · Agent 11.4.1

### Behoben
- **Sicherung einer laufenden VM nach einem harten Ausschalten des Hypervisors.** War der Hypervisor einmal
  hart ausgegangen (Stromausfall, Reset), scheiterte danach die Sicherung laufender VMs unter libvirt mit
  „Der Ordner der laufenden VM … ist nicht eindeutig zu finden“: libvirt lässt dann Ordner des vorigen
  Laufs liegen, und maxsedo fand zwei zur selben Nummer. Jetzt nimmt maxsedo den Ordner mit dem Namen der
  VM. Ausgeschaltete VMs waren nicht betroffen.
- **Sicherung einer VM, deren Sicherung das harte Ausschalten unterbrach.** Lief beim Ausschalten gerade
  eine Sicherung, blieb ihre Hilfsdatei liegen, und libvirt wies danach jede neue Sicherung dieser VM ab
  („store … for backup … exists“), bis die VM einmal aus- und eingeschaltet wurde. Jetzt räumt maxsedo
  die eigene Hilfsdatei vor dem Beginn weg — nur wenn an der VM kein Job läuft — und nennt es im Lauf.
- **VMs mit `&`, `<` oder `'` im Namen** lassen sich laufend sichern.

### Aktualisieren
- Erst maxsedo, dann die Agenten aktualisieren. Die Behebung steckt im Agenten des Hypervisors: sie gilt,
  sobald er 11.4.1 meldet. Danach die Sicherung noch einmal starten.

## 11.4.0 — 27.12.2026 · Agent 11.4.0

### Neu
- **Eine Lage, überall dieselbe.** „Braucht Aufmerksamkeit“ in der Übersicht, die Zahl an „Alarme“ in der
  Navigation und die Marke am Kopf einer Maschine zeigen die offenen Alarme — jede Art, im Ton ihrer
  Schwere. Was quittiert, stumm geschaltet oder in einem Wartungsfenster ist, zählt nicht als offen. Der
  Alarm einer VM steht an der VM, auch wenn in ihr kein Agent läuft.
- **maxsedo überwacht sich selbst.** Neue Alarme: eine Benachrichtigung kam nicht an, der Totmann wurde
  nicht erreicht, der Datenträger von maxsedo wird voll, die eigene CA läuft ab, die Uhr einer Maschine
  geht falsch (ab 60 Sekunden). Solange kein Benachrichtigungskanal oder kein Totmann eingerichtet ist,
  steht das als Hinweis in der Übersicht — einmal quittieren, und er ruht. Kann maxsedo nicht mehr
  alarmieren, meldet auch der Totmann den Fehler.
- **„Bald voll“.** maxsedo hält die Belegung jedes Dateisystems über Wochen fest und rechnet daraus, wann
  es voll ist; ab drei Tagen Daten steht die Angabe am Dateisystem, und eine Regel alarmiert vorher
  (Vorgabe: voll in weniger als sieben Tagen). Ein einmaliger Sprung — eine große Kopie — zählt nicht als
  Wachsen. Die Spalte „Platte“ nennt das vollste Dateisystem mit Namen.
- **Vom Alarm zur Ursache.** Jeder Alarm führt mit „Zur Ursache“ an die Stelle, um die es geht (die
  Maschine, der Dienst-Check, die Sicherung, die Einstellung), zeigt den Wert über die Zeit mit der
  Schwelle und sagt in der Nachricht, was los ist und was zu tun ist.
- **Teams.** Unter **Einstellungen → Teams** bekommt eine Gruppe von Konten gemeinsam Rechte an Maschinen
  und Gruppen. Ein OIDC-Anbieter kann seine Gruppen Teams zuordnen: wer beim Anbieter in der Gruppe ist,
  ist mit der nächsten Anmeldung im Team.
- **Recht an einer einzelnen VM, auch ohne Agent.** Ein Konto mit dem Recht an einer VM sieht genau sie
  und kann sie ein- und ausschalten, ihre Snapshots führen und — mit dem Recht „Terminal und Konsole“ —
  ihre Konsole öffnen; den Hypervisor und seine anderen VMs sieht es nicht. Eine VM mit Agent bekommt
  beim Hinzufügen beides: das Recht an ihrem Agenten und das an ihr als VM.
- **„Terminal und Konsole“ ist ein eigenes Recht** (Terminal einer Maschine und ihrer Container, Konsole
  einer VM, Remote-Desktop). Der Verwalter einer Maschine hat es immer, ein Bediener nur mit dem Häkchen
  an seinem Konto oder Team, ein Leser nie.
- **Auslastung jeder VM**, auch ohne Agent: CPU und Arbeitsspeicher in der Liste der Maschinen, auf der
  Seite der VM der Verlauf (unter libvirt auch Datenträger und Netz). Braucht Agent 11.4 am Hypervisor.
- **Klonen in einen anderen Speicher:** der Dialog fragt nach dem Ziel-Pool, zeigt den freien Platz und
  den Bedarf und klont nicht, wenn es nicht reicht.
- **Mehrere VMs auf einmal** starten, neu starten und herunterfahren — auch VMs ohne Agent; das Ergebnis
  steht je Maschine da.
- **Eine laufende Aufgabe abbrechen.** Ein Deploy, ein Pull oder eine Projekt-Aktion, die wartet oder
  läuft, lässt sich am Protokoll der Aufgabe abbrechen (Agent 11.4). Was schon geschehen ist, bleibt;
  derselbe Deploy noch einmal bringt das Projekt auf einen Stand.
- **Projektordner aus der Oberfläche aufnehmen.** Liegt ein Projekt außerhalb von `/srv/docker`, steht
  am Projekt und am Container „Ordner aufnehmen …“; die Liste der aufgenommenen Ordner steht über den
  Projekten einer Maschine. Nur der Administrator, mit dem Namen der Maschine.
- **Gesperrte Anmeldungen** sieht der Administrator als Liste und hebt eine Sperre dort auf. Die
  Anmeldeseite trägt „Zugang verloren?“ mit den Befehlen für den Notfall.

### Geändert
- **Neue Konten aus OIDC sehen keine Maschine,** bis sie Rechte oder ein Team bekommen. Wer es anders
  will, schaltet am Anbieter „Neue Konten sehen alle Maschinen“ ein. Ein Administrator sieht immer alle.
- **Verläufe überstehen ein Update:** die Kurven der letzten 24 Stunden sind nach dem Neustart von maxsedo
  wieder da, und eine Regel mit Dauer („seit zehn Minuten über 90 %“) beginnt nicht von vorn.
- **Zeiten in Nachrichten und Wartungsfenstern** rechnen in der Zeitzone von maxsedo (`TZ` in der `.env`)
  und nennen sie; bisher galt fest Mitteleuropa. Diagramme zeigen die Zeit des Browsers.
- **Alarme von maxsedo selbst** (Kanal, Totmann, Datenträger, CA) sieht nur, wer alle Maschinen sieht.
- **Eine VM aus einem Cloud-Image:** mit einem Passwort fragt `sudo` in der VM danach. Die Anmeldung über
  SSH mit Passwort ist eine eigene Wahl und verlangt dann mindestens zwölf Zeichen; ohne den Haken geht
  SSH nur mit einem Schlüssel.
- **vCPUs einer VM mit fester Topologie** (Sockel, Kerne, Threads): das Feld zieht die Kerne mit oder
  nennt die Zahlen, die möglich sind.
- Ein Projekt, das noch nie gestartet wurde, bietet „Deploy“ statt „Starten“.
- Verläufe für bis zu 2000 Container (bisher 1000); ist die Grenze erreicht, sagt es die Seite.
- Ein Konto zum Administrator machen fragt mit den Folgen nach.

### Behoben
- `passwort-setzen` (Notfall) fragt am Terminal zweimal verdeckt nach dem Passwort; bisher stand es am
  Bildschirm, und der Befehl wartete auf Strg-D.
- maxsedo erkennt den eigenen Container an seiner Kennung, nicht am Namen — auch wenn er anders heißt.
- „Passwort ändern“ steht nur noch an Konten, die ein Passwort haben.
- Unter Hyper-V stimmte die CPU-Auslastung einer VM nicht mit der der anderen Maschinen überein: sie war
  der Anteil am ganzen Server. Sie ist jetzt, wie überall, der Anteil an den vCPUs der VM.
- „VM löschen“ an einem Klon in einem anderen Pool: der Dialog nennt alle Platten, die mitgehen; ist der
  Pool gerade nicht aktiv, wird nichts gelöscht, statt die VM ohne ihre Platten zu entfernen.

### Entfernt
- **Alpine Linux als Maschine:** der Agent lief dort nie (musl), die Reste für `apk` sind entfernt. Das
  Installskript sagt an Alpine, woran es liegt.

### Aktualisieren
- Erst maxsedo, dann die Agenten aktualisieren. Auslastung je VM, Abbrechen einer Aufgabe, die Uhr einer
  Maschine und ein Passwort für die VM aus einem Cloud-Image brauchen Agent 11.4 an der Maschine; bis
  dahin sagt die Oberfläche es an der Stelle.
- **Terminal und Konsole:** Bediener und Verwalter, die es beim Update schon gibt, behalten das Recht. Ein
  Bediener, der danach angelegt wird, bekommt es nur mit dem Häkchen.
- **OIDC:** bestehende Konten sehen weiter, was sie sahen. Neue sehen keine Maschine — vor dem Update
  prüfen, ob das zu Ihrer Einrichtung passt, und sonst am Anbieter „Neue Konten sehen alle Maschinen“
  einschalten oder Gruppen Teams zuordnen.
- **Benachrichtigungen:** bestehende Kanäle bekommen die neuen Kategorien „maxsedo selbst“ und „Uhr“ dazu.
  Ohne Kanal oder ohne Totmann steht nach dem Update je ein Hinweis in der Übersicht; quittieren lässt
  ihn ruhen.
- **Zeitzone:** steht in Ihrer `.env` ein anderes `TZ` als `Europe/Berlin`, verschieben sich
  Wartungsfenster der Alarme auf diese Zone. Die Fenster einmal ansehen.
- **Windows mit Anwendungssteuerung** (AppLocker, WDAC): der Dienst des Agenten ist nicht signiert. Die
  Anleitung nennt die beiden Ordner, die dann nach Pfad freizugeben sind.
- Zurück zu 11.3: der Hub 11.3 öffnet die Datenbank von 11.4. Rechte aus Teams und an einzelnen VMs gelten
  dort nicht, und das Terminal steht wieder jedem Bediener offen. Wer danach erneut auf 11.4 geht: Bediener,
  die unter 11.3 angelegt wurden, haben „Terminal und Konsole“ nicht — am Konto einschalten.


## 11.3.0 — 26.12.2026 · Agent 11.3.0

### Neu
- **Die Oberfläche in neuem Kleid.** Messwerte leuchten in Smaragd, was maxsedo selbst tut (Sicherungen,
  Alarme, Updates) in Himbeere: Auslastung als Leiste aus Segmenten, Ringe mit dem Wert in der Mitte,
  Kurven mit Fläche. Ab 75 % wird eine Auslastung gelb, ab 90 % rot — überall gleich.
- **Übersicht:** oben die Kennzahlen mit Anteil, darunter „Auslastung“ — CPU und RAM im Mittel aller
  Maschinen über 1, 6 oder 24 Stunden, daneben die vollste Platte. Bis acht Maschinen stehen als Karten
  mit Zustand und Grund da, darüber als Tabelle.
- **Schalter statt Knopf für An und Aus:** Autostart, Zeitplan, Firewall-Regel, Kanal, Paketquelle,
  Anmeldung eines Kontos und mehr. Der Schalter legt sich erst um, wenn die Maschine die Änderung
  bestätigt hat. Neu starten, Logs, Ändern und Entfernen einer Zeile sind Zeichen; der Name steht beim
  Darüberfahren, mit der Tastatur und bei langem Druck da.
- **Protokoll eines Laufs** (Aufgaben, Anbinden, Sicherung, Deploy): Zeilen mit Nummer, Schritte, Fehler
  und Warnungen markiert; Suche, „nur Auffälliges“, Sprung je Schritt, Kopieren und Herunterladen.
- **Mehr Bilder, wo sie etwas sagen:** die Dauer der letzten Sicherungen und die Antwortzeit eines
  Dienst-Checks je Stunde als Balken mit Trendlinie; die Alarme nach Wochentag und Stunde als Karte;
  in Tabellen der Anteil als Balken (Images, Prozesse, Datenträger).

### Geändert
- **Software einer Maschine:** Docker und libvirt stehen mit ihrer Version oben bei den Fakten statt in
  einer großen Karte; Docker Compose gehört zu Docker und steht dort. „Nachrüsten“ zeigt nur, was sich
  einrichten lässt oder einen Blick braucht.
- **Backup:** „Geschützt“ zählt die Maschinen, von denen eine Sicherung als Ganzes gelungen ist. Bisher
  zählte auch mit, wessen Sicherung dafür eingerichtet, aber noch nie gelaufen war. Darunter steht,
  was den übrigen fehlt: nur Daten gesichert oder ohne Sicherung.
- Beim Laden steht ein Platzhalter in der Form des Inhalts statt „Wird gelesen …“.

### Behoben
- Der Text im Suchfeld der Übersicht ragte aus dem Rahmen.
- Am Telefon stand der Hinweis auf Agenten mit älterer Version mit einem Wort je Zeile.
- Übersicht: bei einem langen Namen des Betriebssystems fehlte der Punkt für online und offline, und
  die Zeile endete abgeschnitten.
- Speicher: ein ausgefallenes RAID-Mitglied trug das Wort „ausgefallen“ zweimal.

### Aktualisieren
- Hub und Agenten aktualisieren. Sonst ist nichts zu tun; die Datenbank bleibt, wie sie ist.
- Zurück zu 11.2: der Hub 11.2 öffnet die Datenbank von 11.3.


## 11.2.0 — 26.12.2026 · Agent 11.2.0

### Neu
- **https ist die Vorgabe.** Eine neue Installation nimmt die Oberfläche nur über https an. Eine
  bestehende bleibt über http erreichbar, bis Sie unter **Einstellungen → Hub → Sichere Verbindung**
  **Nur https** einschalten; solange sie unverschlüsselt läuft, sagt sie es. Der Rückweg steht in der
  Anleitung („https und „Nur https““).
- **Für das Netz einer Firma:** ein **Proxy** und **eigene CAs** unter „Proxy und eigene CA“ — für den
  Hub und jede Maschine, auch für Sicherungen, git und den Paketmanager; „Verbindung nach außen prüfen“
  sagt, woran es hängt. Das Installskript nimmt den Proxy schon beim ersten Lauf (mit Anmeldung: aus
  der Umgebung, siehe Anleitung). Agenten erreichen den
  Hub auch über einen **Reverse-Proxy** oder eine Firewall mit eigenem Zertifikat („Weg der Agenten“).
- **Anbinden mit einem Befehl braucht nur noch Port 443** — denselben wie der Agent.
- **„Verbindung testen“ prüft auch den Weg zurück** — ob die Maschine den Hub und ihre Paketquellen
  erreicht, dazu ihre Uhr — und ist Pflicht: ein Hindernis steht vor der Installation da, mit Adresse
  und Grund, nicht als Abbruch mittendrin.
- **Anbinden über SSH an mehr Maschinen:** fragt eine Maschine das Passwort nur im Dialog ab
  (keyboard-interactive), meldet sich maxsedo dort an. Nimmt sie kein Passwort, keinen Schlüssel oder
  verlangt sie einen zweiten Faktor, sagt die Meldung das und nennt den Weg ohne SSH.
- **Jetzt aktualisieren:** das Band zu einer neuen Version trägt den Knopf, wenn das Image des Hubs der
  Version folgt. Danach nennt ein Band die Agenten mit älterer Version und hebt sie in Wellen.
- **Adresse des Hubs ändern** (Einstellungen → Hub): die Agenten bekommen die neue Adresse über ihre
  Verbindung, ohne einen Befehl auf jeder Maschine. Die Liste nennt je Maschine, welche Adresse ihr
  Agent anspricht.
- **Fehlende Werkzeuge an der Stelle, an der sie fehlen:** „Auf dieser Maschine fehlt noch: … — Jetzt
  einrichten“ im Reiter Speicher, in „VM anlegen“, an der Hardware einer VM und an der Git-Quelle eines
  Projekts — statt eines Fehlers nach dem Klick.
- **Eine Windows-VM auf virtio umstellen** (libvirt): eine Karte im Reiter Hardware führt durch
  Treiber-CD, Vorbereiten und Abschließen, in der Reihenfolge, in der Windows danach startet. Daneben
  **Gast-Agent einrichten**, wo in einer VM keiner antwortet.

### Geändert
- Der Dialog heißt überall **Maschine anbinden**, sein Knopf **Anbinden**.
- Das Installskript des Agenten prüft zuerst, ob die Maschine den Hub erreicht, und ändert sonst nichts.
  Es arbeitet unter `/var/lib/maxsedo-agent` statt unter `/tmp` (ein `/tmp` ohne Ausführen hielt es auf).
- „Reparieren“ behält die Adresse, unter der ein Agent den Hub anspricht, nur noch, wenn der Hub sie
  führt (seine eigene oder eine weitere); sonst trägt es die des Hubs ein.
- Eigene Zusätze zur Umgebung des Agenten gehören in `/etc/maxsedo-agent/eigene.env` (Windows:
  `C:\ProgramData\maxsedo-agent\eigene.env`): „Reparieren“ schreibt nur die Datei von maxsedo neu.
- Zertifikat und CA des Hubs gelten ab einer Stunde vor ihrer Ausstellung: eine Maschine, deren Uhr
  etwas nachgeht, lehnt ein frisches Zertifikat nicht mehr ab.
- Der Hub meldet sich als nicht gesund, wenn der Datenträger seiner Datenbank voll ist (unter 32 MiB
  frei) — bisher antwortete er weiter, speicherte aber nichts mehr.
- Alpine Linux (musl) weist „Verbindung testen“ beim Namen ab; die Anleitung führt apk nicht mehr als
  Paketmanager einer Maschine.
- `HUB_HOST` ist ein Name oder eine IPv4-Adresse; eine IPv6-Adresse beendet den Start mit dem Grund.

### Behoben
- Ein Dialog, der noch im Ausblenden wieder geöffnet wurde, nahm keinen Klick mehr an.

### Aktualisieren
- Hub und Agenten aktualisieren; Proxy, weitere CAs, die Werkzeuge an der Funktion und die Umstellung
  auf virtio brauchen Agent 11.2.
- Nach dem Update läuft eine bestehende Installation wie bisher über http **und** https. Empfohlen:
  einmal über `https://<HUB_HOST>` anmelden und „Nur https“ einschalten.
- Wer in `/etc/maxsedo-agent.env` eigene Zeilen ergänzt hat: nach `/etc/maxsedo-agent/eigene.env`
  verschieben und `sudo systemctl restart maxsedo-agent`.
- Zurück zu 11.1: der Hub 11.1 öffnet die Datenbank von 11.2. „Nur https“, Proxy, eigene CAs und die
  weiteren CAs für den Weg der Agenten kennt er nicht — die Oberfläche antwortet dort wieder über http,
  Abrufe gehen direkt hinaus; die Einstellungen bleiben in der Datenbank und gelten nach dem nächsten
  Update wieder. Die Agenten gehen mit „Agent Update“ auf 11.1 zurück.


## 11.1.0 — 25.12.2026 · Agent 11.1.0

### Neu
- **Diese Maschine schützen.** Eine Wahl statt vieler Pläne: Was, Wohin, Wann, Prüfen. Wie gesichert wird,
  wählt maxsedo selbst — Systemabbild, Dateien, Anwendungen, bei einer VM über ihren Hypervisor.
  Vor dem Speichern steht da, wofür der Schutz reicht: einzelne Dateien, zurück auf einen früheren Stand,
  neue Hardware, zweites System — und was im Weg steht, mit dem Knopf, der es behebt.
- **Wiederherstellen fragt, was passiert ist** — einzelne Dateien, die Maschine auf einen früheren Stand,
  auf neuer Hardware oder als neue VM, als zweites System — und führt durch Zeitpunkt und Weg. Die Liste
  aller Sicherungen bleibt darunter.
- **Verschlüsselung ist ein Schalter.** maxsedo verschlüsselt mit einem eigenen Schlüssel; ein Passwort
  brauchen Sie dafür nicht. Die **Schlüsseldatei** laden Sie einmal und bewahren sie offline auf: sie
  öffnet die Sicherungen an jedem Speicherort, auch an später angelegten.
- **maxsedo sichert sich selbst**, sobald eine Maschine geschützt ist, an jedem Speicherort mit — immer
  verschlüsselt. Nach einem Verlust: maxsedo neu installieren, Speicherort und Schlüsseldatei nennen,
  **maxsedo wiederherstellen** — ohne getippten Befehl.
- **Anwendungen in Docker ohne Fragen.** Gesichert wird die Anwendung mit Daten, Einstellungen und dem
  Export ihrer Datenbank. Sie läuft weiter, wo das die Daten einheitlich hält; sonst hält maxsedo sie für
  die Dauer des Lesens kurz an und sagt es vorher mit der geschätzten Dauer. Mehrere Anwendungen kommen in
  einem Lauf zurück.
- **Windows Server über die Windows Server-Sicherung:** alle Laufwerke samt Systemstatus; SQL Server, Active
  Directory, Exchange und Hyper-V über ihre VSS-Schreiber, mit dem Urteil „anwendungskonsistent gesichert“
  je Anwendung. Das Feature richtet maxsedo mit einem Klick ein. Ist der Server eine VM an einem
  angebundenen Hypervisor, sichert maxsedo ihn als ganze VM; mit **Über Windows sichern** unter „Erweitert“
  sichert sich Windows stattdessen selbst.
- **Windows zurück ohne getippten Befehl:** maxsedo stellt das Abbild für eine begrenzte Zeit nur lesend im
  Netz bereit; die „Systemimage-Wiederherstellung“ von Windows findet es dort. Einzelne Dateien kommen aus
  derselben Sicherung.
- **Auch über Windows:** auf Wahl liegt die jüngste Sicherung eines Windows Servers zusätzlich im Format
  von Windows auf einer Freigabe oder Platte — lesbar ohne maxsedo, dafür unverschlüsselt und nur der
  jüngste Stand.
- **Als Kopie:** ein zweites System neben dem Original. Eine Linux-VM und ein Gerät vom Rettungsmedium
  bekommen einen eigenen Namen, eigene Kennungen und einen eigenen Agenten; wo das nicht geht, entsteht
  die Kopie mit getrennten Netzkarten, und der Lauf nennt die Schritte.
- **Die Rettung beginnt unter „Wiederherstellen“:** Rettungsmedium und Rettungscode direkt an der
  Sicherung, nicht mehr am Lauf im Verlauf.
- **Beleg je Maschine:** „Zuletzt probeweise zurückgeholt am …“ — jeden Monat holt maxsedo eine Auswahl
  aus den Sicherungen probeweise zurück.
- **Speicherort prüfen** fragt von jeder Maschine aus, die dorthin sichert, ohne dass Sie eine wählen.

### Geändert
- **Neue Wörter:** Sicherung statt Stand, Speicherort statt Ziel, löschen statt vergessen. Die Reiter
  unter „Backup“ heißen Maschinen, Wiederherstellen, Verlauf, Speicherorte und Erweitert.
- Eigene Pläne stehen unter **Backup → Erweitert** und laufen weiter wie bisher. Eine Maschine nur mit
  eigenen Plänen gilt nicht mehr als „geschützt“, sondern als „nur Daten gesichert“.
- Zeitplan und Wartungsfenster gelten in der Zeit der Maschine, nicht mehr in der des Hubs.
- Das Notfall-Kit heißt „Zugang ohne maxsedo“. Um maxsedo zurückzubringen, genügt die Schlüsseldatei.
- Eine neue VM aus einer Sicherung entsteht auf jedem Hypervisor derselben Art, nicht nur auf dem, der
  gesichert hat.

### Behoben
- Ein Windows Server mit einem Speicherort auf einer zweiten internen Platte nahm dieses Laufwerk samt
  allen früheren Sicherungen mit ins Abbild. Es bleibt jetzt draußen, und der Lauf sagt es.
- Windows-Firewall: direkt nach einer angenommenen Änderung stand noch die Liste von davor da.
- Unter Hyper-V ließ sich eine Sitzung „Dateien aus dem Gast“ weder anzeigen noch von Hand schließen.

### Aktualisieren
- Hub und Agenten aktualisieren; die neuen Wege brauchen Agent 11.1.
- Bestehende Speicherorte, Pläne und Sicherungen bleiben, wie sie sind. Schützen Sie danach je Maschine
  einmal mit „Schützen …“ — vorhandene eigene Pläne können daneben bleiben oder gehen.
- **Laden Sie die Schlüsseldatei** (Backup → Speicherorte) und bewahren Sie sie offline auf.
- Zurück zu 11.0: der Hub 11.0 öffnet die Datenbank von 11.1; der Schutz einer Maschine läuft dort als
  gewöhnliche Pläne weiter — mit zwei Ausnahmen: den Plan der Anwendungen („maxsedo entscheidet“) zeigt
  und fährt 11.0 nicht (er bleibt in der Datenbank erhalten), und
  ein Windows Server wird unter 11.0 nur mit den Systemlaufwerken gesichert, nicht mit allen.


## 11.0.0 — 24.12.2026 · Agent 11.0.0

### Neu
- **Maschinen statt Hosts und VMs.** Eine Liste zeigt alles als Baum: den Hypervisor und darunter seine VMs,
  gleich ob sie einen Agenten haben oder nicht. Jede Maschine hat eine Seite mit acht Themen (Übersicht,
  Container, VMs, System, Software, Netz & Sicherheit, Hardware, Backup). Eine VM ohne Agent zeigt dieselben Themen; was
  erst mit dem Agenten geht, nennt den Grund und bietet „Anbinden …“ an.
- **Konsole und RDP** — der Bildschirm einer VM und der Remote-Desktop einer Windows-Maschine — öffnen über
  einen Knopf im Kopf der Maschine, füllen das Fenster, gehen ins Vollbild oder in ein eigenes Fenster.
  Remote-Desktop verbindet nach einem kurzen Abriss von selbst neu.
- **Flüssigere Sitzungen.** Terminal, Logs, Bildschirm und Remote-Desktop laufen ab Agent 11.0 über eine
  eigene Verbindung je Sitzung; eine langsame Leitung hält nichts anderes mehr auf.
- **Herunterfahren** einer Maschine aus maxsedo.
- **Mehr bearbeiten statt nur anlegen und löschen:** Firewall-Regeln ändern, ein- und ausschalten, Ping
  erlauben; eigene Aufgaben ändern; Name und Shell eines Kontos; unter Windows Programme entfernen und ein
  Protokoll der Ereignisanzeige herunterladen.
- Der Zeitplan einer Aufgabe, die in maxsedo angelegt ist, steht in Worten da („täglich um 03:00“) statt als
  Ausdruck von systemd.
- **Die Zeit der Maschine.** Wartungsfenster und automatische Updates gelten in der Zeitzone der Maschine,
  nicht in der des Hubs; die Seiten einer Maschine zeigen ihre Zeit.
- **Befehlspalette** (Strg+K): jede Maschine, ihre Themen, Terminal, Logs, Neu starten, Herunterfahren,
  Starten; Container starten, stoppen, neu starten.
- **Große Bildschirme** ab 1920 px nutzen die Breite; Editor, Datei-Explorer und Ereignisse reichen bis zum
  unteren Rand des Fensters.
- Der Grund eines gesperrten Knopfs erscheint jetzt auch mit der Tastatur und am Telefon (antippen).

### Geändert
- **Die Adressen haben sich geändert:** alles einer Maschine liegt unter `/maschinen/…`. Lesezeichen auf
  `/hosts/…` und `/vms` zeigen „nicht gefunden“ mit dem Weg zur Liste.
- Überall heißt es „Maschine“ und „Hypervisor“ statt „Host“.
- Eine gefährliche Handlung an mehreren Maschinen, Containern oder Volumes verlangt die eingetippte Anzahl.
- Ein Konto mit der Rolle Leser sieht den Fortschritt eines Laufs, aber nicht mehr dessen Ausgabe.

### Behoben
- **Windows-Firewall:** der Schutz „SSH vom Hub bleibt offen“ galt auch dann als erfüllt, wenn keine Regel sshd
  erlaubte (Regeln von Store-Apps zählten mit). Jetzt zählt nur eine Regel, die sshd wirklich gilt.
- **Windows, offene Ports:** fast jeder Port stand als „offen“ da. Die Spalte sagt jetzt offen, gesperrt oder
  unbekannt — unbekannt, wo Windows die Entscheidung an etwas hängt, das maxsedo nicht lesen kann.
- **Windows-Firewall:** Regeln mit demselben Namen (etwa die Echo-Anfrage je Profil) lassen sich einzeln schalten.
- **Windows, Ereignisse herunterladen:** auch große Protokolle („alle“) laden, ohne den Speicher der Maschine zu
  füllen; über 256 MiB endet die Datei mit einem Hinweis.
- **ufw:** nahm man eine Änderung nicht an („Behalten“ blieb aus), standen die alten Regeln zwar wieder in den
  Dateien, galten aber erst nach dem nächsten Neuladen. Jetzt lädt maxsedo neu.
- **Aufgaben (Linux):** eine neue Aufgabe mit dem Namen einer früher gelöschten lief sofort nach dem Anlegen.
- Der Download aus der Ereignisanzeige ersetzt Passwörter und Tokens wie die Anzeige selbst.
- **Die Maschine, auf der maxsedo läuft:** an einer Installation mit dem Einzeiler ließ sich die VM, in der maxsedo
  selbst läuft, über ihren Hypervisor herunterfahren und ausschalten. Jetzt lehnt maxsedo das ab, ebenso das neue
  Herunterfahren an dieser Maschine und an ihrem Hypervisor, und nennt den Grund am Knopf.
- **Firewall mit nftables:** beim Anwenden einer Änderung galt für einen Augenblick keine Regel. Jetzt tauscht
  maxsedo die Regeln in einem Zug.
- **Windows-Firewall:** fast keine Regel ließ sich ausschalten (jede, die an einem Programm oder Dienst hängt). Jetzt
  ist nur gesperrt, was den Zugang über SSH oder den Weg zu maxsedo kosten kann, und der Knopf sagt es vorab.

### Aktualisieren
- Hub und Agenten aktualisieren. Herunterfahren, die neuen Bearbeitungen, die Zeit der Maschine und die
  eigene Verbindung je Sitzung brauchen Agent 11.0.0; ein älterer Agent arbeitet weiter wie bisher.
- Solange ein Agent 11.0.0 seine Zeitzone noch nicht gemeldet hat, warten Wartungsfenster und Auto-Updates.
- Zurück auf 10.16.0 mit nftables: ein Agent 10.16.0 kennt ausgeschaltete Regeln und Ping-Regeln nicht. Bei der
  nächsten Änderung der Firewall gälte eine ausgeschaltete Regel wieder, und Ping-Regeln entfielen — solche Regeln
  vor dem Zurückgehen entfernen.
- Zurück auf 10.16.0 geht: ein Hub 10.16.0 öffnet die Datenbank von 11.0.0 (gemessen am 24.12.2026 an einer
  frisch von 11.0.0 angelegten Datenbank).

## 10.16.0 — 24.12.2026 · Agent 10.16.0

### Neu
- **Vorbereitung für die Maschinen-Ansicht.** maxsedo führt jede Maschine jetzt intern als einen
  Eintrag, gleich ob sie ein Rechner mit Agent, eine VM mit Agent oder eine VM ohne Agent ist, und
  erkennt eine VM mit Agent an der Kennung ihres Systems statt an der Netzwerkadresse. In der
  Oberfläche ändert sich mit dieser Version noch nichts.
- Schnittstelle: `GET /api/maschinen` nennt die Maschinen als Baum.

### Aktualisieren
- Hub und Agenten aktualisieren. Erst ein Agent ab 10.16.0 nennt die Kennung seines Systems.
- Zurück auf 10.15.0 geht: ein Hub 10.15.0 öffnet die Datenbank von 10.16.0.

## 10.15.0 — 23.12.2026 · Agent 10.15.0

### Neu
- **Systemabbild mit einem Klick vorbereiten.** Fehlt auf einem Linux-Host das Programm für das
  Rettungsmedium (ReaR) oder ist es zu alt, richtet der Plan-Assistent es mit „Jetzt einrichten“ ein.
  Unter Debian 13 trägt maxsedo die nötige offizielle Paketquelle `trixie-backports` dabei selbst ein;
  ein Terminal ist nicht mehr nötig. Aus dieser Quelle kommt nur ReaR.

### Behoben
- Ein installiertes, aber zu altes ReaR hieß unter „Software“ zugleich „zu alt“ und „aktuell“, und es
  gab keinen Knopf dafür. Jetzt steht dort die nötige Version mit „Aktualisieren“.
- Lässt sich die nötige Version nicht laden, nennt der Vorgang den Grund und installiert nichts, statt
  die zu alte Version zu installieren.

### Aktualisieren
- Hub und Agenten aktualisieren. Das Einrichten unter Debian braucht den neuen Agenten.

## 10.14.0 — 23.12.2026 · Agent 10.14.0

### Neu
- **„Wiederherstellen“ zeigt Ihre Sicherungen sofort.** Sie sehen je Host und Ziel, wie viele Stände es
  gibt und von wann der jüngste ist, ohne vorher Ziel und Host zu wählen und „Stände lesen“ zu
  drücken. maxsedo liest die Listen nach jeder Sicherung selbst neu; „Aktualisieren“ liest sie auf
  Wunsch am Ziel. Hosts ohne Sicherung stehen mit „Plan anlegen“ dabei.
- **Zurückholen mit einem Assistenten.** Ein Knopf je Stand statt fünf Symbolen: Der Assistent fragt,
  was zurück soll, was genau und wohin, und fasst am Ende zusammen, was geschieht. Angeboten wird
  nur, was in dem Stand liegt.
- **Die Übersicht führt weiter:** „Plan anlegen“ an einem Host ohne Plan, „Wiederherstellen“ an einem
  mit Sicherungen. Hosts, die Aufmerksamkeit brauchen, stehen oben.

### Geändert
- **Reihenfolge und Namen der Reiter unter „Backup“:** Übersicht (bisher „Lagebild“), Pläne,
  Wiederherstellen, Verlauf (bisher „Läufe“), Ziele. Die Seite öffnet mit der Übersicht.
- Im Verlauf steht der Plan vorn, der Vorgang hat eine eigene Spalte.
- Welcher Host die Stände liest, wählt maxsedo. Gefragt wird nur, wenn der gesicherte Host nicht
  erreichbar ist; sonst steht die Wahl unter „⋯“, ebenso Prüfen und Schlüssel erneuern.
- Die Zeitleiste entfällt; die Liste nennt „heute“ und „gestern“.

### Behoben
- Ein Stand aller Dateien eines Hosts bot auch Container zum Zurückholen an, mit Beschreibungen von
  einem anderen Zeitpunkt. Container gibt es jetzt nur aus Ständen eines Plans „Docker-Anwendungen“.
- Liegt an einem Ziel nichts mehr, steht dort „Kein Stand vorhanden“ statt einer englischen Meldung.

### Aktualisieren
- Hub und Agenten aktualisieren.
- Die Datenbank bekommt neue Spalten für die Listen. Die Version 10.13.0 kann sie weiter lesen. Bis zur
  nächsten Sicherung liest maxsedo eine Liste beim ersten Öffnen von „Wiederherstellen“.

## 10.13.0 — 22.12.2026 · Agent 10.13.0

### Neu
- **„Plan anlegen“ führt genauer.** Der Assistent fragt zuerst, was nach einem Ausfall wieder da sein
  soll. Er kennzeichnet eine Art als „Empfohlen“ und nennt den Grund, etwa Container ohne Zeitplan.
  Vorgewählt ist nichts. Zu jeder Art steht dort, was enthalten ist, was nicht, und wie es
  zurückkommt. Am Ende nennt er, was auf dem Host weiterhin ohne Zeitplan ist.
- **Sechs Schritte statt fünf:** Projekte, VMs und Ordner haben einen eigenen Schritt „Auswahl“.
- **Datenbanken:** Der Assistent nennt die Datenbanken in Ihrer Auswahl und erklärt den Export
  (Dump). Läuft eine Datenbank während der Sicherung weiter und wird nicht exportiert, warnt er.
- **Hinweis nach einem Update des Hubs:** Eine offene Seite sagt, dass sie noch von der vorigen
  Version stammt. „Neu laden“ holt die neue; von selbst lädt sie nie neu, Eingaben bleiben erhalten.
- **Erklärungen an Ort und Stelle:** Konsole und Remote-Desktop sagen, wofür sie da sind; Snapshots und
  Prüfpunkte einer VM sagen, dass sie keine Sicherung ersetzen; beim Systemabbild eines
  Windows-Hosts steht, was `WindowsImageBackup` ist.

### Geändert
- **Klarere Namen.** Vorhandene Pläne sichern dasselbe wie vorher, nur die Namen sind neu:

  | Bis 10.12 | Ab 10.13 |
  |---|---|
  | Der ganze Host | Alle Dateien des Hosts |
  | Docker-Projekte und Container | Docker-Anwendungen |
  | Systemabbild | Ganze Maschine (Systemabbild) |
  | pausieren, stoppen, läuft weiter | Kurz anhalten, Beenden und neu starten, Weiterlaufen lassen |
  | VNC-Konsole (Reiter am Host) | Konsole (Bildschirm) |
  | Remote-Desktop (Reiter am Host) | Remote-Desktop (Anmeldung) |

  „Der ganze Host“ war irreführend: Mit diesen Dateien allein startet keine Maschine. Dafür ist
  „Ganze Maschine (Systemabbild)“ da.

### Behoben
- **Das Band „maxsedo … ist verfügbar“** blieb nach dem Update in einem offenen Tab stehen, bis man
  neu lud. Es verschwindet jetzt, sobald sich die Seite wieder verbindet.
- Am Telefon passt die Schrittleiste geführter Dialoge in eine Zeile, und ein neuer Schritt beginnt
  oben.

### Aktualisieren
- Hub und Agenten aktualisieren. Einen Tab, der beim Update offen ist, einmal neu laden; der Hinweis
  darauf erscheint erst ab dem nächsten Update von selbst.
- Die Datenbank ändert sich nicht.

## 10.12.4 — 22.12.2026 · Agent 10.12.4

### Behoben
- **Ein Lauf mit Kopie an ein zweites Ziel zeigte vier englische Zeilen** aus der Ausgabe von restic
  zwischen den eigenen („snapshot … of … at … by …“, „copy started, this may take a while...“,
  „… packs copied“, „snapshot … saved, copied from source snapshot …“). Die Kopie selbst war
  richtig. Jetzt steht dort nur, wie viele Stände übertragen wurden und wie viele am zweiten Ziel
  liegen; scheitert die Kopie, nennt der Lauf weiter den Grund.

### Aktualisieren
- Hub und Agenten aktualisieren; die Zeilen schreibt der Agent.
- Die Datenbank ändert sich nicht.

## 10.12.3 — 20.12.2026 · Agent 10.12.3

Wer Windows-Hosts sichert, braucht diese Version auf Hub und Agenten.

### Behoben
- **Windows: jeder Stand mit einem Benutzerprofil hieß „lückenhaft“.** In jedem Profil führt Windows
  den Ordner `AppData\Local\Microsoft\WindowsApps` mit Verknüpfungen ohne Inhalt (`winget.exe`,
  `wt.exe`, `python.exe`), die sich nicht sichern lassen. Der Lauf nannte sie „nicht lesbar“, der
  Stand zählte als unvollständig, die Aufbewahrung ruhte in jedem Lauf (alte Stände wurden nie
  aufgeräumt), und Benachrichtigung und Ping meldeten jedes Mal einen Fehler. Betroffen: der ganze
  Host und jeder Plan, der `C:\Users` oder ein Profil umfasst. maxsedo lässt den Ordner jetzt aus;
  Daten gehen dabei keine verloren. Nach dem Update räumt der nächste Lauf nach der Aufbewahrung
  auf.
- **„Genau auf den Stand“ mit einem Ausschluss über mehrere Ebenen** (etwa `daten/tmp`, ohne
  führenden Strich): wurde ein Ordner zurückgeholt, der mitten in diesem Muster liegt (hier
  `…/daten`), löschte „genau“ darin, was beim Sichern ausgelassen war (`…/daten/tmp`). Die Vorschau
  zeigte diese Dateien vorher in der Löschliste. Jetzt bleiben sie stehen. Nicht betroffen:
  Ausschlüsse mit einer Ebene (`*.tmp`, `cache`) und mit vollem Pfad.

### Aktualisieren
- Hub und Agenten aktualisieren; beide Fehler behebt der Agent 10.12.3.
- Die Datenbank ändert sich nicht: ein Hub 10.12.2 öffnet sie.

## 10.12.2 — 20.12.2026 · Agent 10.12.2

Zweiter Nachtrag zur Abnahme der Datensicherung. Wer Container mit Volumes auf NFS oder SMB
„gestoppt“ sichert, braucht diese Version auf Hub und Agenten — und danach eine neue Sicherung.

### Behoben
- **Container „gestoppt“ sichern mit Volumes auf NFS, SMB/CIFS oder einem Blockgerät:** solche
  Volumes hängt Docker nur ein, solange ein Container sie benutzt. Nach dem Stoppen las maxsedo
  darum einen leeren Ordner — der Stand enthielt das Volume leer, der Lauf hieß trotzdem „fertig“.
  Beim Zurückholen an den Ursprung landeten die Dateien aus demselben Grund neben dem Volume statt
  darin. maxsedo hält solche Volumes jetzt für die Dauer des Laufs fest. **Stände solcher Container
  aus früheren Versionen bitte prüfen** (Stände → Inhalt durchsehen) und einmal neu sichern.
  Nicht betroffen: gewöhnliche Volumes, eingebundene Ordner und die Arten „laufend“ und
  „angehalten“.
- **Ein Container mit einem Klick zurückholen** scheiterte, wenn das Netz seines Compose-Projekts
  am Host fehlte (etwa nach `docker compose down`). Compose legt es jetzt beim Zurückholen selbst
  an.
- **Systemabbild eines Windows-Hosts holen** endete mit „gescheitert“, obwohl das Abbild
  vollständig im Ordner lag. Es endet jetzt mit „fertig“.
- **Zurückholen:** ließ sich eine Datei nicht schreiben (etwa weil ein Programm sie geöffnet hält),
  nannte die Meldung zu viele („3 Dateien“ statt einer). Die Zahl stimmt jetzt.
- **Logs eines Windows-Hosts** zeigten bis zu doppelt so viele Zeilen wie gewählt.
- **Windows-Agent:** im Journal des Dienstes stand bei jedem Schreiben eine Zeile „Verzeichnis
  nicht festgeschrieben“. Sie war kein Fehler und entfällt.
- **Totmannschalter:** fehlt dem Hub der Schlüssel der Zugangsdaten, nennt die Oberfläche jetzt
  den Grund statt „Interner Fehler“.
- **Windows ohne Schattenkopie:** konnte Windows für eine Sicherung keine Schattenkopie anlegen,
  hieß es in Benachrichtigung und Ping „1 Datei war nicht lesbar — sie fehlt im Stand“, und der Lauf
  riet, sie im Plan auszuschließen. Es fehlt dann aber keine Datei: Lauf, Benachrichtigung und Ping
  sagen jetzt „ohne Schattenkopie gelesen“ und nennen den Dienst, der zu prüfen ist. Die Übersicht
  der Oberfläche zählt einen solchen Stand weiter als „eine Datei war nicht lesbar“; den Grund
  nennt das Protokoll des Laufs.
- **Benachrichtigungen per E-Mail:** scheiterte „Test senden“ am Netz oder am Zertifikat des
  Mail-Servers, stand dort nur „ESOCKET“. Der Kanal nennt jetzt den Grund, etwa `ECONNREFUSED`
  (niemand lauscht an der Adresse) oder `UNABLE_TO_VERIFY_LEAF_SIGNATURE` (dem Zertifikat traut der
  Hub nicht).

### Neu in der Anleitung
- [Eine Windows-Maschine auf leere oder neue Hardware](installation.md): Schritt für Schritt vom Stand
  bis zum gestarteten Windows, samt dem Hinweis zu Secure Boot.
- Was für Volumes auf NFS und SMB beim Sichern und Zurückholen gilt.
- Was geschieht, wenn Windows keine Schattenkopie anlegt (Abschnitt „Windows-Maschinen“ der
  Datensicherung).
- E-Mail an einen Mail-Server mit dem Zertifikat einer eigenen Zertifizierungsstelle
  (`NODE_EXTRA_CA_CERTS` in der `compose.override.yml`).
- Windows Server 2019 und 2022 sind jetzt ebenfalls gemessen. Am Terminal von Windows Server 2019
  kommt ein eingegebenes „€“ nicht an (PSReadLine 2.0.0 von Windows); die Anleitung nennt den Ausweg.

### Aktualisieren
- Hub und Agenten aktualisieren; die Fehler am Host behebt der Agent 10.12.2.
- Die Datenbank ändert sich nicht: ein Hub 10.12.1 öffnet sie.

## 10.12.1 — 19.12.2026 · Agent 10.12.1

Nachtrag zur Abnahme der Datensicherung. Wer Hyper-V-VMs sichert oder den Speicher eines
Windows-Hosts über maxsedo verwaltet, braucht diese Version auf Hub und Agenten.

### Behoben
- **Hyper-V-VM an den Ursprung zurückholen** scheiterte bei jeder VM, deren Konfiguration im
  Standardordner von Hyper-V liegt („a virtual machine with the same identifier already exists“);
  die VM war danach nicht mehr angemeldet, ihre Platte unverändert. Es geht jetzt, und scheitert
  es doch, steht die VM danach wieder da wie vor dem Zurückholen. Wer nach einem solchen Versuch
  eine VM vermisst: ihre Konfiguration liegt in einem Ordner `.maxsedo-rueckweg-…` neben der
  Platte. In einer PowerShell als Administrator meldet
  `Import-VM -Path '<Ordner>\Virtual Machines\<Kennung>.vmcx' -Register` sie wieder an.
- **Windows: Speicher eines Hosts ändern** (Datenträger initialisieren, Partition anlegen,
  formatieren, Speicherpool, Freigabe) brach seit 9.5 sofort mit „spawn ENAMETOOLONG“ ab; nichts
  wurde dabei verändert. Die Befehle des Agenten an Windows gehen jetzt auf einem Weg, der keine
  Grenze für ihre Länge hat.
- **Reste eines gescheiterten Imports:** nach einem abgebrochenen Zurückholen oder einer
  abgebrochenen Migration konnte Hyper-V einen angefangenen Import behalten, den der Manager nicht
  zeigt und der den nächsten Versuch störte. maxsedo räumt ihn jetzt selbst.
- **Prüfung der Daten:** sichern zwei Pläne eines Hosts auf dasselbe Ziel, einer mit wöchentlicher
  und einer mit monatlicher Prüfung, lief die monatliche (die auch Daten liest) nie. Sie läuft
  jetzt nach ihrer eigenen Frist.
- **Windows: Neustart des Agenten während einer Sicherung** (etwa bei einem Agent-Update): der
  abgebrochene Lauf des Zeitplans wird jetzt nach wenigen Minuten nachgeholt wie unter Linux,
  statt bis zum nächsten Termin zu warten.
- **Schlüssel erneuern:** ein alter Schlüssel, der sich nicht gleich entfernen ließ, wird in jedem
  Fall bei der nächsten Erneuerung entfernt.

### Aktualisieren
- Hub und Agenten aktualisieren; die Fehler unter Windows behebt der Agent 10.12.1.
- Die Datenbank ändert sich nicht: ein Hub 10.12.0 öffnet sie.

## 10.12.0 — 19.12.2026 · Agent 10.12.0

Die Datensicherung nach einer Abnahme mit allen Zielen, Umfängen und Störfällen an echten Hosts:
behoben ist, was dabei auffiel. Wer sichert, sollte Hub und Agenten aktualisieren.

### Behoben
- **„Genau auf den Stand“** ließ sich seit 9.6 über die Oberfläche nicht starten (Vorschau und
  Lauf endeten mit 400). Es geht wieder.
- **Ein Container mit einem Klick** in seine bestehenden Volumes überschrieb nur: Dateien, die
  nach dem Stand entstanden waren, blieben liegen — eine Datenbank startete danach mit alten Daten
  und neueren Journalen nicht mehr. Seine Volumes und die Ordner, die er aus seinem Projektordner
  beschreibbar einbindet, kommen jetzt genau auf den Stand zurück — aber nur, wo der Stand die
  Daten belegt ganz trägt und sie dem Container allein gehören; sonst wird nur überschrieben, und
  der Lauf nennt je Pfad den Grund (Anleitung, „Zurückholen“). Daten anderer Container bleiben
  unberührt, und der Lauf prüft, ob der Container danach läuft.
- **Aufbewahrung bei lückenhaften Ständen:** ließ sich eine Datei nicht lesen (etwa an einer Platte
  mit Lesefehlern), verdrängten die Stände ohne sie nach und nach die Stände, die sie noch trugen.
  Die Aufbewahrung ruht jetzt, solange ein Stand nicht vollständig ist, und die Benachrichtigung
  zum Lauf sagt es.
- **Nicht eingehängter Datenträger:** fehlte ein Datenträger aus `/etc/fstab`, sicherte der Lauf
  den leeren Einhängepunkt und hieß „gelungen“. Er sichert jetzt den Rest und heißt „gescheitert“
  mit dem Pfad; ebenso ein Stand ohne Dateien nach einem mit Dateien.
- **Gesperrtes Repository:** nach einem hart beendeten Lauf nannte „Prüfen“ das Repository „nicht
  in Ordnung“. Verwaiste Sperren räumt jetzt jeder Lauf; hält ein laufender Vorgang die Sperre,
  sagt es die Meldung.
- **Zweite Kopie (3-2-1):** scheiterte die Aufbewahrung am ersten Ziel, blieb die Kopie aus. Sie
  folgt jetzt trotzdem. Das Repository der Kopie wurde nie nach Zeitplan geprüft; es wird jetzt im
  Takt des Plans mitgeprüft.
- **Amazon S3:** ein Ziel, dessen Endpunkt mit `http://` eingetragen war, sprach den Speicher
  unverschlüsselt an. Endpunkte von Amazon gehen jetzt immer über https, auch bei bestehenden
  Zielen.
- **Datenbank-Dumps:** ein Container mit dem Image einer Datenbank, in dem kein Server läuft (ein
  Client, ein einmaliger Auftrag), ließ den Lauf scheitern; Redis ohne Passwort ließ sich nicht
  dumpen. Beides behoben.
- **Dünn besetzte Dateien** (Abbilder von Platten) kamen voll belegt zurück und konnten das Ziel
  füllen. Sie kommen dünn zurück, auch bei der Rettung eines ganzen Hosts.
- **VM als neue VM:** sie bekam immer neue MAC-Adressen; ein Gast, der sein Netz an die MAC bindet
  (cloud-init), stand ohne Netz da. Die Adressen des Originals bleiben, wenn sie auf dem Host frei
  sind.
- **VM an den Ursprung:** wird die VM gestartet, während ihre Platten geholt werden, tauscht der
  Lauf nichts mehr.
- **„Genau auf den Stand“ aus einem Stand mit Lücken** hätte am Host gelöscht, was dem Stand
  fehlt. Der Hub weist es ab; ohne „genau“ geht das Zurückholen.
- **Rettung auf andere Hardware (Linux):** band die Netzkonfiguration das Netz an die MAC der
  alten Karte, blieb der Host nach der Rettung ohne Netz. Die Rettung passt die Adresse an, wenn es
  eindeutig ist (Anleitung, „Eine Maschine auf leere oder neue Hardware (Linux)“). Eine Swap-Datei kam mit
  Löchern zurück, und das System startete ohne Swap; die Rettung schreibt sie aus.
- **Ein Lauf an einem ausgefallenen Host** blieb für immer „läuft“ und hielt sein Repository
  belegt — auch für das Zurückholen über einen anderen Host. „Abbrechen“ schließt ihn jetzt, und
  nach einer Stunde ohne Lebenszeichen des Hosts gilt er als abgebrochen. Lief er dort doch zu
  Ende, trägt er nach dem Verbinden sein wirkliches Ergebnis.
- **Ein Lauf nach Zeitplan, der nicht beginnen konnte** (Ziel gelöscht, Zugang nicht lesbar),
  verstrich still. Er steht jetzt als gescheiterter Lauf mit Grund da und wird gemeldet.
- **Festgehaltene Stände:** nach „Festhalten“ führte „Rettung“ am Lauf eines Systemabbilds zu
  einer Kennung, die es nicht mehr gab.
- **Schlüssel erneuern:** endete der Agent genau währenddessen hart, blieb eine Datei mit dem
  neuen Passwort (nur für root lesbar) auf dem Host liegen. Der nächste Start entfernt sie.

### Geändert
- **Scheitert ein Lauf an restic,** nennt seine Meldung den Grund (etwa „no space left on
  device“ bei einem vollen Ziel), nicht nur den Code.
- **Zurückholen mit Teilerfolg:** lassen sich einzelne Dateien nicht zurückholen, nennt der Lauf
  ihre Zahl und dass alles andere zurück ist.
- **Notfall-Kit:** trägt bei SFTP den bestätigten Schlüssel des Servers als Zeile für
  `known_hosts` und nennt, was zum Öffnen nötig ist; ein Ziel, das sich nicht lesen lässt, nimmt den
  anderen ihr Kit nicht.
- **Antwortet das Ziel zwischendurch nicht,** sagt eine Zeile des Laufs, dass restic von selbst
  wiederholt und der Lauf weitergeht.
- **Wochenbericht:** Zeiten in der Zeitzone des Hubs (`TZ`).
- **Anleitung:** neu sind der Umfang „Virtuelle Maschinen“ und das Zurückholen einer VM, die
  Rettung eines Hosts auf leere oder neue Hardware in Schritten, „Ein beschädigtes Repository“ und
  die Grenzen unter Windows.

### Aktualisieren
- Hub und Agenten aktualisieren; die Fehler im Sichern und Zurückholen behebt der Agent 10.12.0.
- Ein Systemabbild trägt den Agenten seines Stands im Rettungsmedium: nach dem Aktualisieren ein
  neues Systemabbild sichern, damit die Rettung die Korrekturen mitbringt.
- Ein Plan, der einen Datenträger aus `/etc/fstab` sichert, der mit Absicht nicht eingehängt ist:
  den Eintrag mit `noauto` versehen oder den Pfad im Plan ausschließen — sonst heißt der Lauf
  „gescheitert“.
- Die Datenbank ändert sich nicht: ein Hub 10.11.0 öffnet sie.


## 10.11.0 — 19.12.2026 · Agent 10.11.0

An der Oberfläche und am Verhalten der Sicherung ändert sich nichts.

### Neu
- **Datensicherung von der Kommandozeile des Hubs:** `docker exec -i maxsedo-hub node
  dist/admin/backup.js ruf <name>` führt jeden Weg der Datensicherung aus, den die Oberfläche
  kennt — Stände lesen, zurückholen, prüfen, vergessen —, mit der Eingabe als JSON über die
  Standardeingabe und denselben Prüfungen.


## 10.10.0 — 19.12.2026 · Agent 10.10.0

### Geändert
- **Cloud-Speicher mit Anleitung:** „Ziel anlegen“ führt bei Google Drive, OneDrive, Amazon S3 und
  Backblaze B2 in nummerierten Schritten durch das, was einmal beim Anbieter einzurichten ist, je
  mit dem Link auf die Seite dort. Bei Amazon steht die Richtlinie für den Bucket zum Kopieren
  dabei. Dieselben Schritte stehen in der [Anleitung](installation.md), Abschnitt 3.
- **OneDrive:** das Feld heißt „Anwendungs-ID (Client)“, wie Microsoft es nennt. Ein
  Client-Geheimnis fragt maxsedo nicht mehr: die App wird mit der Plattform „Mobile und Desktop“
  registriert und braucht keines. Gemessen ist OneDrive am 19.12.2026 mit einer eigenen App
  (Anmeldung und eine Sicherung in das OneDrive einer Organisation).
- **Amazon S3:** die Felder heißen „Zugriffsschlüssel“ und „Geheimer Zugriffsschlüssel“, wie in der
  AWS-Konsole.

### Entfernt
- **Die Anmeldung über `rclone authorize`** bei Google Drive und OneDrive. Angemeldet wird mit der
  eigenen App; rclone schaltet seine App für Google Drive im Lauf des Jahres 2026 ab. Die Route
  `POST /api/backup/ziele/anmeldung/token` der API gibt es nicht mehr.

### Aktualisieren
- Ein Ziel, das über `rclone authorize` angemeldet ist, sichert weiter. Eine neue Anmeldung (das
  Ziel bearbeiten) geht mit einer eigenen App nach den Schritten im Dialog.
- Ein OneDrive-Ziel mit der Plattform „Web“ und Client-Geheimnis sichert weiter, solange das
  Geheimnis gilt. Für eine neue Anmeldung tragen Sie an der App bei Microsoft die Plattform „Mobile
  und Desktop“ mit der Umleitungs-URI `http://localhost:53682/` nach.
- Sonst nichts zu tun: der Agent ist bis auf die Nummer unverändert, das Schema der Datenbank
  auch; eine Rückkehr zu 10.9.0 ist möglich.


## 10.9.0 — 18.12.2026 · Agent 10.9.0

### Neu
- **OneDrive steht wieder unter „Ziel anlegen“.** Die Anmeldung bei Microsoft geht ohne eigene
  App: die Oberfläche zeigt den Befehl `rclone authorize "onedrive"` für einen Rechner mit
  Browser, und die ausgegebene Zeile fügen Sie ein. Wer eine eigene App verwenden will, findet
  die fünf Schritte im Dialog und in der [Anleitung](installation.md), Abschnitt 3. An einem
  echten Microsoft-Konto ist OneDrive noch nicht gemessen.

### Behoben
- **Eine falsche Client-ID bei OneDrive** — etwa der „Wert“ oder die „Geheime ID“ eines
  Geheimnisses statt der „Anwendungs-ID (Client)“ — erkennt maxsedo jetzt an der Form und sagt
  es, bevor die Anmeldung bei Microsoft beginnt. Bisher scheiterte sie dort ohne erkennbaren Grund.

### Aktualisieren
- Nichts zu tun: der Agent ist bis auf die Nummer unverändert, das Schema der Datenbank auch;
  eine Rückkehr zu 10.8.1 ist möglich.


## 10.8.1 — 18.12.2026 · Agent 10.8.1

### Geändert
- **Google Drive mit eigener App:** der Dialog „Anmeldung bei Google“ führt jetzt in fünf Schritten
  durch die Google Cloud Console. Neu ist der Schritt „Datenzugriff“: wählen Sie dort nur den
  Bereich `.../auth/drive.file`. Mit weiteren, vertraulichen Bereichen verlangt Google eine
  Überprüfung der App, und im Status „Test“ endet die Anmeldung nach sieben Tagen. Die Schritte
  stehen auch in der [Anleitung](installation.md), Abschnitt 3.
- **„Token aus rclone authorize“ bei Google:** rclone hat angekündigt, seine eigene App im Lauf des
  Jahres 2026 abzuschalten; der Dialog sagt es. Ein Ziel, das so angemeldet ist, melden Sie dann
  mit einer eigenen App neu an.

### Aktualisieren
- Nichts zu tun: der Agent ist bis auf die Nummer unverändert, das Schema der Datenbank auch;
  eine Rückkehr zu 10.8.0 ist möglich.


## 10.8.0 — 18.12.2026 · Agent 10.8.0

### Behoben
- **Remote-Desktop eines Windows-Hosts und die Konsole einer Hyper-V-VM** öffneten nicht: nach
  „Verbinden“ stand „Failed to fetch“. Beide verbinden wieder.
- **Die VNC-Konsole verbindet von selbst neu,** wenn die Verbindung abreißt — nach einem Neustart
  von maxsedo, wenn der Agent kurz getrennt war oder die VM neu startet. Bisher blieb sie
  „getrennt“ stehen, bis Sie „Neu verbinden“ drückten.

### Neu
- **Backup-Ziele als Profile:** SMB, SFTP, restic-REST-Server, Datenträger, Amazon (AWS) S3, Google
  Drive und Backblaze B2, je mit Symbol. Bei Amazon wählen Sie die Region, bei Backblaze tragen Sie
  Schlüssel-ID und Anwendungsschlüssel ein; Bucket und Ordner wählen Sie bei beiden am verbundenen
  Speicher aus. Die Liste der Ziele nennt das Profil, womit sich das Ziel anmeldet (etwa „Benutzer
  und Passwort“ oder „API-Schlüssel“) und ob es mit einem Passwort verschlüsselt ist.
- **Verschlüsselung mit Passwort ist freiwillig** und zunächst aus. Ohne Passwort sind die
  Sicherungen nicht geschützt: wer Zugriff auf den Speicher hat, kann sie lesen. Für Speicher, auf
  die außer Ihnen noch jemand zugreifen kann — etwa in der Cloud —, setzen Sie den Haken und
  vergeben ein Passwort. Der Plan „Der Hub selbst“ verlangt ein Ziel mit Passwort.
- **Systemabbild unter Linux:** Relax-and-Recover (ReaR) und, auf einem Host mit UEFI, efibootmgr
  stehen jetzt unter **Software → maxsedo auf diesem Host** und lassen sich dort installieren.
  „Plan anlegen“ sagt beim Systemabbild, was auf dem Host fehlt, und führt dorthin. Unter Debian
  13 nimmt maxsedo ReaR 2.9 aus `trixie-backports`, wenn der Host diese Paketquelle führt; fehlt
  sie, sagt es der Lauf, und ReaR bleibt „zu alt“, bis die Quelle eingetragen ist. Beim Anbinden
  eines Hosts kommen beide nicht mit.
- **VNC-Konsole am Host:** Ein Host, der als VM auf einem angebundenen Hypervisor läuft, hat den
  Reiter „VNC-Konsole“ (unter Hyper-V „Konsole“) — auch während eines Neustarts, wenn sein Agent
  nicht antwortet. Von der Seite einer VM, deren Windows als Host angebunden ist, führt
  „Remote-Desktop“ direkt dorthin.

### Geändert
- **Nicht mehr zur Wahl** stehen WebDAV, OneDrive, S3 bei anderen Anbietern und „Anderer
  Cloud-Speicher“. Ziele, die Sie so angelegt haben, bleiben, sichern weiter und lassen sich
  bearbeiten.
- „Datenträger am Host“ heißt „Datenträger“, „S3-Speicher“ heißt „Amazon (AWS) S3“.

### Aktualisieren
- Erst den Hub, dann die Agenten aktualisieren (**Hosts → Agent Update**): die Auswahl von Bucket
  und Ordner bei Backblaze braucht Agent 10.8.
- Bestehende Ziele behalten ihr Passwort; ein Ziel wechselt nicht zwischen „mit“ und „ohne“
  Passwort, sobald Sicherungen darauf liegen — dafür ein neues Ziel anlegen.
- Das Schema der Datenbank ist unverändert; eine Rückkehr zu 10.7.0 ist möglich. Ein Ziel ohne
  Passwort ist mit 10.7.0 nicht gemessen.


## 10.7.0 — 18.12.2026 · Agent 10.7.0

### Neu
- **SFTP-Ziel mit Benutzer und Passwort:** Manche Server nehmen keinen Schlüssel von maxsedo an —
  etwa ein QNAP, dessen SFTP-Sitzung nicht im Heimatordner des Benutzers beginnt. „Ziel anlegen“
  richtet ein solches Ziel jetzt von sich aus mit Benutzer und Passwort ein und sagt es. Das
  Passwort wird dann verschlüsselt am Ziel gespeichert und geht für jede Sicherung an den Host, der
  sichert; der Fingerabdruck des Servers wird weiter bei jeder Verbindung geprüft. Wo der Server
  den Schlüssel annimmt, bleibt alles wie bisher: das Passwort wird nicht gespeichert.

### Geändert
- **Erreicht maxsedo den Server nicht selbst,** zeigt der Dialog bei einem neuen Ziel nicht mehr
  zuerst die Zeile zum Eintragen von Hand, sondern verbindet über den Host mit Benutzer und
  Passwort. Die Zeile gibt es weiter über „Stattdessen einen Schlüssel von Hand eintragen“.
- **Ein bestehendes Ziel mit Schlüssel** bleibt beim Schlüssel; „Dauerhaft mit Benutzer und
  Passwort anmelden“ ist dort eine ausdrückliche Wahl.

### Aktualisieren
- Erst den Hub, dann die Agenten aktualisieren (**Hosts → Agent Update**): ein SFTP-Ziel mit
  Benutzer und Passwort braucht Agent 10.7; ein älterer Agent bekommt es nicht und sagt warum.
- Bestehende Ziele und Pläne bleiben unverändert, das Schema der Datenbank auch. Nach einer
  Rückkehr zu 10.6.0 lässt sich ein Ziel mit Benutzer und Passwort dort nicht benutzen.


## 10.6.0 — 18.12.2026 · Agent 10.6.0

### Neu
- **Backup-Ziel anlegen, geführt in fünf Schritten:** Speicher wählen, verbinden, Ordner auswählen,
  Verschlüsselung, prüfen. maxsedo verbindet sich zuerst mit dem Speicher; danach wählen Sie den
  Ordner aus, statt ihn einzutippen. Nach dem Anlegen wird das Ziel gleich geprüft, und „Plan
  anlegen“ führt weiter.
- **SFTP ohne Handarbeit:** Server, Benutzer und einmal das Passwort genügen. Nach dem bestätigten
  Fingerabdruck des Servers trägt maxsedo seinen Schlüssel selbst am Server ein (angehängt an
  `~/.ssh/authorized_keys`); das Passwort wird nicht gespeichert. Diese eine Anmeldung kommt vom
  Rechner, auf dem maxsedo läuft. Wer kein Passwort eingeben will oder kann, bekommt die Zeile wie
  bisher zum Eintragen.
- **Backup-Plan anlegen, geführt in fünf Schritten:** Umfang, Ziel, Zeitplan, Aufbewahrung, prüfen.
  Jeder Umfang sagt, was im Notfall damit zurückzuholen ist; der Zeitplan sagt, ob Host und
  Container während der Sicherung weiterlaufen; die Aufbewahrung ist eine Wahl (Standard, Kurz,
  Lang, Alles behalten, Eigene) mit einem Satz, was bleibt. Auf Wunsch läuft die erste Sicherung
  gleich nach dem Anlegen.
- **Ziele im Reiter „Backup“ eines Hosts:** ansehen, anlegen und bearbeiten geht auch dort.

### Geändert
- **Vorlagen für Ziele und Pläne entfallen.** Die Abläufe haben stattdessen Vorgaben; was je
  Anbieter am Speicher einzurichten ist, steht in [installation.md](installation.md), „Ziele“.
  Bestehende Ziele und Pläne bleiben unverändert.
- **„Verbindung über“ entfällt:** maxsedo wählt selbst, welcher Host den Speicher prüft. Scheitert
  die Verbindung, lässt sich ein anderer Host wählen.
- **„Wer bewahrt auf?“ heißt „Alte Sicherungen entfernen“** und steht mit der Bandbreite unter
  „Erweitert“. Die Bandbreite ist ein Zahlenfeld; leer heißt unbegrenzt.
- **Der Reiter „Stände“ heißt „Wiederherstellen“** und erklärt, was ein Stand ist.
- **Probe eines S3-Ziels:** antwortet der Speicher nicht, nennt die Meldung auch einen abgewiesenen
  Zugangsschlüssel als möglichen Grund.
- **Der Agent trägt ab jetzt die Versionsnummer des Hubs.** Jede Version bringt ein „Agent Update“
  mit.

### Behoben
- **Diagnose:** der Zähler „bindung: Sitzung ohne passenden Wert abgewiesen“ stieg bei jedem Laden
  der Oberfläche. Er zählt jetzt nur noch, wenn ein Sitzungs-Cookie ohne seinen zweiten Wert an der
  API auftaucht.

### Aktualisieren
Erst den Hub, dann jeden Agenten auf 10.6.0 („Agent Update“). Die Datenbank bleibt, wie sie ist:
zurück geht es über den Tag der Version davor (Abschnitt 4, „Zurück zu einer früheren Version“).

## 10.5.1 — 17.12.2026 · Agent 10.4.1

### Behoben
- **Backup-Ziel durchsehen:** gespeicherte Zugangsdaten eines Ziels gehen beim Durchsuchen nur noch
  an den Speicher, für den sie gespeichert sind; nennt der Dialog einen anderen Rechner, Port oder
  Benutzer, geben Sie den Zugang neu ein. Die Zugangsdateien einer Durchsicht nimmt jede Sicherung
  des Hosts aus.
- **Rechte:** ein API-Token eines Administrators mit einer Auswahl von Hosts durchsucht, probt und
  liest Schlüssel nur über seine Hosts.
- **Auswahl im Dialog:** Ordner, deren Name als Ziel nicht zulässig ist (bei SFTP und S3 etwa mit
  Leerzeichen oder Umlauten), sind in der Auswahl gesperrt; bei WebDAV lässt sich ein neuer
  Unterordner auch direkt unter der Adresse anlegen. Fällt der Host unter „Verbindung über“ aus,
  wechselt der Dialog nicht mehr von selbst auf einen anderen.
- Beide neuen Vorgänge stehen im Protokoll als Satz und in der OpenAPI-Beschreibung.

### Aktualisieren
Erst den Hub, dann jeden Agenten auf 10.4.1 („Agent Update“). Die Datenbank bleibt, wie sie ist:
zurück geht es über den Tag der Version davor (Abschnitt 4, „Zurück zu einer früheren Version“).

## 10.5.0 — 17.12.2026 · Agent 10.4.0

### Neu
- **Backup-Ziel: erst verbinden, dann den Ordner wählen.** Im Dialog eines Ziels zeigt
  „Durchsuchen …“ die Ordner des Speichers über einen Host Ihrer Wahl — bei S3 zuerst die Buckets,
  bei SMB die Freigaben, bei SFTP und WebDAV die Ordner. Bei SFTP erzeugen Sie den Schlüssel von
  maxsedo dafür schon vor dem Anlegen ([installation.md](installation.md), „Ziele“). Braucht Agent
  10.4.
- **Auswahl statt Pfad:** wo ein Ort auf einem Host gefragt ist — Wiederherstellen, Einhängen,
  Freigaben, Platten und ISO einer VM, Pool-Ordner, Git-Ordner —, steht „Durchsuchen …“ neben dem
  Feld. Tippen geht weiter.

### Geändert
- **Reiter eines Hosts** stehen in Gruppen: Übersicht, dann was läuft (VMs, Container, Projekte,
  Images, Volumes, Docker-Netze), System, Unterbau (Netz, Speicher, Hardware), Backup, Zugriff.
- **Einstellungen** in sechs Reitern: Konto · Benutzer & Anmeldung · Benachrichtigungen · Container &
  Projekte · Hub · Protokoll. Gespeicherte Links mit Anker öffnen den richtigen Reiter.
- **Seitenleiste** in Gruppen: Infrastruktur, Docker, Betrieb.
- **Texte** der Oberfläche sind knapper und sachlicher gefasst, deutsch und englisch.
- Ein Projekt wird nicht mehr „heruntergefahren“: der Befehl heißt „Container entfernen …“.

### Aktualisieren
Nichts zu tun. Die Agenten nach dem Hub aktualisieren; die Auswahl am Backup-Ziel erscheint je Host
ab Agent 10.4. Die Datenbank ist unverändert: zurück zu 10.4.0 geht ohne weiteren Schritt.

## 10.4.0 — 17.12.2026 · Agent 10.3.0

### Neu
- **VM anlegen mit Passwort:** der Benutzer einer VM aus einem Cloud-Image bekommt auf Wunsch ein
  Passwort — allein oder neben SSH-Schlüsseln. maxsedo speichert es nicht; in die VM geht nur sein
  Hash. Der Host braucht dafür `openssl`.
- **Tag `latest`:** die Compose-Datei der Anleitung und das Installskript nennen `latest` — der Tag
  folgt jeder Version, auch einer neuen Hauptversion. Wer festlegen will, bleibt mit `:10` in der
  Hauptversion oder mit einem exakten Tag bei einer Version
  ([installation.md](installation.md), „Bei einer Version bleiben“).

### Behoben
- **Gespeicherte VMs** (libvirt, „managed save“) gelten nicht mehr als ausgeschaltet: Ändern,
  Snapshot und Zurücksetzen verlangen erst einen Start; Löschen geht.
- **Adressen von Windows-VMs** mit Karten wie „Ethernet 2“ erscheinen.
- **Herunterfahren mit Frist** schaltet auch dann aus, wenn libvirt zwischendurch nicht antwortet.
- **Startreihenfolge:** endet der Agent mitten in der Reihe, setzt er sie danach fort.
- **Logs** eines Containers mit sehr vielen kurzen Zeilen beenden den Agenten nicht mehr.
- **Dienste:** scheitert ein Dienst gleich nach dem Start, oder ändert „Autostart an“ nichts
  (Unit ohne `[Install]`), sagt es die Meldung.
- **Agent:** ein Fehler in einem Hintergrund-Lauf beendet ihn nicht mehr; große Antworten und
  schnelle Ströme trennen die Verbindung zum Hub nicht mehr.
- **Schutz des Hubs:** sein Container lässt sich auch über den Agenten nicht stoppen, entfernen oder
  vom Netz trennen. Im XML-Editor einer VM kommen keine neuen Pfade zu Programmen und Dateien des
  Hosts mehr hinein.
- **Windows:** die Dienste, die das Netz tragen (BFE, DHCP-Client, NSI), lassen sich nicht mehr
  stoppen; ein hängender Sammler erholt sich selbst.

### Aktualisieren
Erst den Hub, dann jeden Agenten auf 10.3.0 („Agent Update“); das Passwort beim Anlegen einer VM
gibt es erst mit ihm. Die Datenbank bleibt, wie sie ist. Eine bestehende Installation behält den
Tag `10` in ihrer `compose.yml`; wer `latest` will, ändert dort die Zeile `image:`.

## 10.3.0 — 17.12.2026 · Agent 10.2.0

### Neu
- **VMs in der Navigation:** die neue Seite „VMs“ zeigt die virtuellen Maschinen aller Hosts in einer
  Liste — mit dem Host als Spalte, Filtern, Schalten und „VM anlegen“. Der Reiter „VMs“ am Host
  bleibt.
- **Gast-Agent:** die Hardware-Seite einer VM zeigt unter „Gast und Firmware“, ob der Kanal zum
  QEMU-Gast-Agenten fehlt und ob der Gast antwortet. Fehlt der Kanal (etwa bei einer von Hand
  angelegten VM), trägt „Kanal hinzufügen“ ihn ein; im Gast gehört dazu das Paket
  `qemu-guest-agent` (Windows: `virtio-win-guest-tools`).
- **Adresse einer eingebundenen VM:** kennt der Hypervisor die Adresse nicht, zeigt maxsedo die, die
  der Agent in der VM selbst meldet.
- **Ruhende VM:** „Fortsetzen“ weckt eine VM, deren Gast in den Standby gegangen ist.

### Behoben
- **Herunterfahren und Neu starten an Windows-VMs ohne Gast-Agent** wirken beim ersten Klick. Bisher
  weckte der erste Klick nur den dunklen Bildschirm des Gasts.
- **Adressen einer VM mit Docker:** die Brücken von Docker im Gast stehen nicht mehr als Adressen
  der VM da.
- **Herunterfahren mit Frist** schaltet eine VM nicht mehr hart aus, während ein Klon, ein Snapshot
  oder eine Sicherung an ihr läuft.
- **Backup einer laufenden VM:** scheitert das Auftauen der Dateisysteme im Gast, versucht maxsedo es
  während der Sicherung jede Minute wieder, statt erst nach ihrem Ende.
- **Anzeige beim Schalten:** bleibt ein Befehl ohne Wirkung, sagt es eine Meldung; „startet neu“
  hängt nicht mehr an gleich gehenden Uhren von Browser und Host.

### Aktualisieren
Erst den Hub, dann jeden Agenten auf 10.2.0 („Agent Update“). Die Datenbank bleibt, wie sie ist:
zurück geht es über den Tag der Version davor (Abschnitt 4, „Zurück zu einer früheren Version“).

## 10.2.3 — 17.12.2026 · Agent 10.1.11

### Windows
- **Windows-Updates installieren:** ein Fehler beim Lesen des Fortschritts beendet den Vorgang nicht
  mehr, solange Windows lädt oder installiert; er wird gezählt und am Ende genannt.

### Aktualisieren
Erst den Hub, dann jeden Windows-Agenten auf 10.1.11 („Agent Update“). Die Datenbank bleibt, wie sie
ist: zurück geht es über den Tag der Version davor (Abschnitt 4, „Zurück zu einer früheren Version“).

## 10.2.2 — 17.12.2026 · Agent 10.1.10

### Windows
- **Windows-Updates installieren zeigt den Fortschritt:** je Update steht sein Titel im Vorgang und
  darunter, wie weit Windows beim Laden und beim Installieren ist. Bisher stand der Vorgang bis zum
  Ende bei „Installiere …“, auch wenn er arbeitete.
- **Gut zu wissen:** die Seite „Windows Update“ in den Einstellungen des Servers zeigt die Liste
  ihrer letzten eigenen Suche. Was maxsedo inzwischen installiert hat, steht dort weiter als
  verfügbar, bis Windows selbst wieder sucht („Nach Updates suchen“ oder die tägliche Automatik).
  Maßgeblich ist die Liste in maxsedo.

### Aktualisieren
Erst den Hub, dann jeden Windows-Agenten auf 10.1.10 („Agent Update“). Die Datenbank bleibt, wie sie
ist: zurück geht es über den Tag der Version davor (Abschnitt 4, „Zurück zu einer früheren Version“).

## 10.2.1 — 17.12.2026 · Agent 10.1.9

### Windows
- **„Host entfernen“ an einem Windows-Host entfernt ihn jetzt auch aus der Liste.** Bisher ging der
  Agent, aber der Host blieb als „offline“ stehen. Ein solcher Eintrag lässt sich in der Oberfläche
  über „Host entfernen“ löschen.

- **„Uhr synchronisiert“ in der Übersicht eines Windows-Hosts** zeigt jetzt ja oder nein statt
  „unbekannt“.
- **Windows-Updates installieren:** steht der Vorgang lange ohne neue Zeile, schreibt er nach 2, 5 und
  10 Minuten und dann alle zehn, dass er noch läuft. Große Updates brauchen eine halbe Stunde und
  mehr; bis zum Ende bleibt der Neustart des Hosts gesperrt.

### Aktualisieren
Erst den Hub, dann jeden Windows-Agenten auf 10.1.9 („Agent Update“) — die Behebung steckt im
Agenten. Die Datenbank bleibt, wie sie ist: zurück auf 10.2.0 geht es über den Tag
(Abschnitt 4, „Zurück zu einer früheren Version“).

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
  [installation.md](installation.md), „Windows als Maschine".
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
