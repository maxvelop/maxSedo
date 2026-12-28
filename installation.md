# maxsedo installieren und Maschinen anbinden

maxsedo ist ein Panel für die eigenen Server: ein **Hub** (ein Container mit Oberfläche, API und
Datenbank) und ein **Agent** je angebundener Maschine (ein systemd-Dienst unter Linux, ein
Windows-Dienst auf Windows Server). Über den Agenten sieht und steuert der Hub Container, Images,
Netze, Pakete, virtuelle Maschinen und Hardware der Maschine.

Diese Anleitung gilt ab Version 8.10.0 und beschreibt die Oberfläche ab 11.0. Dort heißt ein
angebundener Rechner **Maschine** — auch eine VM —, und eine Maschine, auf der VMs laufen,
**Hypervisor**. Wer eine ältere Version betreibt, findet dieselben Funktionen unter „Hosts“ und
„VMs“. Was sich je Version ändert, steht in [changelog.md](changelog.md).


## 1. Den Hub installieren

### Was die Maschine braucht
- Linux auf **x86_64** oder **arm64** (aarch64, etwa ein Raspberry Pi mit 64-Bit-System), mit
  systemd.
- Docker Engine mit dem Compose-Plugin — oder nichts davon: das Installskript installiert Docker,
  wenn es fehlt (Debian, Ubuntu, Fedora und RHEL-artige aus der Paketquelle von Docker; openSUSE
  und Arch aus der Distribution). Nicht auf einem Hypervisor (Proxmox VE, ein Rechner mit libvirt):
  Docker setzt dort die Weiterleitung der Firewall auf DROP und kann VMs an einer Bridge vom Netz
  trennen — der Hub gehört dort in eine VM. Nicht auf TrueNAS.
- Eine feste, private Adresse im LAN: unter ihr erreichen die Agenten den Hub (`HUB_HOST`).
  Bekommt der Rechner seine Adresse per DHCP, wird sie im Router fest vergeben.
- Frei: Port 443 (Oberfläche über https, Agenten) und 8091 (Oberfläche über http, nur wo sie
  erlaubt ist — „https und „Nur https““). Der Hub lauscht im Container außerdem an 80 und leitet
  dort weiter; nach außen gibt die Compose-Datei 80 nicht frei. Wer `http://<HUB_HOST>` ohne Port
  öffnen will und 80 frei hat, ergänzt `"80:80"`.
- In einem Netz, in dem nichts direkt ins Internet darf: einen Proxy (unten, „Proxy und eigene CA“).

Ein Konto oder ein Token braucht es nicht: das Image `ghcr.io/maxvelop/maxsedo-hub` ist öffentlich.

### Mit einem Befehl
```bash
curl -fsSL https://raw.githubusercontent.com/maxvelop/maxSedo/main/install.sh | sudo bash
```

Das Skript [install.sh](install.sh) tut der Reihe nach:
1. Es prüft, bevor es etwas ändert: die Adresse, den Ordner, die Ports 8091 und 443, und ob der
   Rechner ein Hypervisor ist. Passt etwas nicht, bricht es mit dem Grund ab.
2. Es installiert Docker, wenn es fehlt. Ein vorhandenes Docker bleibt, wie es ist.
3. Es legt `/srv/docker/maxsedo` an, mit [compose.yml](compose.yml) und einer `.env`: `HUB_HOST`
   ist die Adresse, über die der Rechner ins Netz geht, `TZ` seine Zeitzone (wenn er sie nennt).
4. Es startet den Hub (Container `maxsedo-hub`, Volumes `maxsedo-data` und `maxsedo-env`).
5. Es bindet diesen Rechner als erste Maschine an: der Agent als systemd-Dienst `maxsedo-agent`
   (Abschnitt 2, „Was maxsedo auf der Maschine installiert und ändert" — hier ohne SSH und ohne
   gespeicherten Zugang).
6. Es nennt die Adresse der Oberfläche, den Einmal-Code für das erste Konto und den Fingerabdruck
   der CA.

Als `HUB_HOST` nimmt das Skript von sich aus nur eine private Adresse (10.x, 172.16–31.x,
192.168.x). Hat der Rechner an seiner Standardroute eine andere, oder soll es eine bestimmte sein,
wird sie angegeben. Die Parameter stehen als Umgebung vor `bash`:

```bash
curl -fsSL https://raw.githubusercontent.com/maxvelop/maxSedo/main/install.sh | sudo HUB_HOST=192.0.2.50 bash
curl -fsSL https://raw.githubusercontent.com/maxvelop/maxSedo/main/install.sh | sudo MAXSEDO_OHNE_AGENT=1 bash
```

| Parameter | Wirkung |
|---|---|
| `HUB_HOST=<adresse>` | die Adresse dieses Rechners im LAN, ohne Schema und Port |
| `MAXSEDO_OHNE_AGENT=1` | den Rechner nicht anbinden (Schritt 5 auslassen) |
| `MAXSEDO_DOCKER_AUF_HYPERVISOR=1` | Docker auch auf einem Hypervisor installieren |

Das Skript endet mit 0, wenn alles steht; mit 1, wenn es abgebrochen hat (der Grund steht in der
letzten Zeile); mit 3, wenn der Hub läuft, dieser Rechner aber nicht angebunden ist — dann nennt
es den Grund, und der Rechner wird in der Oberfläche angebunden (Abschnitt 2).

Ein zweiter Lauf ändert nichts, was schon steht: eine vorhandene `compose.yml` und `.env` bleiben
(fehlt in der `.env` nur `HUB_HOST`, kommt die Zeile dazu). Ein Agent, der mit diesem Hub
verbunden ist, bleibt; meldet er sich 30 Sekunden lang nicht, wird er neu installiert. Ein Agent
für einen anderen Hub bleibt, wie er ist. Liegt im Ordner schon eine andere Compose-Datei
(`compose.yaml`, `docker-compose.yml`), ändert das Skript nichts. Nach einem Abbruch wird der Grund
behoben und das Skript erneut gestartet. Wer ein Skript aus dem Netz erst lesen will:
herunterladen, lesen, dann `sudo bash install.sh`.

### Von Hand
Dasselbe in einzelnen Schritten, auf einem Rechner mit Docker. Die Compose-Datei
[compose.yml](compose.yml) kommt in den Ordner `/srv/docker/maxsedo`, daneben eine Datei `.env`
mit der Adresse dieses Rechners:

```bash
sudo mkdir -p /srv/docker/maxsedo && cd /srv/docker/maxsedo
sudo curl -fsSL -o compose.yml https://raw.githubusercontent.com/maxvelop/maxSedo/main/compose.yml
echo "HUB_HOST=192.0.2.50" | sudo tee .env           # die Adresse dieses Rechners im LAN
echo "TZ=Europe/Berlin" | sudo tee -a .env           # Zeitzone; ohne Zeile Europe/Berlin
sudo docker compose up -d
```

Der Rechner selbst wird danach in der Oberfläche über **Maschinen → Maschine anbinden** angebunden
(Abschnitt 2).

### Der Ordner
Der Ort `/srv/docker/maxsedo` ist fest: **Deploy** und der Reiter **Dateien** eines Containers arbeiten nur mit
Projekten unter einer Projektwurzel der Maschine, und `/srv/docker` ist die Wurzel jeder Maschine
(weitere: Abschnitt 2, „VMs und Projekte anlegen“). Der Hub erscheint dort wie jedes Projekt; seinen
Ordner löscht maxsedo nicht, solange der Container ihn benutzt.

Eigene Ergänzungen — etwa eine feste Adresse und MAC im Docker-Netz — gehören in eine
`compose.override.yml` daneben, nicht in `compose.yml`. Compose liest sie beim Start mit, und der
**Deploy** aus der Oberfläche auch: er nimmt die Dateien, mit denen der Container gestartet wurde.
So bleibt `compose.yml` unverändert und lässt sich mit einer neuen Hauptversion ersetzen; auch eine
bestimmte Version wird dort festgelegt (Abschnitt 4, „Zurück zu einer früheren Version").

Die Agent-Bundles für die Maschinen liegen im Image; sie sind von maxsedo signiert, und jede Maschine
prüft die Signatur vor einer Installation und vor jedem Update.

### Der erste Start
Der erste Start legt im Volume `maxsedo-env` an, was fehlt:
- den Schlüssel, mit dem gespeicherte SSH-Zugänge verschlüsselt werden (`secret.key`),
- eine eigene CA und das Zertifikat des Hubs für `HUB_HOST` (825 Tage).

Ein späterer Start benutzt sie weiter. Ändert sich `HUB_HOST`, stellt der Hub mit derselben CA ein
neues Zertifikat aus. Angebundene Maschinen vertrauen der CA weiter, sprechen den Hub aber unter der
Adresse an, die sie beim Anbinden bekamen: eine neue Adresse bekommen sie über „Die Adresse des Hubs
ändern“ (unten). Ebenso erneuert der Hub das Zertifikat von selbst, bevor es abläuft (ab 60 Tagen
Rest, beim Start und einmal am Tag im Betrieb). Die CA gilt zehn Jahre. Zertifikat und CA gelten ab
einer Stunde vor ihrer Ausstellung (ab 11.2): eine Maschine, deren Uhr etwas nachgeht, nimmt sie an.

Das Volume `maxsedo-data` trägt die Datenbank. Beide Volumes gehören in die eigene Sicherung,
getrennt voneinander: die Datenbank enthält die verschlüsselten Zugänge, `secret.key` den
Schlüssel dazu.

### Das erste Konto
Solange es kein Konto gibt, nennt der Hub bei jedem Start einen **Einmal-Code**, nur in seinem Log;
das Installskript zeigt ihn am Ende an:

```bash
sudo docker logs maxsedo-hub | grep Einmal-Code
```

`https://<HUB_HOST>` öffnen (das Installskript nennt die Adresse; die Warnung des Browsers beim
ersten Mal erklärt „https und „Nur https““), Benutzername, Passwort (mindestens 12 Zeichen) und den
Code eingeben. Ohne den Code legt niemand das Konto an, der zufällig zuerst die Seite öffnet.

### Sprache der Oberfläche
Die Oberfläche gibt es auf Deutsch und Englisch (ab 10.1). Gewählt wird im **Kontomenü** unter
„Sprache“; die Wahl gilt für diesen Browser, die Seite lädt dabei neu. Ohne Wahl folgt sie der
Sprache des Browsers: der erste Wunsch, der Deutsch oder Englisch nennt, sonst Englisch. Deutsch
bleiben die Sätze des Protokolls und Meldungen des Hubs, in die ein Wert eingesetzt ist.

### Konten, Rollen und Anmeldung
Weitere Konten legt ein Administrator unter **Einstellungen → Benutzer & Anmeldung** an, je mit einer Rolle:

| Rolle | Darf |
|---|---|
| Leser | den Zustand seiner Maschinen sehen; löst nichts aus, ohne Dateiinhalte und Logs |
| Bediener | Maschinen, Container, VMs, Pakete und Backup-Läufe bedienen, Logs lesen; Terminal und Konsole nur mit dem Recht dazu (unten); Alarme quittieren und stummschalten |
| Verwalter | dazu „System“ einer Maschine, Units, die Speicherverwaltung, Pools, das XML einer VM, USB- und PCI-Geräte durchreichen, Befehle vor und nach einem Backup, Tags; Alarmregeln, Wartungsfenster und Dienst-Checks seiner Maschinen; eine VM zu einem anderen Hypervisor ziehen (Verwalter auf beiden); das Protokoll seiner Maschinen lesen |
| Administrator | dazu Konten, Gruppen, die Anmeldung (OIDC, Richtlinie), eigener Name und Zertifikat, Benachrichtigungen, Totmannschalter, Syslog, Einstellungen, Maschinen anbinden (auch über einen Beitritt) und entfernen, Umzug des Hubs, Backup-Ziele, Registry-Zugänge, Agent-Update in Wellen, das ganze Protokoll |

Was eine Rolle nicht darf, zeigt die Oberfläche nicht an; entschieden wird am Hub.

**Rechte je Maschine und Gruppe:** ein Konto sieht alle Maschinen oder nur eine Auswahl — einzelne Maschinen
und Gruppen, je mit einer Rolle bis zu seiner eigenen (**Einstellungen → Benutzer &
Anmeldung**, „Maschinen“). Gruppen legt ein Administrator auf der Seite **Maschinen** unter „Weitere
Aktionen → Gruppen …“ an; Tags an einer Maschine dienen nur dem Ordnen und Filtern. Die Auswahl gilt überall: Listen, Live-Daten, Terminal, Backup, Protokoll.
Ein Administrator sieht immer alle Maschinen. API-Tokens und Registry-Zugänge lassen sich ebenso auf
Maschinen und Gruppen beschränken.

**Eine einzelne VM, auch ohne Agent:** in der Auswahl stehen die Maschinen als Baum, darunter auch VMs, in denen
kein Agent läuft (Marke „ohne Agent“). Ein Konto mit dem Recht an einer VM sieht genau sie — nicht ihren
Hypervisor und nicht dessen andere VMs. Es kann sie starten, herunterfahren, neu starten und ausschalten, ihre
Snapshots (Hyper-V: Prüfpunkte) anlegen, zurücksetzen und löschen und, mit dem Recht „Terminal und Konsole“, ihre
Konsole öffnen. Hardware, XML, Klonen, Löschen und Migration der VM bleiben Sache dessen, der am Hypervisor
Rechte hat: sie greifen in dessen Geräte und Speicher.

Eine VM mit Agent hat zwei Seiten: was ihr Agent zeigt und tut (System, Software, Container, Terminal), und sie als VM
an ihrem Hypervisor (Ein und Aus, Snapshots, Konsole). „Hinzufügen“ vergibt beide, und die Liste zeigt sie als eine
Zeile. Trägt ein Konto nur eine der beiden — aus einer Vergabe über die API, oder weil die VM ihren Agenten erst
später bekam —, steht „nur Agent“ oder „nur als VM“ daneben, und **ergänzen** holt die andere nach. Das Recht an der
VM bleibt an der VM: es geht nicht von selbst auf einen Agenten über, der sich aus ihr meldet, und das Recht an einem
Agenten öffnet nichts am Hypervisor.

**Terminal und Konsole** sind ein eigenes Recht: das Terminal einer Maschine und ihrer Container, die Konsole einer
VM und der Remote-Desktop. Wer es hat, ist auf der Maschine root. Ein Verwalter hat es an seinen Maschinen immer, ein
Bediener nur, wenn das Häkchen „Terminal und Konsole“ an seinem Konto oder an einem seiner Teams gesetzt ist, ein
Leser nie. Bediener und Verwalter, die es beim Update auf 11.4 schon gab, behalten es; ein neues Konto bekommt es
nur auf Wahl. Das Recht nimmt einem Bediener die Shell und die Konsole, nicht mehr: wer Projekte ausrollen darf,
kann auf einer Maschine weiterhin Container mit weiten Rechten starten — wem Sie das nicht zutrauen, dem geben Sie
die Rolle Leser.

**Teams** (**Einstellungen → Teams**) tragen Rechte für mehrere Konten: ein Team nennt Maschinen und Gruppen je mit
einer Rolle, auf Wahl „Terminal und Konsole“, und seine Mitglieder. Ein Mitglied bekommt die Rechte des Teams zu
seinen eigenen dazu, nie über die Rolle seines Kontos hinaus; das Terminal eines Teams gilt an den Maschinen des
Teams. Ein Konto, das nur über Teams etwas sehen soll, bekommt „Auswahl“ ohne eigenen Eintrag. Ein Team löschen
nimmt seinen Mitgliedern, was daran hing; ihre Konten bleiben.

- **Bestätigung:** ein Konto anlegen, eine Rolle oder ein fremdes Passwort ändern, einen zweiten
  Faktor abschalten und ein Konto löschen verlangen vorher noch einmal das eigene Passwort (und,
  wo eingeschaltet, einen Code oder Passkey); ein Konto aus OIDC meldet sich dafür beim Anbieter
  neu an (ein kurzes eigenes Fenster: Pop-ups für den Hub erlauben). Die Bestätigung gilt zehn
  Minuten.
- **Zweiter Faktor:** unter **Einstellungen → Konto** mit einer Authenticator-App (TOTP) oder einem
  Passkey; dazu gibt es zehn Wiederherstellungscodes, je einmal gültig. Wer App, Passkeys und
  Codes verloren hat: „Zugang verloren“, unten.
- **Passkeys:** **Einstellungen → Konto → Passkeys → „Passkey anlegen …“**, Namen vergeben, mit
  Passwort bestätigen, am Gerät freigeben (Fingerabdruck, Gesicht, PIN oder Sicherheitsschlüssel).
  Danach meldet sich das Konto ohne Passwort an oder nutzt den Passkey als zweiten Faktor. Ein
  Passkey gilt für den Namen, unter dem er angelegt wurde: die Oberfläche muss dafür unter https mit
  einem Namen erreichbar sein (eigener Name, unten, oder ein Reverse-Proxy); unter
  `http://<IP>:8091` gehen Passkeys nicht, die Anmeldeseite nennt dann den Weg.
- **Sitzungen:** **Einstellungen → Konto → Sitzungen** zeigt, wo das Konto angemeldet ist (Gerät, Adresse,
  Art der Anmeldung, zuletzt aktiv), und beendet einzelne oder alle anderen; ein Administrator auch
  die anderer Konten. Eine Sitzung endet nach sieben Tagen ohne Anfrage und spätestens 30 Tage nach
  der Anmeldung — beides stellt ein Administrator unter **Einstellungen → Benutzer & Anmeldung → Anmeldung** um. Ein neues
  Passwort und ein eingeschalteter zweiter Faktor beenden die anderen Sitzungen des Kontos.
- **Gesperrte Anmeldungen** (ab 11.4): nach fünf Fehlversuchen sperrt maxsedo ein Konto an der Adresse, von der sie
  kamen, erst für eine Minute, bei weiteren länger (bis 60 Minuten); nach 20 Fehlversuchen von einer Adresse sperrt es
  dort jede Anmeldung für 15 Minuten. Eine Sperre endet von selbst. **Einstellungen → Benutzer & Anmeldung → Anmeldung**
  zeigt unter „Gesperrte Anmeldungen“, wen es gerade trifft und bis wann; „Entsperren“ hebt eine Sperre sofort auf.
- **Pflicht des zweiten Faktors:** ebenfalls unter **Einstellungen → Benutzer & Anmeldung → Anmeldung**, je Rolle. Ein
  Konto dieser Rolle ohne Faktor kann sich danach nur noch einen einrichten; seine API-Tokens ruhen
  bis dahin.
- **Protokoll** (**Protokoll** im Kontomenü): jede Handlung mit Konto, Rolle, Ergebnis und
  Adresse, 365 Tage lang, ab 10.1 als Satz („Container web auf host-a neu gestartet“). Filter nach
  Konto, Maschine, Art, Ergebnis und Zeitraum, Suche im ganzen Bestand, jeder Eintrag einzeln, Export als
  CSV oder JSON (der Export steht selbst im Protokoll). Administratoren sehen alles, Verwalter die
  Einträge ihrer Maschinen.
- **Syslog** (**Einstellungen → Protokoll → Syslog**, ab 10.1): jeder neue Eintrag des Protokolls, auf Wahl auch
  die Alarme, geht an einen Syslog-Server (RFC 5424 über UDP, TCP oder TLS; bei TLS wird der Server
  an einer eigenen CA oder den CAs des Systems geprüft). Ist der Server nicht erreichbar, wartet eine
  Schlange von bis zu 10 000 Nachrichten; was darüber liegt, wird verworfen und gezählt. Ohne
  Einstellung geht nichts hinaus; „Test senden“ prüft den Weg.
- **Benachrichtigungen** (**Einstellungen → Benachrichtigungen**): Webhook (auch Slack,
  Mattermost, Discord), ntfy, Gotify, Telegram, Microsoft Teams (Workflow „Post to a channel when a
  webhook request is received“), Matrix, Pushover oder E-Mail über einen SMTP-Server. Je Kanal
  wählbar: welche Arten von Alarmen, ab welchem Schweregrad und — unter „Weiterleitung“ — einzelne
  Regeln. E-Mail geht mit TLS, mit STARTTLS oder ohne Verschlüsselung; das Zertifikat des
  Mail-Servers prüft der Hub gegen die bekannten Zertifizierungsstellen. Scheitert „Test senden“,
  nennt der Kanal den Grund: die Antwort des Servers (etwa `SMTP 530`, wenn er Verschlüsselung
  verlangt), `ECONNREFUSED`, bei einem Zertifikat, dem der Hub nicht traut,
  `UNABLE_TO_VERIFY_LEAF_SIGNATURE` oder `DEPTH_ZERO_SELF_SIGNED_CERT`. Trägt Ihr Mail-Server ein
  Zertifikat einer eigenen Zertifizierungsstelle, geben Sie dem Hub deren Zertifikat in der
  `compose.override.yml` mit:

  ```yaml
  services:
    hub:
      environment:
        NODE_EXTRA_CA_CERTS: /ca/mail-ca.crt
      volumes:
        - ./mail-ca.crt:/ca/mail-ca.crt:ro
  ```
- **Alarme** (Navigation **Alarme**, ab 10.1): aktive Alarme mit Quittung, der Verlauf (90 Tage),
  Regeln mit Schwelle, Dauer, Entwarnung und Wiederholung, Dienst-Checks (Website, Port, Ping vom Hub
  oder von einer Maschine), Wartungsfenster und Stummschaltungen. Die bisherigen festen Alarme stehen
  dort als vorgegebene Regeln. Regeln und Checks für ihre Maschinen legen Verwalter an; Leser sehen nur.
- **Totmannschalter** (**Einstellungen → Benachrichtigungen → Totmannschalter**): der Hub ruft in einem Takt eine Adresse
  bei healthchecks.io, Uptime Kuma (Push) oder eine eigene auf. Bleibt der Ruf aus, alarmiert der
  fremde Dienst — auch wenn der Hub selbst nicht mehr läuft.

### Zugang verloren
Zuerst hilft ein anderer Administrator: unter **Einstellungen → Benutzer & Anmeldung** setzt er im Menü des Kontos ein
neues Passwort, entfernt den zweiten Faktor und hebt eine Sperre auf. Gibt es keinen — das Passwort des einzigen
Administrators ist verloren —, bleibt die Shell der Maschine, auf der maxsedo läuft. Die Anmeldeseite nennt dieselben
Befehle unter „Zugang verloren?“.

| Fall | Befehl | Was er tut |
|---|---|---|
| Passwort vergessen | `sudo docker exec -it maxsedo-hub node dist/admin/anmeldung.js passwort-setzen <benutzer>` | fragt zweimal nach dem neuen Passwort (die Eingabe bleibt unsichtbar), setzt es und beendet alle Sitzungen des Kontos |
| Zweiter Faktor verloren | `sudo docker exec maxsedo-hub node dist/admin/anmeldung.js 2fa-aus <benutzer>` | entfernt App, Passkeys und Wiederherstellungscodes des Kontos |
| Anmeldung gesperrt | `sudo docker exec maxsedo-hub node dist/admin/anmeldung.js status`, dann `… anmeldung.js entsperren <schlüssel>` | `status` zeigt die Sperren mit ihrem Schlüssel, `entsperren` hebt genau die mit diesem Schlüssel auf |

Aus einem Skript nimmt `passwort-setzen` das Passwort über die Standardeingabe (`docker exec -i …`, ohne `-t`), nie
als Argument. Jeder dieser Befehle steht danach im Protokoll. Sind auch die Daten des Hubs verloren: „Sicherung des
Hubs“, unten.

### Anmeldung über OIDC
Konten lassen sich über einen OIDC-Anbieter wie Keycloak, Authentik oder Microsoft Entra ID
anmelden (und über ihn an LDAP oder Active Directory): **Einstellungen → Benutzer & Anmeldung →
Anmeldung über OIDC → „Anbieter anlegen“**.

1. Beim Anbieter einen Client anlegen (Authorization Code mit PKCE S256; vertraulich mit Secret oder
   öffentlich). Die Seite in maxsedo zeigt die drei Adressen zum Kopieren: als Redirect-URI
   `…/api/auth/oidc/rueckruf`, als Adresse nach dem Abmelden `…/login`, auf Wahl für Back-Channel
   Logout `…/api/auth/oidc/rueckkanal`.
2. Issuer, Client-ID und Secret eintragen. Der Claim der Gruppen (Vorgabe `groups`) muss im ID-Token
   oder in der Userinfo stehen (Keycloak: Mapper „Group Membership“ ohne vollen Pfad; Entra ID:
   „groups“-Claim, die Werte sind Objekt-IDs).
3. Gruppen den Rollen zuordnen; ohne passende Gruppe gilt die Vorgaberolle, oder die Anmeldung wird
   abgewiesen. Die Rolle wird bei jeder Anmeldung neu aus den Gruppen gesetzt. Unter „Gruppen und Teams“
   führt eine Gruppe des Anbieters außerdem in ein Team: wer sie hat, wird bei der Anmeldung Mitglied und
   sieht die Maschinen des Teams; wer sie verliert, ist mit der nächsten Anmeldung kein Mitglied mehr.
4. **Verbindung prüfen** holt die Beschreibung und die Schlüssel des Anbieters.

Die Anmeldeseite zeigt dann **Anmelden mit …**. Ein Konto entsteht beim ersten Anmelden oder nach
Ihrer Freigabe; ein lokales Konto mit gleichem Namen wird nie still übernommen — die Anmeldung
erscheint unter „Warten auf Freigabe“, dort **Verknüpfen …**. Über http nur mit „Unverschlüsselt (http)
erlauben“ und nur im eigenen Netz. „Anbieter prüft den zweiten Faktor“ nur setzen, wenn der Anbieter
für diesen Client wirklich einen verlangt. **Nur über OIDC anmelden** nimmt allen außer den
Administratoren die Anmeldung mit Passwort — der Notweg, falls der Anbieter ausfällt.

**Was ein neues Konto sieht** (ab 11.4): keine Maschine, bis ein Administrator ihm unter **Einstellungen → Benutzer &
Anmeldung** Rechte gibt („Maschinen und Rechte …“ im Menü des Kontos) — eine Gruppe beim Anbieter gibt damit eine
Rolle, aber nicht von selbst den Zugriff auf jede Maschine. Soll jedes neue Konto eines Anbieters alle Maschinen sehen,
setzen Sie am Anbieter „Neue Konten sehen alle Maschinen“. Konten, die es schon gibt, behalten, was sie sehen; ein
Administrator sieht immer alles.

### Port für Agenten und https
Agenten und https erreichen den Hub über Port 443 des Rechners. Ist er belegt, nimmt das
Installskript 8443, wenn er frei ist, und schreibt `HUB_TLS_PORT=8443` in die `.env`. Einen anderen
Port legt `HUB_TLS_PORT=<port>` in der `.env` fest (danach `sudo docker compose up -d`); die
Adresse, die neue Agenten bekommen, nennt ihn dann mit.

### Hinter einem Reverse-Proxy
Der Hub nimmt Schreibzugriffe nur von seiner eigenen Adresse an: eine Anfrage, die ein Browser von
einer anderen Seite schickt, weist er ab. Steht ein Reverse-Proxy davor, gehören seine Adresse im
Browser und, für die richtige Quelladresse im Protokoll und bei der Bremse der Anmeldung, die
Adresse des Proxys in eine `compose.override.yml` neben `compose.yml`:

```yaml
services:
  hub:
    environment:
      MAXSEDO_ORIGINS: "https://panel.example.org"   # Herkünfte, durch Komma getrennt, ohne Pfad
      MAXSEDO_PROXIES: "192.0.2.10"                  # Adressen oder Netze der Proxys, durch Komma getrennt
```

Eine falsche Form beendet den Start; das Log nennt die Variable. Ohne `MAXSEDO_PROXIES` zählt nur
die Adresse, von der die Verbindung kommt — der Kopf `X-Forwarded-For` gilt dann nicht.

Unter einem Pfad wie `https://example.org/maxsedo` läuft der Hub mit
`MAXSEDO_BASE_PATH: "/maxsedo"` in derselben `compose.override.yml`. Der Proxy darf den Pfad
durchreichen oder abschneiden und muss WebSockets weitergeben. Eine als App installierte Oberfläche
nach dem Einschalten eines Präfixes einmal neu installieren. Agenten sind davon nicht betroffen.

**Agenten über den Reverse-Proxy (ab 11.2).** Erreichen auch die Agenten den Hub nur über den
Proxy, reicht er zwei Pfade an der Wurzel an den Hub weiter, mit WebSockets: `/ws` und `/agent/`
(ein Pfadpräfix gilt für Agenten nicht). Der Proxy steht in `MAXSEDO_PROXIES` und nimmt selbst
https an (`X-Forwarded-Proto: https`); einen Agenten über Klartext weist der Hub ab. Zeigt der
Proxy ein anderes Zertifikat als das der CA des Hubs — das eines eigenen Namens, einer WAF oder
einer Firewall, die TLS aufbricht —, trägt ein Administrator dessen Wurzel-CA unter
**Einstellungen → Hub → Weg der Agenten** ein (bis zu vier). **Weg prüfen** fragt die Adresse der
Agenten und sagt, was dort antwortet; angebundene Maschinen ab Agent 11.2 bekommen die CA über
ihre Verbindung und übernehmen sie erst, wenn sie den Hub damit erreichen. Die Karte nennt je
Maschine, ob sie nachgeführt hat.

### Eigener Name und HTTPS
1. Den Namen (etwa `panel.example.org`) im DNS auf den Hub oder seinen Proxy zeigen lassen.
2. **Einstellungen → Hub → Eigener Name und Zertifikat:** den Namen eintragen und die Art wählen.
   - *CA des Hubs:* die Geräte müssen der CA vertrauen (unten).
   - *Hochladen:* Zertifikat samt Kette und Schlüssel als PEM (ohne Passphrase, RSA ab 2048 Bit oder
     EC).
   - *ACME* (Let's Encrypt, ZeroSSL oder eine eigene ACME-CA): CA wählen, Bedingungen bestätigen,
     dann HTTP-01 oder DNS-01. HTTP-01 braucht Port 80 des Hubs aus dem Internet: in der
     `compose.override.yml` `ports: ["80:80"]` ergänzen oder den Proxy `/.well-known/acme-challenge/`
     weiterreichen lassen. DNS-01 mit Cloudflare (Token mit `Zone.DNS:Edit`), Hetzner (API-Token),
     deSEC, DuckDNS oder RFC 2136 mit TSIG-Schlüssel; auf Wahl über einen Alias
     (`_acme-challenge.<name>` als CNAME auf eine Zone mit API).
3. Der Hub erneuert ein ACME-Zertifikat selbst, ab 30 Tagen Rest oder wenn die CA es verlangt;
   scheitert es, bleibt das alte, und die Benachrichtigung „Zertifikat über ACME“ meldet es.

Agenten verbinden sich weiter über `HUB_HOST` mit der CA des Hubs; der eigene Name darf darum nicht
die Adresse der Agenten sein, wenn das Zertifikat nicht von der CA des Hubs kommt.

### https und „Nur https“
Ab 11.2 ist https die Vorgabe. Eine **neue Installation** nimmt die Oberfläche nur über
`https://<HUB_HOST>` an; `http://<HUB_HOST>:8091` leitet dorthin. Eine **bestehende Installation**
bleibt nach dem Update über http erreichbar, bis ein Administrator unter **Einstellungen → Hub →
Sichere Verbindung** den Schalter **Nur https** einschaltet — das geht nur aus einer Sitzung über
https und beendet jede andere Sitzung. Solange die Oberfläche unverschlüsselt läuft, sagt sie es
(ein Band für Administratoren, eine Zeile auf der Anmeldeseite).

Das Zertifikat des Hubs stammt von seiner eigenen CA. Ein Browser, der sie nicht kennt, warnt beim
ersten Öffnen. Zwei Wege ohne Warnung: die CA auf dem Gerät installieren (unten), oder ein eigener
Name mit einem Zertifikat, dem die Geräte schon vertrauen („Eigener Name und HTTPS“).

Hat sich jemand ausgesperrt, schaltet der Rechner des Hubs zurück:

```bash
sudo docker exec maxsedo-hub node dist/admin/verbindung.js status
sudo docker exec maxsedo-hub node dist/admin/verbindung.js nur-https aus
```

### Die CA auf den eigenen Geräten
Damit ein Gerät dem Zertifikat des Hubs vertraut und die Oberfläche als App installieren kann:
`https://<HUB_HOST>/agent/ca.crt` laden, den Fingerabdruck mit dem auf dem Hub vergleichen und
installieren:

```bash
sudo docker exec maxsedo-hub openssl x509 -in /app/env/tls/ca.crt -noout -fingerprint -sha256
```

### Netz
Der Hub läuft mit Port-Mapping (`compose.yml`): `HUB_HOST` ist die Adresse des Rechners. Eine
feste Adresse und MAC im Docker-Netz gehen über `compose.override.yml` (oben).

**Eine eigene Adresse im LAN (macvlan, ab 10.2).** Ein Rechner erreicht seine eigenen
macvlan-Container nicht. Der Hub hängt darum an zwei Netzen: am macvlan mit seiner Adresse im LAN
(`HUB_HOST`) und an einem internen Netz, über das nur der eigene Rechner ihn erreicht — dessen
Agent und, für **Reparieren**, SSH des Hubs zu ihm. Die Adresse im internen Netz steht in
`HUB_WEITERE_ADRESSEN` (mehrere durch Komma getrennt); das Zertifikat des Hubs nennt sie neben
`HUB_HOST` und erneuert sich weiter selbst. Das macvlan (im Beispiel `pub_net`) muss es schon geben.
Adressen und MAC sind Beispiele aus den Bereichen für Dokumentation: einsetzen, was im eigenen LAN
frei ist, und für das interne Netz ein freies privates Netz:

```yaml
# /srv/docker/maxsedo/compose.override.yml
services:
  hub:
    ports: !reset []
    environment:
      HUB_WEITERE_ADRESSEN: 198.51.100.2
    networks:
      pub_net:
        ipv4_address: 192.0.2.193
        mac_address: "02:00:c0:00:02:c1"
      agent_netz:
        ipv4_address: 198.51.100.2

networks:
  pub_net:
    external: true
  agent_netz:
    internal: true
    ipam:
      config:
        - subnet: 198.51.100.0/24
```

Dann in der `.env` `HUB_HOST=192.0.2.193` setzen und `sudo docker compose up -d`: der Hub stellt
sein Zertifikat mit derselben CA neu aus, die Oberfläche liegt unter `http://192.0.2.193:8091`.
Der Agent des eigenen Rechners spricht danach über die interne Adresse:

```bash
sudo sed -i 's#^HUB_URL=.*#HUB_URL=wss://198.51.100.2/ws#' /etc/maxsedo-agent.env
sudo systemctl restart maxsedo-agent
```

Am besten vor jeder weiteren Maschine umstellen: eine Maschine, die vorher angebunden wurde, kennt noch die
bisherige Adresse und bekommt dieselbe Änderung mit `wss://192.0.2.193/ws`.

### Die Adresse des Hubs ändern
Ab 11.2, ohne einen Befehl auf jeder Maschine. Die Agenten sprechen den Hub unter der Adresse an,
die sie beim Anbinden bekamen; eine neue bekommen sie über ihre bestehende Verbindung — solange der
Hub unter der bisherigen noch erreichbar ist.

1. Am Rechner des Hubs in der `.env` `HUB_HOST` auf die neue Adresse setzen und die bisherige in
   einer `compose.override.yml` neben `compose.yml` als weitere Adresse eintragen, dann
   `sudo docker compose up -d`. Das Zertifikat des Hubs nennt danach beide.

   ```yaml
   services:
     hub:
       environment:
         HUB_WEITERE_ADRESSEN: "192.0.2.50"   # die bisherige Adresse; mehrere durch Komma getrennt
   ```
2. **Einstellungen → Hub → Adresse des Hubs ändern:** die Liste nennt je Maschine, welche Adresse
   ihr Agent anspricht. **Agenten schicken** prüft zuerst, dass unter der neuen Adresse dieser Hub
   antwortet, und schickt sie dann jedem Agenten (Agent ab 10.1). Ein Agent wechselt erst, wenn der
   Hub ihn dort annimmt; sonst bleibt er bei der bisherigen, und die Liste nennt den Grund.
3. Sprechen alle die neue Adresse an: den Eintrag `HUB_WEITERE_ADRESSEN` wieder entfernen.

Ist die bisherige Adresse schon nicht mehr erreichbar, erreicht der Hub seine Agenten nicht: dann
je Maschine **Reparieren** (über SSH oder mit einem Befehl auf der Maschine).

### Proxy und eigene CA
Ab 11.2, für ein Netz, in dem nichts direkt ins Internet darf oder eine Firewall TLS aufbricht.
**Einstellungen → Hub → Proxy und eigene CA:**
- **Proxy** (http oder https, auf Wunsch mit Benutzer und Passwort) und **Ausnahmen** (Namen,
  Domains, einzelne Adressen; ein Bereich wie `198.51.100.0/24` wird abgewiesen).
- **Eigene CAs** (bis zu 20, PEM): die Wurzel, mit der die Firewall Zertifikate ausstellt.
- **Verbindung nach außen prüfen** fragt den Proxy, liest dessen Antwort, baut TLS zum Ziel auf und
  nennt, wer das Zertifikat ausgestellt hat.

Die Einstellung wirkt ohne Neustart für jeden Abruf des Hubs und geht an jede Maschine mit Agent ab
11.2: für die Abrufe des Agenten, für restic, rclone, git und den Paketmanager. Die Karte nennt je
Maschine, ob sie die Einstellung übernommen hat. Nie über den Proxy gehen die Verbindung der
Agenten zum Hub und die Dienst-Checks. Das Passwort des Proxys liegt verschlüsselt im Hub.

Das Installskript nimmt den Proxy schon für die erste Installation, als Umgebung vor `bash`:

```bash
curl -fsSL https://raw.githubusercontent.com/maxvelop/maxSedo/main/install.sh | sudo https_proxy=http://proxy.example.org:3128 no_proxy=localhost,.example.org bash
```

Verlangt der Proxy eine Anmeldung, gehört die Adresse mit Benutzer und Passwort nicht in den Befehl
(dort stünde das Passwort in der Prozessliste und im Protokoll von sudo), sondern in die Umgebung
des Terminals. `read -rs` fragt danach, ohne dass die Eingabe am Bildschirm oder im Verlauf der
Shell steht (einzugeben ist die ganze Adresse: `http://`, dann Benutzer, Doppelpunkt, Passwort, ein `@`
und der Proxy mit Port):

```bash
read -rsp 'Proxy: ' https_proxy && export https_proxy no_proxy=localhost,.example.org
curl -fsSL https://raw.githubusercontent.com/maxvelop/maxSedo/main/install.sh | sudo --preserve-env=https_proxy,no_proxy bash
```

Ein `@` im Benutzer oder Passwort schreibt man dabei als `%40`, einen `/` als `%2F`.

Es prüft vorher, ob `ghcr.io` und die Paketquelle von Docker erreichbar sind, und nennt sonst den
Grund (DNS, keine Verbindung, Frist, Zertifikat, Antwort des Proxys), bevor es etwas installiert.
Ein Docker, das dieser Lauf installiert, bekommt den Proxy mit (startet es damit nicht, nimmt der
Lauf die Einstellung zurück und nennt es); ein vorhandenes Docker bleibt, wie es ist. Ohne Oberfläche, am Rechner des Hubs:
`sudo docker exec maxsedo-hub node dist/admin/netz.js status`.

### Verbindungen des Hubs nach außen
Was eine Firewall freigeben muss, auf einen Blick; die Absätze darunter nennen die Einzelheiten.
„Hub“ ist der Rechner des Hubs, „Maschine“ eine angebundene Maschine.

| Von | Nach | Port | Wozu | Nötig |
|---|---|---|---|---|
| Browser | Hub | 443/tcp (oder `HUB_TLS_PORT`), 8091/tcp nur ohne „Nur https“ | Oberfläche | ja |
| Maschine | Hub | 443/tcp (oder `HUB_TLS_PORT`) | Verbindung des Agenten, Bundle, Beitritt | ja |
| Hub | Maschine | 22/tcp (oder der SSH-Port) | Anbinden, Reparieren, Entfernen über SSH | nein — „Ein Befehl auf der Maschine“ braucht es nicht |
| Hub-Rechner | `ghcr.io`, `pkg-containers.githubusercontent.com` | 443/tcp | Image des Hubs laden und aktualisieren | ja, oder das Image auf anderem Weg |
| Hub-Rechner, Maschine | Paketquellen der Distribution, `download.docker.com` | 80/tcp, 443/tcp | Voraussetzungen, Docker, Updates | wie die Maschine sonst auch |
| Hub | `ghcr.io` | 443/tcp | Hinweis auf neue Versionen | nein, abschaltbar |
| Hub | Register und `api.osv.dev` | 443/tcp | Reiter „Abhängigkeiten“ | nein, abschaltbar |
| Hub | Kanäle der Benachrichtigungen, Totmann, Syslog, OIDC-Anbieter, ACME-CA, DNS-Anbieter | je nach Dienst | nur was eingerichtet ist | nein |
| Maschine | Registries ihrer Images | 443/tcp | Update-Prüfung der Container | nein, je Container abschaltbar |
| Maschine | Speicherort der Sicherung | je nach Art (etwa 445 für SMB, 22 für SFTP, 443 für S3 und Cloud) | Backup | nur mit Backup |
| Maschine | `cloud.debian.org`, `cloud-images.ubuntu.com`, `fedorapeople.org` | 443/tcp | Cloud-Image und Treiber-CD beim Anlegen einer VM | nur dafür |

Eingehend aus dem Internet braucht maxsedo nichts. Mit einem Proxy gehen die Zeilen „Hub →“ und
„Maschine →“ ins Internet über ihn („Proxy und eigene CA“), nie die Verbindung der Maschinen zum Hub.

Für den Reiter „Abhängigkeiten" eines Containers fragt der Hub über HTTPS die öffentlichen
Register (registry.npmjs.org, pypi.org, proxy.golang.org, index.crates.io, repo.packagist.org,
rubygems.org) nach der neuesten Version und api.osv.dev nach Sicherheitsmeldungen. Gesendet werden
Name und Version der Pakete, nichts über Maschinen oder Projekte; Pakete aus einem eigenen Register,
einem Workspace oder git fragt er nicht. Ein eigenes npm-Register erkennt er an der Quelle im
Lockfile und an `.npmrc` oder `.yarnrc.yml` im Projekt; steht es nur in der Konfiguration eines
Benutzers außerhalb des Projekts, sieht er es nicht. Die Dateien wertet der Hub in einem
abgeschotteten Prozess aus, ohne Netz und ohne Zugriff auf seine Daten. Abschalten: der Schalter
„Online-Abfragen" im Reiter Abhängigkeiten eines Containers (gilt für alle). Ohne Weg nach außen
zeigt der Reiter den Stand aus den Lockfiles, die neueste Version als „unbekannt".

Jeder **Agent** fragt für die Update-Prüfung die Registry der Images, mit denen Container auf
seiner Maschine laufen, nach dem aktuellen Stand des Tags (Docker Hub, ghcr.io und jede andere, die im
Namen eines Images steht). Hat root auf der Maschine `docker login` ausgeführt, schickt er diese
Anmeldung an den Anmeldedienst der Registry — nur an `auth.docker.io`, `ghcr.io` oder einen Dienst
auf dem Server der Registry selbst, nie woandershin. Ohne Update-Prüfung: Label
`maxsedo.update=false` am Container.

Nicht der Hub, sondern eine Maschine lädt beim Anlegen einer VM aus einem Cloud-Image die Summen-Datei
und das Image über HTTPS von cloud.debian.org (Weiterleitung auf einen Spiegel) bzw.
cloud-images.ubuntu.com — nur diese Adressen.

Für ein Backup verbindet sich eine Maschine mit dem Ziel, das Sie dafür anlegen (Abschnitt 3), und nur
für die Dauer eines Laufs oder einer Abfrage. Der Hub überträgt keine gesicherten Daten an ein
Ziel; er löst nur dessen Namen auf, um ein Ziel auf dem eigenen Rechner abzuweisen. Selbst nach
außen geht er ab 9.6 nur in drei Fällen:
- **Google Drive** (Ziel anlegen, Zugang erneuern): Anmeldung und Token bei
  `accounts.google.com`, `oauth2.googleapis.com` und `www.googleapis.com`; für ein bestehendes
  OneDrive-Ziel `login.microsoftonline.com` und `graph.microsoft.com` (für Clouds in den USA und
  China deren Adressen) — nur wenn Sie ein solches Ziel haben, ohne Umleitung.
- **Ping je Plan:** die Adresse, die Sie am Plan eintragen (healthchecks, Uptime Kuma oder eine
  eigene), nach einem Lauf; eine Umleitung wird nicht befolgt.
- **Benachrichtigungen:** die Kanäle, die Sie anlegen (oben, „Benachrichtigungen“).

Ab 10.0 dazu, nur wenn Sie es einrichten: der **OIDC-Anbieter** (Beschreibung, Schlüssel, Token
und Userinfo) und für ein Zertifikat über **ACME** die gewählte CA, beim DNS-01 die API des
DNS-Anbieters und die zuständigen Nameserver der Zone.

Ab 10.1: einmal am Tag `ghcr.io` (die Liste der Tags von `maxvelop/maxsedo-hub`, ohne Anmeldung), um
eine neue Version anzuzeigen — abschalten unter **Einstellungen → Hub → Neue Versionen**; die Adresse des
**Totmannschalters**, wenn Sie einen einrichten; der **Syslog-Server**, wenn Sie einen eintragen; die
Ziele der **Dienst-Checks** des Hubs. Ein Dienst-Check, den eine Maschine prüft („Geprüft von“), geht von ihr aus. Adressen
der Schleife (`127.0.0.1`, `::1`) und seine eigenen nimmt der Hub nicht an, eine Maschine schon;
Link-Local, Multicast und den Metadaten-Dienst von Clouds (`169.254.169.254`) nimmt keiner an.


## 2. Maschinen anbinden

### Unterstützte Systeme
- Linux mit **systemd**, auf **x86_64** oder **aarch64**, mit **glibc ab 2.28**.
- Paketmanager: apt (Debian, Ubuntu), dnf (Fedora, RHEL, Rocky, Alma), zypper (openSUSE, SLES),
  pacman (Arch). Unveränderliche Systeme (Fedora Atomic mit rpm-ostree, openSUSE
  MicroOS, NixOS) werden erkannt; ihre Updates zeigt maxsedo nicht an und spielt sie nicht ein.
- Nicht unterstützt: Systeme ohne systemd (Alpine mit OpenRC, Unraid, Synology DSM, QNAP QTS),
  Systeme mit musl statt glibc (Alpine Linux) und TrueNAS (es lässt keine Pakete installieren). Die
  Verbindungsprobe sagt das vor der Installation.

### Was die anzubindende Maschine braucht
- SSH mit einem Benutzer, der root ist oder sudo hat (mit oder ohne Passwort) — oder, ab 10.1, eine
  Shell als root auf der Maschine für den Befehl eines Beitritts („Eine Maschine ohne SSH anbinden“).
- Der Hub erreicht die Maschine per SSH (nicht beim Beitritt), die Maschine den Hub unter
  `https://<HUB_HOST>` (Port 443).
- SSH mit Passwort oder Schlüssel. Fragt die Maschine das Passwort nur im Dialog ab
  (`keyboard-interactive`), beantwortet der Hub es dort (ab 11.2). Einen zweiten Faktor kann er
  nicht eingeben: eine solche Maschine wird mit einem Befehl angebunden („Eine Maschine ohne SSH
  anbinden“); die Meldung sagt es.

### Anbinden
In der Oberfläche **Maschinen → Maschine anbinden** (Rolle Administrator), im Dialog „Über SSH“:
Adresse, Benutzer und Passwort oder Schlüssel eingeben, **Verbindung testen**. Beim ersten Kontakt
zeigt maxsedo den Fingerabdruck des Hostkeys zum Vergleich; erst nach der Bestätigung läuft etwas.

Der Test zeigt, was die Maschine hat und was fehlt: Architektur, Paketmanager, die Voraussetzungen des
Agenten mit Version, dazu Docker und libvirt. Ab 11.2 prüft er auch den Weg zurück — ob die Maschine
den Hub unter seiner Adresse für Agenten erreicht und ihre Paketquellen antworten, dazu ihre Uhr im
Vergleich zum Hub — und ist Pflicht: **Anbinden** wird erst nach dem Test frei und bleibt gesperrt,
solange etwas den Lauf sicher scheitern ließe. Jede Sperre nennt Adresse und Grund. Dann:
- **Docker mitinstallieren** ist vorgewählt, wenn Docker fehlt — außer auf einem Hypervisor
  (Proxmox VE oder eine Maschine mit libvirt): Docker setzt die Weiterleitung der Firewall auf DROP und
  kann VMs an einer Bridge vom Netz trennen. Container gehören dort in eine VM.
- **libvirt mitinstallieren (VMs)** wird angeboten, wenn `/dev/kvm` da ist und die CPU
  virtualisieren kann; es ist nicht vorgewählt.
- **Zugang für Reparatur und Entfernen speichern** ist vorgewählt (siehe unten).

### Eine Maschine ohne SSH anbinden
Ab 10.1, für Linux und Windows Server.
1. **Einstellungen → Hub → Anbinden mit einem Befehl → „Neuer Beitritt“**: Beschreibung, Gültigkeit, eine Maschine oder
   mehrere, auf Wunsch Name, Gruppen, Tags und Rollen (Docker, libvirt). „Befehl erzeugen“ verlangt
   Ihr Passwort. Den Befehl sehen Sie nur jetzt. Alternativ: **Maschinen → Maschine anbinden → „Ein
   Befehl auf der Maschine“**.
2. Linux: den Befehl als root oder mit sudo in einer Shell der Maschine ausführen. Er prüft den
   Einstieg an seiner Prüfsumme, holt den Agenten über TLS mit der CA des Hubs und richtet ihn als
   systemd-Dienst ein. Windows: den Befehl in PowerShell als Administrator ausführen. Ab 11.2 lädt
   der Befehl seinen Einstieg über `https://<HUB_HOST>` (Port 443, wie der Agent) — Port 8091
   braucht die Maschine nicht.
3. Die Maschine erscheint in der Liste, sobald sich ihr Agent meldet. Ein Beitritt endet mit Ablauf,
   Höchstzahl oder „Widerrufen“; schon angebundene Maschinen bleiben. Ein Beitritt bindet nur neue
   Maschinen an, nie eine, die der Hub schon kennt.
4. **Reparieren über SSH …** bietet im selben Dialog denselben Weg an („Ein Befehl auf der
   Maschine“), auch für eine Maschine ohne gespeicherten SSH-Zugang: der Befehl gilt nur für diese
   Maschine.

Voraussetzung: der Hub hat seine CA (Standard ab dem Installskript). Ohne sie nennt die Oberfläche
das und erzeugt keinen Befehl. Der Befehl trägt ein Token; im Hub liegt nur seine Prüfsumme.

### Was maxsedo auf der Maschine installiert und ändert
- **Voraussetzungen**, über den Paketmanager der Maschine, nur was fehlt: systemd und glibc werden
  geprüft, nicht installiert; dazu libatomic, bash, curl, GNU tar, gzip, GNU coreutils und
  util-linux; für die Hardware-Anzeige lm-sensors, smartmontools, pciutils, usbutils, dmidecode.
- **Docker** (wenn gewählt): bei apt und dnf aus der Paketquelle von Docker
  (`download.docker.com`, mit ihrem Signaturschlüssel), bei zypper und pacman aus der
  Distribution; der Dienst `docker` wird eingeschaltet.
- **libvirt** (wenn gewählt): QEMU/KVM mit libvirt aus der Distribution, dazu xorriso für den
  Seed von cloud-init, UEFI-Firmware (OVMF) und swtpm für ein TPM in der VM; der Dienst wird
  eingeschaltet und das Netz `default` von libvirt gestartet.
- **Der Agent** als systemd-Dienst `maxsedo-agent`, als root:
  - `/opt/maxsedo-agent` (der laufende Stand, ein Link) und `/opt/maxsedo-agent.d/` (die Stände;
    jeder bringt sein eigenes Node und restic mit),
  - `/etc/maxsedo-agent/` (CA des Hubs, öffentlicher Signaturschlüssel, Token) und
    `/etc/maxsedo-agent.env`. Die Datei schreibt maxsedo bei jedem Reparieren neu; eigene Zusätze
    gehören in `/etc/maxsedo-agent/eigene.env` (ab 11.2; unter Windows
    `C:\ProgramData\maxsedo-agent\eigene.env`) — maxsedo legt sie nie an und ändert sie nie,
  - `/usr/local/libexec/maxsedo-agent-tausch`, `/etc/systemd/system/maxsedo-agent.service`,
    `/var/lib/maxsedo-agent/`.
- **Werkzeuge für einzelne Funktionen** (git, LVM, mdadm, Samba, NFS und andere) richtet kein
  Installskript ungefragt ein. Fehlt eines, steht es ab 11.2 vorab an der Funktion — „Auf dieser
  Maschine fehlt noch: … — **Jetzt einrichten**“ — und im Reiter **Software** unter „Für einzelne
  Funktionen“. Die Werkzeuge für VMs kommen nur mit der Rolle libvirt.
- **Der Schlüssel des Hubs** (wenn der Zugang gespeichert wird): eine Zeile
  `ssh-ed25519 … maxsedo-hub <host-id>` in `~/.ssh/authorized_keys` des Anmeldebenutzers.

### Was maxsedo nicht anfasst
- Das Node der Maschine, falls sie eines hat: der Agent läuft auf seinem eigenen. Updates dieses
  Node zeigt der Reiter **Software** wie jedes andere Paket.
- Andere Paketquellen, bestehende Container und Dateien. Ein schon installiertes Docker (auch
  `docker.io` der Distribution) bleibt, wie es ist.
- VMs, die maxsedo nicht angelegt hat: es ändert und löscht sie nur auf Knopfdruck, mit Bestätigung
  (Abschnitt „VMs bearbeiten“); eine Platte löscht es nur, wenn sie im Dialog einzeln angehakt ist.
- Einen zweiten Paketmanager installiert maxsedo nie.

### Der gespeicherte Zugang
Damit **Reparieren** und **Entfernen** auch ohne laufenden Agenten gehen, speichert der Hub einen
Zugang zur Maschine: nicht das eingegebene Passwort, sondern einen eigenen Schlüssel, den er beim
Anbinden erzeugt und einträgt (siehe oben), verschlüsselt mit `secret.key`. Ein sudo-Passwort wird
nur gespeichert, wenn sudo eines verlangt. Gespeichert wird erst, wenn der Agent sich gemeldet hat
und ein Login mit dem neuen Schlüssel gelungen ist.

### Nach dem Anbinden
Alles Weitere läuft über den Agenten, nicht mehr über SSH. Die Seite **Maschinen** führt alle
Maschinen in einer Liste — eine VM steht unter ihrem Hypervisor, eine VM ohne Agent trägt „ohne
Agent“ (unten, „VMs bearbeiten“). Ein Klick öffnet die Seite der Maschine. Ihre Reiter folgen den
Fragen, die man an sie hat, je mit Ansichten darunter; was es auf der Maschine nicht gibt, fehlt:
- **Übersicht** mit Auslastung und Zustand.
- **Container** mit den Ansichten Container, Projekte, Images, Volumes und Netze (Netze anlegen,
  unbenutzte löschen, Container verbinden). Fehlt Docker, sagt der Reiter das; installieren lässt
  es sich unter **Software**. Ein Container zeigt unter **Dateien** seinen Projektordner zum
  Bearbeiten und Deployen.
- **VMs** (ein Hypervisor: eine Maschine mit libvirt, unten). Fehlt libvirt, fehlt der Reiter;
  **Software** bietet die Installation an, wenn die Maschine virtualisieren kann — kann sie es
  nicht, nennt **Software** den Grund.
- **System** mit den Ansichten **Name und Zeit** (Hostname, Zeitzone, Zeitabgleich, eigene
  Zeitserver, die Uhr ohne Abgleich stellen), **Benutzer und Gruppen** (anlegen, sperren, löschen,
  sudo, SSH-Schlüssel, ab 11.0 den vollen Namen und die Shell eines Kontos ändern; nie root, ein
  Systemkonto, den Benutzer des Hubs oder das letzte Konto mit sudo), **Prozesse** (beenden, außer
  System, Zugang und Agent), **Dienste** und **Units** (Dienste und Units aller Typen starten,
  stoppen, neu starten, beim Start ein- und ausschalten), **Timer und Cron** (mit
  Kalender-Assistent und „jetzt ausführen"; eine eigene Aufgabe lässt sich ab 11.0 ändern),
  **Dateien** (der Datei-Explorer der ganzen Maschine: Geheimnisse wie Schlüssel und Passwörter
  zeigt er nie; Systempfade ändert er nicht, bestehende Dateien unter `/etc` lassen sich
  bearbeiten, neue dort nicht anlegen) und **Journal** (mit Zeitspanne, Priorität, Unit und Suche, auch zum
  Herunterladen).
- **Software:** in der Ansicht **Pakete** zuerst, was maxsedo auf der Maschine braucht und was
  fehlt („maxsedo auf dieser Maschine“) — die Voraussetzungen des
  Agenten, die Werkzeuge für die Anzeige und die Rollen Docker und libvirt, je mit
  „Installieren"; ein Werkzeug für eine einzelne Funktion (ReaR und `efibootmgr` für das
  Systemabbild) kommt nur auf diesen Knopf, nie mit „Fehlende installieren“ —, darunter alle
  installierten Pakete mit verfügbarem Update und Quelle.
  Unter **Quellen und Verlauf** Paketquellen hinzufügen (nur über https mit Signaturschlüssel) und
  entfernen, Pakete halten, der Verlauf; unter **Automatisch** Updates melden oder in einem
  Wartungsfenster installieren (nur Sicherheitsupdates oder alle), Neustart nach Bedarf oder
  geplant — mit Benachrichtigung. Die Fenster rechnen ab 11.0 in der Zeitzone der Maschine, wenn
  ihr Agent sie meldet (Agent ab 11.0), sonst in der des Hubs; die Ansicht nennt, welche gilt.
- **Netz & Sicherheit:** **Schnittstellen** (Brücke, VLAN, Bond, Adressen — über netplan, ifupdown,
  NetworkManager oder systemd-networkd), **Routen und DNS**, die **Firewall** (ufw, firewalld oder
  eine eigene nftables-Tabelle), **Offene Ports** und **Fernzugriff** (die Einstellungen von SSH).
  Ab 11.0 lässt sich eine eigene Regel der Firewall ändern, eine Regel ein- und ausschalten (unter
  nftables die eigenen) und Ping als Regel anlegen (nicht mit ufw). Jede Änderung an Netz, Firewall
  und SSH kehrt nach 60 s von selbst zurück, wenn Sie sie nicht behalten — und maxsedo sperrt nie
  den Weg zum Hub und zu SSH.
- **Hardware:** unter **Geräte** Datenträger mit Zustand (SMART, Selbsttest), Speichermodule,
  Board, Netzkarten und Geräte; unter **Speicher** Dateisysteme nur auf freien Geräten anlegen,
  unter `/mnt`, `/media`, `/srv` und `/data` einhängen (auf Wunsch dauerhaft), LVM, RAID und ZFS
  (auch eine Platte ersetzen, Eigenschaften, Rollback, Import), NFS- und SMB-Freigaben,
  Netzlaufwerke einhängen, Swap. Was ein Gerät beschreibt oder löscht, verlangt den eingetippten
  Namen.
- **Backup** (Abschnitt 3).

Im Kopf der Seite stehen **Terminal** und **Logs** — beide öffnen sich im Dock unten auf der
Seite —, **Ein/Aus** (neu starten und, ab 11.0, herunterfahren; eine heruntergefahrene Maschine
schalten Sie am Gerät oder über ihren Hypervisor wieder ein) und **⋯** mit den Einstellungen der
Maschine und den Handlungen an ihrem Agenten (unten). Auf der Seite **Maschinen** lassen sich
mehrere Maschinen auswählen und gemeinsam schalten; was an mehreren Zielen zugleich etwas
unterbricht oder entfernt, verlangt ab 11.0 die eingetippte Anzahl, an einer Maschine ihren Namen.
Ab 11.4 gilt das auch für VMs ohne Agent: **Starten …** startet die ausgeschalteten VMs der Auswahl
über ihren Hypervisor, **Neu starten …** und **Herunterfahren …** schalten eine VM ohne Agent
ebenfalls dort. Es gibt eine Rückfrage für alle, das Ergebnis nennt je Maschine, was abgelehnt
wurde, und was sich nicht schalten ließ (läuft schon, angehalten, Hypervisor nicht verbunden),
steht mit seinem Grund daneben.
Mit Strg+K (⌘K) öffnet sich eine Suche über Seiten, Maschinen, Projekte, Container und ihre
Handlungen.

Was System, Firewall, Benutzer, Aufgaben, Paketquellen, Wartung und Dateien ändert, darf der
Verwalter der Maschine (Agent ab 9.3; bis Version 9 nur der Administrator). Eine
Ausnahme: Richtet ein Bediener das Werkzeug für ein Systemabbild ein, trägt maxsedo unter Debian die
dafür nötige offizielle Paketquelle mit ein (Abschnitt 3).

### VMs und Projekte anlegen
- **VM anlegen** (Seite **Maschinen** oder Reiter **VMs** eines Hypervisors; libvirt auf x86_64): ein
  Assistent in vier Schritten —
  **Quelle** (ein Cloud-Image wie Debian 13 oder Ubuntu 24.04, eine ISO aus einem Pool, im Dialog
  hochgeladen oder von einer https-Adresse geladen, ein vorhandenes Abbild als Import — qcow2, raw,
  VMDK, VHDX, OVA, gewandelt in eine Kopie, das Original bleibt — oder leer mit Netzstart),
  **Profil** (Linux, Windows oder andere: Firmware UEFI, UEFI mit Secure Boot oder BIOS, Bus der
  Platten, Netzkartenmodell, Uhr, TPM 2.0; für Windows die Treiber-CD virtio-win, die der Hypervisor von
  ihrer festen Adresse lädt und gegen ihre Summe prüft), **Ressourcen** (vCPU mit CPU-Modus und
  Topologie, Arbeitsspeicher, bis zu acht Platten in beliebigen Pools, Netzkarten an einem Netz
  oder einer Brücke des Hypervisors, auf Wunsch mit VLAN) und **Prüfen** mit „Danach starten". Aus einem
  Cloud-Image richtet cloud-init einen Benutzer mit sudo ein: mit Ihren öffentlichen SSH-Schlüsseln, mit
  einem Passwort oder mit beidem. Mit Passwort fragt sudo danach, und es gilt an der Konsole; über SSH
  gilt es nur mit dem Haken „Anmeldung über SSH mit diesem Passwort erlauben“ (dann mindestens 12
  Zeichen). Ein Passwort braucht am Hypervisor Agent 11.4. Eigene Dateien liegen im Pool `maxsedo` unter `/var/lib/libvirt/maxsedo`. Aus
  einer ISO bedienen Sie den Installer in der grafischen **Konsole** im Browser; der Hypervisor öffnet
  dafür nur `127.0.0.1`, kein Port nach außen. Passt eine Platte oder ein Import nicht in seinen
  Pool, sagt es der Assistent vorher.
- Die VM steht danach als Maschine in der Liste, unter ihrem Hypervisor und „ohne Agent“.
  **Anbinden …** (Menü **⋯**) bindet sie an wie jede Maschine, mit Adresse und Benutzer vorbelegt,
  soweit der Hypervisor sie kennt; angemeldet wird mit deinem privaten Schlüssel.
- Die VM, in der der Hub selbst läuft, lässt sich in maxsedo nur starten.
- **VM löschen …** (Menü **⋯**) nur ausgeschaltet und ohne Snapshots, mit dem eingetippten Namen,
  und nie eine VM mit **Schutz** oder eine Vorlage, von der ein verknüpfter Klon abhängt. Eine VM,
  die maxsedo angelegt hat, geht samt Definition, Platten, Seed, NVRAM und AppArmor-Profil, wenn keine andere
  VM eine ihrer Platten benutzt; von einer anderen VM gehen die Definition und nur die Platten, die
  Sie anhaken. maxsedo sichert vorher nichts.

### VMs bearbeiten
Eine VM ist eine Maschine wie jede andere: ein Klick in der Liste öffnet ihre Seite (Hypervisor mit
libvirt und Agent ab 8.11; was ab 9.4 dazukam, braucht Agent 9.4). Was der Hypervisor an ihr liest
und schaltet, steht dort auch ohne Agent in der VM: Ein und Aus, Konsole, Hardware, Snapshots,
Sicherung. Ab 11.4 (Agent 11.4 am Hypervisor) misst der Hypervisor dazu die **Auslastung** jeder
laufenden VM: in der Liste der Maschinen stehen CPU (in Prozent ihrer vCPUs, auch unter Hyper-V — dort zeigt der
Hyper-V-Manager den Anteil am ganzen Host) und Arbeitsspeicher
auch für eine VM ohne Agent, auf ihrer Seite der Verlauf über 1, 6 und 24 Stunden — unter libvirt
CPU, Arbeitsspeicher, Datenträger und Netz, unter Hyper-V CPU und der Speicherbedarf des Gasts. Der
Arbeitsspeicher ist, was der Gast belegt, wo er es meldet (libvirt: ein Gast mit Ballon-Treiber und
Statistik; Hyper-V: mit Integrationsdiensten), sonst unter libvirt, was die VM am Hypervisor belegt.
Was nur ein Agent in der VM liest — System, Software, Container, die Belegung der Dateisysteme —,
zeigt bis dahin „Erfordert den Agenten“ mit **Anbinden …**. Ist die VM angebunden, steht sie weiter nur
einmal da: maxsedo führt Agent und VM über die System-UUID zusammen (bei einem Agenten vor 11.0 über
die MAC-Adresse einer Netzkarte); eine falsche Zuordnung löst **⋯ → „Zuordnung von Agent und VM
lösen …“**.
- **Konsole** (Knopf im Kopf der Seite; noVNC, über den Hub; nur an einer laufenden VM): sie füllt
  die Seite, mit einer Leiste für **Tasten** (Kombinationen wie Strg+Alt+Entf), **Einfügen** (Text
  als Tastendruck) und **Ansicht** (Skalierung, „Vollbild“, „Nur ansehen“, „In eigenem Fenster
  öffnen“). Reißt die Verbindung ab — etwa
  weil der Agent des Hypervisors neu startet —, verbindet die Konsole ab 10.8 von selbst neu (bis zu
  achtmal, in wachsenden Abständen). Ein
  Windows-Gast mit Agent zeigt im Kopf dazu **RDP** (Remote-Desktop). Die Konsole ist der
  Bildschirm der VM: Sie geht auch beim Start, ohne Netzwerk und wenn das Betriebssystem nicht mehr
  reagiert — so bleibt etwa ein Neustart der Maschine im Blick. Remote-Desktop ist eine Anmeldung am
  laufenden Windows.
- **Übersicht** mit Zustand, Adressen, Beschreibung und Autostart.
- **Ein/Aus** (im Kopf der Seite): starten, herunterfahren (auf Wunsch mit Frist, danach hart aus),
  neu starten, Reset, pausieren und fortsetzen, **Speichern und anhalten** (der Zustand auf die
  Platte, die VM ist aus und kehrt beim Start dorthin zurück), hart ausschalten.
- **Hardware → Virtuelle Hardware:** vCPU samt CPU-Modus und Topologie, Arbeitsspeicher, Platten (neu, aus einem Pool,
  vergrößern, Bus, in einen anderen Pool **verschieben** — auch im Betrieb), Netzkarten an Netz
  oder Brücke mit VLAN, Firmware und Secure Boot, TPM, Uhr und Enlightenments, CD-Laufwerk,
  Bootreihenfolge, USB- und PCI-Geräte durchreichen (ein Gerät, das der Hypervisor selbst
  benutzt — eine eingehängte Platte, auch in einem ZFS-Pool, eine Netzkarte in Betrieb, die Grafik
  der Konsole —, sperrt maxsedo). Ein Volume hängt mit dem Format seines Namens ein (`.qcow2`
  qcow2, sonst raw); VMDK und VHDX kommen über den Import. Was nur ausgeschaltet geht, sagt der
  Dialog. Während eine VM geklont wird, nimmt sie keine Änderung an.
- **Hardware → „Auf virtio umstellen“** (ab 11.2, Agent 11.2; an einer Windows-VM, die noch an SATA
  oder einer emulierten Netzwerkkarte hängt): eine Karte führt in der Reihenfolge, die funktioniert.
  (1) **Treiber-CD einlegen** — der Hypervisor lädt virtio-win einmal und legt sie in ein leeres
  CD-Laufwerk — und in Windows die Treiber installieren; die Karte nennt den Befehl. (2)
  **Vorbereiten:** maxsedo fährt die VM herunter, stellt Netzwerkkarten und Nebenplatten um und
  startet sie; hat die VM nur eine Platte, hängt es dafür eine Hilfsplatte von 1 GiB an, damit
  Windows den Treiber für virtio-Platten beim Start lädt. (3) Sobald der Gast-Agent eine virtio-Platte
  meldet: **Abschließen** stellt die Startplatte um und entfernt die Hilfsplatte wieder. Ohne
  Gast-Agent gibt es dafür einen eigenen Knopf mit eigener Bestätigung. Windows sieht danach eine
  neue Netzwerkkarte: die MAC-Adresse bleibt, eine fest eingetragene IP-Adresse wird dort noch
  einmal eingetragen. Zurück geht es über den Bus der Platten (SATA) und das Modell der Netzkarte.
- **Hardware → „Gast-Agent einrichten“** (ab 11.2): antwortet in einer VM kein QEMU-Gast-Agent,
  nennt die Karte den Weg — den Kanal an der VM und den Befehl im Gast (Windows: von der Treiber-CD).
  Mit ihm liest maxsedo Adressen und Platten aus dem Gast, fährt sauber herunter und hält für eine
  Sicherung die Dateisysteme an.
- **Hardware → Optionen:** **Schutz** (kein Löschen, kein Zurücksetzen oder Löschen von Snapshots;
  Ausschalten bleibt), **Startreihenfolge** beim Hochfahren des Hypervisors mit Wartezeit,
  **Umbenennen** und **Vorlage**.
- **Backup → Snapshots:** anlegen, zurücksetzen (mit dem eingetippten Namen; der Stand danach ist weg) und
  löschen — als interne Snapshots in qcow2; eine VM mit einer Platte in einem anderen Format
  bekommt keine, die Seite nennt den Grund. Ein Snapshot liegt in den Platten der VM und ersetzt
  keine Sicherung (Abschnitt „Pläne“). Eine UEFI-NVRAM als Rohdatei lässt sich in der
  **Übersicht** (ausgeschaltet) auf qcow2 umstellen.
- **⋯ → „Klonen …“**, ausgeschaltet; der Klon bekommt neue MAC-Adressen. Ab 11.4 (Agent 11.4)
  wählen Sie den **Ziel-Pool**: den eigenen Pool „maxsedo“ oder einen anderen aktiven Pool, der
  Dateien in einem Ordner hält. Der Dialog nennt, was der Klon braucht und was im Pool frei ist; der
  Hypervisor prüft es vor dem Kopieren noch einmal und weist einen Klon ab, den der Pool nicht
  fasst. „VM löschen“ nimmt die Platten eines solchen Klons auch aus dem anderen Pool mit. Von einer **Vorlage** auch als
  **verknüpfter Klon**: seine Platten sind schlanke Schichten über denen der Vorlage. Eine Vorlage
  startet nicht und bekommt keine Snapshots und keine größere Platte; „Vorlage“ aufheben geht erst,
  wenn kein verknüpfter Klon mehr an ihr hängt.
- **Hardware → XML:** die Definition im Editor, gespeichert erst nach der Prüfung durch libvirt. Neu
  hinzukommen darf nur, was auch **Virtuelle Hardware** zuließe: keine Einträge im Namensraum
  qemu, Platten aus einem Pool oder eine freie ganze Platte des Hypervisors, Geräte, die der
  Hypervisor nicht benutzt.
- Der Reiter **VMs** des Hypervisors führt neben seinen VMs die Ansichten **Netze** (NAT, isoliert,
  an einer Bridge des Hypervisors;
  bearbeiten: DHCP-Bereich und feste Adressen) und **Speicher** (Pools in einem leeren Ordner, als
  Administrator auch auf NFS, einer Volume Group von LVM oder einem ZFS-Dataset; Volumes, ISO von
  einer https-Adresse laden oder hochladen — ein raw-Abbild, das sich am Kopf als anderes Format
  zeigt, weist maxsedo ab). Gelöscht wird nur, was keine VM nennt; ein Pool wird nur aus libvirt
  entfernt, seine Dateien bleiben.
- **Projekt anlegen** (Seite **Projekte** oder **Container → Projekte** einer Maschine): ein Ordner
  `/srv/docker/<name>` mit einer `compose.yaml`,
  angelegt als Besitzer von `/srv/docker`, nach einer Prüfung durch `docker compose config`; ein
  bestehender Ordner wird nie überschrieben — gibt es ihn schon und benutzt ihn kein Container,
bietet der Dialog an, ihn zu ersetzen. Danach auf Wunsch der Deploy. Eine `env_file` braucht
beim Anlegen `required: false`. Weitere Dateien kommen
  im Reiter **Dateien** des Containers dazu; entfernt wird ein Projekt über seine Container und
  „Ordner löschen".
- **Projektwurzeln:** maxsedo führt Projekte in den Ordnern, die eine Maschine als Projektwurzel
  kennt. `/srv/docker` gilt immer; liegen Ihre Stacks woanders — etwa unter `/opt/stacks` —, stehen
  sie in der Liste als „außerhalb“: sichtbar, aber ohne Dateien, Variablen und Deploy. Ab 11.4 nimmt
  ein Administrator den Ordner in der Oberfläche auf: **Ordner aufnehmen …** am Hinweis des Projekts
  oder Containers, **Aufnehmen …** in der Projektliste, oder **Projektwurzeln** über der
  Projektliste einer Maschine (dort auch wieder austragen). Die Maschine prüft den Ordner selbst:
  nie ein Ordner direkt unter `/`, ein Systempfad oder ein ganzer Heimatordner. An den Ordnern und
  Containern ändert das nichts; wer die Maschine bedienen darf, bearbeitet danach dort Dateien.
- **Einen Job abbrechen** (ab 11.4, Agent 11.4): Deploy, Ziehen eines Images, Start und Stopp eines
  Projekts laufen je Maschine nacheinander. Hängt einer — ein Pull ohne Netz, ein langer Bau —,
  wartet alles dahinter. Im Dock unter **Aufgaben** steht am Protokoll eines wartenden oder
  laufenden Jobs **Abbrechen**: ein wartender geht aus der Reihe, ohne dass etwas lief; bei einem
  laufenden endet der Schritt sofort, und was schon geschehen ist, bleibt (gezogene Images, schon
  neu erzeugte Container) — ein erneuter Deploy bringt das Projekt wieder auf einen Stand.

### VMs zu einem anderen Hypervisor ziehen
Ab 10.1, zwischen Hypervisoren mit libvirt und zwischen Windows Servern mit Hyper-V; beide brauchen
den Agenten 10.1 (Linux dazu `qemu-img` und `qemu-storage-daemon`, wie für das Sichern von VMs als
Ganzes), und Sie die Rolle Verwalter auf beiden.
- An einer **ausgeschalteten** VM: **⋯ → „Zu anderem Hypervisor …“** — kopieren oder verschieben, mit
  Vorschau: Platz im Ziel-Pool und ob der Name frei ist, Netze je Netzkarte, Maschinentyp und
  CPU-Modell (mit angebotener Anpassung), Firmware und TPM, durchgereichte Geräte (werden entfernt),
  Snapshots, Autostart. Bei libvirt ist das Ziel ein Pool in einem Verzeichnis.
- Es geht alles mit: jede Platte, NVRAM, der Zustand des TPM und die Definition. Die Daten gehen über
  den Hub, leere Bereiche bleiben leer, jede Platte wird am Ziel an ihrer Prüfsumme geprüft; erst
  danach legt das Ziel die VM an. Fortschritt an der VM und im Reiter **VMs** des Hypervisors unter
  „Migrationen“; Abbrechen
  geht jederzeit, beide Seiten räumen dann ab, was der Lauf anlegte.
- **Kopieren** lässt die Quelle stehen; die Kopie bekommt eine neue UUID und neue MAC-Adressen (auf
  Wunsch die alten). **Verschieben** behält UUID und MAC und löscht die Quelle mit dem eingetippten
  Namen erst nach geprüfter Ankunft, und nur, wenn sie sich seither nicht geändert hat.
- **Snapshots:** Verschieben nur ohne; Kopieren auf Wunsch mit „zusammenführen“ (der heutige Stand
  als eine Platte, am Ziel ohne Snapshots). Hyper-V mit vTPM: die Schlüssel des Wächters gehen nur
  mit, wenn Sie es ausdrücklich wählen.

### Maschine bearbeiten
**⋯ → „Einstellungen …“** auf der Seite der Maschine: Anzeigename und Tags; SSH-Zugang neu
hinterlegen (gespeichert erst nach
gelungener Verbindung zu genau dieser Maschine) oder löschen; den Hostkey ansehen und vergessen (nach
dem Neuaufsetzen der Maschine); ein neues Agent-Token ausstellen.

### Reparieren und Entfernen
Beides steht im Menü **⋯** der Maschine und in ihrer Zeile auf der Seite **Maschinen**.
- **Reparieren über SSH …** installiert den Agenten über SSH neu, mit dem gespeicherten Zugang oder einem
  eingegebenen; ab 10.1 ohne SSH über einen Befehl auf der Maschine („Eine Maschine ohne SSH anbinden“).
  Für eine Maschine, deren Agent nicht mehr läuft.
- **Agent entfernen …** (bis 10.16 „Host entfernen“) startet auf der Maschine die Deinstallation des
  Agenten; die Maschine meldet sich danach
  selbst ab, und der Hub nimmt den Schlüssel des Hubs aus `authorized_keys`. Eine VM bleibt danach
  als VM ohne Agent in der Liste: ihr Hypervisor führt sie weiter.
- Was nach dem Entfernen bleibt: Voraussetzungen, Docker und libvirt samt Containern und VMs, die
  Paketquelle von Docker. maxsedo deinstalliert keine Rollen: der Weg zurück ginge über die
  Container und VMs der Maschine.

### Windows als Maschine (Server ab 9.0, Windows 10 und 11 ab 9.5)
Ein Windows-Rechner wird angebunden wie eine Linux-Maschine: **Maschine anbinden**, Adresse, Benutzer,
Passwort oder Schlüssel. maxsedo erkennt Windows an der Antwort der Maschine. Ein Windows Server lässt
sich ab 10.1 auch ohne SSH anbinden („Eine Maschine ohne SSH anbinden“); dafür braucht er den
OpenSSH-Server unten nicht.

**Was die Maschine braucht**
- Windows Server 2019, 2022 oder 2025 (gemessen an allen dreien; Hyper-V und Remote-Desktop an
  2025) oder, ab 9.5, Windows 10 (ab 1809) und Windows 11 in den Editionen Pro, Enterprise oder
  Education (gemessen an Windows 11 Enterprise) — jeweils auf x86_64. Windows Home und Windows
  Server 2016 lehnt das Anbinden mit dem Grund ab.
  Auf Windows 10 und 11 heißen die Rollen „optionale Features“; Hyper-V steht dort nur zur
  Verfügung, wenn das optionale Feature Hyper-V eingeschaltet ist.
- Den OpenSSH-Server von Windows und einen Benutzer aus der Gruppe Administratoren. Einschalten,
  in PowerShell als Administrator:

  ```powershell
  Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
  Set-Service -Name sshd -StartupType Automatic
  Start-Service -Name sshd
  Set-NetFirewallRule -Name OpenSSH-Server-In-TCP -Profile Any
  ```

- Die Maschine erreicht den Hub unter `https://<HUB_HOST>` (Port 443).

**Was maxsedo installiert:** den Windows-Dienst `maxsedo-agent` (Konto LocalSystem) mit seinem
Programm unter `C:\Program Files\maxsedo-agent\` — es wird auf der Maschine aus der Quelle im
signierten Bundle übersetzt (.NET Framework 4, Teil von Windows Server) — und seine Daten unter
`C:\ProgramData\maxsedo-agent\`, lesbar nur für SYSTEM und Administratoren. Der Schlüssel des Hubs
steht in `C:\ProgramData\ssh\administrators_authorized_keys`. Voraussetzungen, Docker und libvirt
gibt es auf Windows nicht.

**Maschinen, auf denen nur freigegebene Programme laufen** (AppLocker, App Control for Business,
ein Virenschutz mit Freigabeliste): maxsedo bringt keine eigene Code-Signatur mit. Von den
Programmen des Agenten ist nur `node.exe` signiert (OpenJS Foundation). Nicht signiert sind
`dienst.exe` und das Hilfsprogramm der Konsole (`konsole\konsole-<kennung>.exe`) — beide übersetzt
die Maschine selbst —, dazu `restic.exe` und `rclone.exe`, die unverändert von ihren Projekten
kommen, und `pagent.exe` aus einer Bibliothek. Geben Sie dort vor dem Anbinden die beiden Ordner
`C:\Program Files\maxsedo-agent\` und `C:\ProgramData\maxsedo-agent\` frei (Regel nach Pfad);
schreiben dürfen in beide nur SYSTEM und Administratoren. Ob das Bundle unverändert ist, prüft das
Installskript vor jedem Eingriff an der Signatur des Hubs.

**Was Sie danach sehen und tun können** — dieselben Reiter wie unter Linux (ohne **Container**),
mit den Wörtern von Windows:
- **Übersicht** und **Hardware**: Auslastung, Prozessor, Speichermodule, Platten mit Zustand,
  Laufwerke, Netzkarten. Ab Agent 9.5 dazu Edition und Build, Aktivierung, Domäne oder
  Arbeitsgruppe, Zeitquelle, warum Windows einen Neustart verlangt, Microsoft Defender, BitLocker je
  Laufwerk (nur Zustand und Art der Schutzvorrichtung, nie ein Schlüssel) und der Remote-Desktop.
- **System:** **Name und Zeit** (mit `w32time`; auf einem Domänenmitglied gibt die Domäne die Zeit),
  **Lokale Benutzer und Gruppen** (nie das Konto des Hubs oder das letzte aktive Mitglied der
  Administratoren), **Prozesse**; dazu **Dienste**: alle Windows-Dienste mit Zustand und Starttyp;
  starten, stoppen,
  neu starten, den Starttyp setzen — Automatisch, Automatisch (verzögert), Manuell, Deaktiviert (nie
  den Dienst von maxsedo selbst). Stoppen, Neustart und Deaktivieren warten, bis ein Lauf auf der
  Maschine (Update, Backup) fertig ist. **Geplante Aufgaben** anlegen (im Ordner `\maxsedo\`),
  ausführen, ein- und ausschalten, ab 11.0 auch ändern.
- **Updates & Rollen:** unter **Updates** ausstehende Windows-Updates suchen und installieren (alle
  oder einzelne), dazu die installierten Programme — ab 11.0 lässt sich dort ein Programm aus
  „Programme und Features“ entfernen, wenn Windows dafür einen stillen Weg nennt (nie OpenSSH: darüber
  repariert und entfernt der Hub den Agenten). Rollen und
  Features hinzufügen und entfernen — mit einer Vorschau, was dazukommt oder mitgeht; was
  Windows und maxsedo selbst brauchen (.NET, PowerShell), lässt sich nicht entfernen. Ab Agent 9.5
  als eigene Ansichten: **Rollen und Features** als Baum, **Capabilities** (Features on Demand),
  auf Windows 10 und 11 die optionalen Features, **Programme (winget)** (für alle Benutzer); unter
  **Richtlinie und Verlauf**, was eine Gruppenrichtlinie für Windows Update vorgibt (WSUS,
  Automatik, Zeitplan, Aufschub), die Update-Dienste, der Verlauf und ausgeblendete Updates
  (ausblenden in der Liste, einblenden dort). Die Wartung im Fenster (**Automatisch**) installiert
  Windows-Updates nur, wenn keine Richtlinie selbst installiert — sie stünden sonst gegeneinander.
- **Netz & Sicherheit:** Netzkarten und Adressen, Routen und DNS, die Windows-Firewall (mit
  Rückkehr nach 60 s wie unter Linux; ab 11.0 eine eigene Regel ändern, jede Regel ein- und
  ausschalten, Ping als Regel) und die offenen Ports. Ab Agent 9.5 lässt sich jede Netzkarte
  bearbeiten — IPv4 und IPv6 (DHCP oder statisch), DNS-Server, DNS-Suffix, MTU und Routen —, ebenso
  mit Rückkehr nach 60 s ohne „Behalten“.
- **Hardware → Speicher** (Agent 9.5): Datenträger mit Partitionen und Volumes — initialisieren (GPT oder MBR),
  online und offline schalten, leeren, Partitionen anlegen, formatieren (NTFS, ReFS, exFAT, FAT32),
  vergrößern und verkleinern in den Grenzen, die Windows nennt, Bezeichnung und Laufwerksbuchstabe,
  löschen —, Speicherpools mit virtuellen Datenträgern (einfach, Spiegel, Parität) und
  SMB-Freigaben mit Rechten je Konto, auf Wahl mit den Rechten im Dateisystem, zugriffsbasierter
  Aufzählung, Verschlüsselung, Offline-Verfügbarkeit und einer Grenze der Verbindungen; dazu die
  Einstellungen des SMB-Servers (Signieren, Verschlüsseln; SMB 1 bleibt aus). Was das System trägt
  (Datenträger von Windows, Auslagerungsdatei, Speicherorte von Hyper-V, eine benutzte Freigabe),
  lässt sich nicht löschen oder formatieren; was ein Gerät leert, verlangt den eingetippten Namen.
- **System → Dateien** und die **Ereignisanzeige** (Kanal, Stufe, ID, Suche; „Herunterladen“ lädt
  die gewählte Spanne des gewählten Protokolls als Datei; Zeiten ab 11.0 in der Zeit der Maschine). Das
  **Terminal** im Dock ist PowerShell in einem echten Pseudo-Terminal von Windows (ConPTY, ab
  Windows Server 2019 und Windows 10 1809) — Pfeiltasten, Vervollständigung, Strg+C, Editoren und
  Rückfragen wie an der Konsole; das kleine Hilfsprogramm dafür übersetzt die Maschine beim ersten
  Öffnen selbst (einige Sekunden). Ohne ConPTY läuft das Terminal zeilenweise und nennt den Grund.
  An Windows Server 2019 verschluckt die Eingabezeile von PowerShell (PSReadLine 2.0.0) ein
  eingegebenes „€“; in `cmd` oder nach `Remove-Module PSReadLine` kommt es an.
- **RDP** (Remote-Desktop, Knopf im Kopf der Seite; Agent 9.5): der Desktop der Maschine im Browser, angemeldet mit einem
  Windows-Konto, das sich per Remote-Desktop anmelden darf; die Anmeldung geht vom Browser zur Maschine,
  der Hub sieht kein Passwort. maxsedo verbindet über den Agenten an der Maschine selbst — die Firewall darf
  RDP aus dem Netz gesperrt lassen. Zwischenablage, Tastenkombinationen, die Auflösung nach der
  Größe des Fensters, Vollbild und ein eigenes Fenster. Der Stand (an, Anmeldung auf Netzwerkebene,
  Port, Firewall, Gruppenrichtlinie) steht unter **Netz & Sicherheit → Fernzugriff**; ein
  Verwalter der Maschine schaltet ihn dort ein und aus —
  nie gegen eine Gruppenrichtlinie. Über http gilt dasselbe wie bei der Konsole einer Hyper-V-VM.
- **VMs** (mit der Rolle Hyper-V — die Maschine ist dann ein Hypervisor, jede VM steht als Maschine
  mit eigener Seite in der Liste): starten, herunterfahren, neu starten, Reset, pausieren,
  **Speichern**, ausschalten; anlegen mit dem Assistenten (Generation 1 oder 2, Secure Boot für
  Windows oder Linux, TPM, dynamischer Speicher mit Grenzen, mehrere Platten, Switch mit VLAN,
  ISO, Prüfpunkt-Typ, Startverhalten, „danach starten"; eine vorhandene VHDX oder VHD an Ort und
  Stelle nur als Administrator); ändern (Prozessoren, Speicher, Autostart, DVD, Netzkarten über
  ihre Kennung, Platten hinzufügen oder vergrößern, Integrationsdienste, Prüfpunkt-Typ, TPM,
  **Schutz**, Umbenennen, Konfigurationsversion heben — ohne Weg zurück, mit dem eingetippten
  Namen); Prüfpunkte (an der VM unter **Backup → Prüfpunkte**) anlegen, zurücksetzen (mit dem
  eingetippten Namen) und löschen; löschen nur
  ausgeschaltet, ohne Prüfpunkte und mit dem eingetippten Namen — von den Platten nur die
  angehakten. Virtuelle Switches (Ansicht **Switches**) anlegen und einen ohne VM löschen. Ab 10.1
  eine ausgeschaltete VM
  auf einen anderen Windows Server kopieren oder verschieben („VMs zu einem anderen Hypervisor ziehen“).
- **Konsole einer Hyper-V-VM** (Knopf **Konsole** im Kopf der VM) im Browser wie VMConnect (Agent 9.4): angemeldet wird mit einem
  Windows-Konto mit Rechten an Hyper-V; die Anmeldung geht vom Browser zum Hypervisor, der Hub sieht kein
  Passwort. Wählbar sind der Bildschirm (auch BIOS und Installer) und die erweiterte Sitzung eines
  Windows-Gasts mit Zwischenablage. Über http geht die Anmeldung unverschlüsselt durchs Netz — die
  Oberfläche sagt es und verbindet nur nach Ihrem ausdrücklichen Ja; sicher ist https.
- **Backup** (Abschnitt 3).
- **Neu starten**, ab 11.0 **Herunterfahren** und **Agent entfernen** wie bei Linux; das Entfernen
  nimmt Dienst, Programm und
  Daten des Agenten restlos weg.


## 3. Backup
maxsedo sichert Maschinen samt ihren Anwendungen und holt sie zurück — einzelne Dateien, die Maschine
auf einen früheren Tag, die ganze Maschine auf neue Hardware oder als zweites System. Darunter
arbeitet [restic](https://restic.net): jede Sicherung überträgt nur, was sich geändert hat, und lässt
sich trotzdem vollständig zurückholen. restic und [rclone](https://rclone.org) bringt der Agent mit;
auf der Maschine wird dafür nichts installiert. Für einen Speicherort über SFTP braucht die Maschine den
SSH-Client (`ssh` und `ssh-keyscan`; Paket `openssh-client` bzw. `openssh-clients`).

Drei Wörter genügen:
- **Speicherort:** der Speicher außerhalb der Maschine, auf dem die Sicherungen liegen — ein NAS, eine
  Freigabe, ein Cloud-Speicher. Er wird einmal angelegt und gilt für alle Maschinen.
- **Schutz:** was von einer Maschine gesichert wird, wohin und wann. Je Maschine einer.
- **Sicherung:** die Daten einer Maschine, wie sie zu einem Zeitpunkt waren.

Unter **Backup** stehen fünf Reiter: **Maschinen** (welche Maschine ist geschützt, und was lässt sich
aus ihrem Schutz zurückholen), **Wiederherstellen**, **Verlauf** (was geschah), **Speicherorte** und
**Erweitert** (eigene Pläne, Wochenbericht). An einer Maschine führt der Reiter **Backup** dieselben
Ansichten für diese Maschine, an einer VM dazu **Snapshots** (Hyper-V: **Prüfpunkte**) — sie liegen
auf demselben Speicher wie die VM und sind keine Sicherung.

Wer was darf:
- **Leser** sieht Maschinen, Sicherungen, Verlauf und den Wochenbericht.
- **Bediener** schützt Maschinen, startet Sicherungen, holt zurück und sieht den Ordnerbaum einer Maschine.
- **Administrator** legt Speicherorte an und ändert sie, lädt die Schlüsseldatei, stellt einen
  Rettungscode aus, stellt ein Abbild im Netz bereit, lädt aus einer Sicherung herunter, erneuert
  Schlüssel, bindet vorhandene Sicherungen ein und sendet den Wochenbericht von Hand.

### Eine Maschine schützen
**Backup → Maschinen → Schützen …** (oder im Reiter **Backup** der Maschine) führt in vier Schritten:

1. **Was:** **Diese Maschine schützen** ist vorgewählt — alles, was es braucht, um sie nach einem
   Ausfall zurückzubringen: System, Dateien und Anwendungen, auch die, die später dazukommen. Wie das
   gesichert wird, wählt maxsedo selbst. **Nur bestimmte Daten** sichert gewählte Ordner und
   Anwendungen; die Maschine selbst kommt daraus nicht zurück.
2. **Wohin:** ein Speicherort, auf Wahl eine **zweite Kopie** an einem anderen — fällt ein Speicher aus
   oder wird er verschlüsselt, bleibt der andere.
3. **Wann:** täglich, an Wochentagen, stündlich, monatlich oder nur von Hand, und wie lange Sicherungen
   bleiben: **Standard** (7 Tage, 4 Wochen, 12 Monate), **Kurz**, **Lang** (14 Tage, 8 Wochen,
   24 Monate, 5 Jahre), **Alles behalten** oder eigene Stufen. Die Uhrzeiten gelten in der Zeit der
   Maschine. War sie aus, wird die Sicherung einmal nachgeholt, sobald sie verbunden ist. Unter
   **Erweitert**: Ausnahmen, ein Zeitfenster für Prüfen und Platz freigeben, und je Anwendung, was
   während der Sicherung mit ihr geschieht.
4. **Prüfen:** maxsedo prüft an der Maschine, was sich sichern lässt, und sagt es, bevor etwas
   gespeichert ist — **Damit können Sie** nennt die vier Fälle, für die der Schutz reicht:

   | Fall | Was daraus zurückkommt |
   |---|---|
   | Einzelne Dateien zurückholen | eine gelöschte oder überschriebene Datei, ein Ordner, eine Datenbank |
   | Auf einen früheren Stand zurücksetzen | die Maschine, wie sie an einem früheren Tag war — nach einem Fehler oder einem Virus |
   | Auf neuer Hardware oder als neue VM | die ganze Maschine auf einem leeren Gerät |
   | Als zweites System mit gleichem Stand | eine Kopie neben dem Original, zum Testen oder für einen Umzug |

   Was einem Fall im Weg steht, steht unter **Das steht im Weg** mit dem Knopf, der es behebt (etwa
   „Einrichten …“ für das Programm des Rettungsmediums oder die Windows Server-Sicherung, „Agent
   aktualisieren“). **Gleich jetzt sichern** ist vorgewählt.

Danach bietet die Maschine **Jetzt sichern**, **Ändern**, **Wiederherstellen …** und **Schutz
entfernen**. Ihr Reiter **Backup** zeigt, was gesichert wird, die letzte gelungene und die nächste
Sicherung und **Zuletzt probeweise zurückgeholt**: jeden Monat prüft maxsedo die Sicherungen und holt
eine Auswahl probeweise zurück — der Beleg, dass sich aus ihnen wirklich etwas zurückholen lässt.

Was maxsedo je Maschine daraus macht:
- **Linux mit Agent:** ein Systemabbild (startet auf leerer Hardware; braucht Relax-and-Recover, das
  maxsedo mit einem Klick einrichtet), alle Dateien und die Anwendungen in Docker.
- **Windows Server mit Agent:** die Windows Server-Sicherung über alle Laufwerke samt Systemstatus
  („Windows Server“, unten).
- **Eine VM ohne Agent:** als ganze VM über ihren Hypervisor (libvirt oder Hyper-V). Einzelne Ordner
  und Anwendungen erfordern den Agenten in der VM.
- **Eine VM mit Agent, deren Hypervisor an diesem Hub angebunden ist:** als ganze VM über den
  Hypervisor statt als Abbild aus dem Gast; Anwendungen in Docker kommen über den Agenten dazu. Ein
  Windows Server kann sich stattdessen selbst sichern: unter „Erweitert“ **Über Windows sichern**
  („Windows Server“, unten) — ein Weg je Maschine, nie beide. Antwortet im Gast kein Gastagent (QEMU
  Guest Agent, bei Hyper-V die Integrationsdienste), steht das im Schritt **Prüfen**: die Sicherung
  ist dann wie nach einem Stromausfall.
- **Die Maschine, auf der maxsedo läuft:** dazu **maxsedo selbst** — Konten, Maschinen, Speicherorte
  und Einstellungen. Es wird an jedem Speicherort mitgesichert, den ein Schutz benutzt, und ist immer
  verschlüsselt.

Je Weg führt maxsedo einen Plan; sie stehen unter **Erweitert** mit der Marke „Schutz“ und ändern
sich mit dem Schutz. **Schutz entfernen** beendet die Sicherungen der Maschine; ihre Sicherungen
bleiben am Speicherort, bis Sie sie unter **Wiederherstellen** löschen.

**Anwendungen (Docker).** Eine Anwendung ist ein Compose-Projekt mit allen seinen Containern oder ein
einzelner Container. Gesichert wird sie als Ganzes: Daten, Einstellungen und — wo sie eine Datenbank
trägt (Postgres, MySQL/MariaDB, MongoDB, Redis, SQLite) — zusätzlich deren Export. Selbst gebaute
Images gehen mit; alle anderen holt die Wiederherstellung aus ihrer Registry. Fragen stellt maxsedo
dazu keine: eine Anwendung läuft während der Sicherung weiter, wo ein Schnappschuss des Dateisystems
(LVM, ZFS, btrfs) oder der Export ihrer Datenbank die Daten einheitlich macht; sonst hält maxsedo sie
für die Dauer des Lesens ihrer eigenen Daten kurz an und sagt es im Schritt **Prüfen** vorher, mit
dem Grund und der geschätzten Dauer. Beendet wird nie von selbst. Anders je Anwendung lässt es sich im
Schritt **Wann** unter **Erweitert** festlegen (braucht Agent 11.1).

### Wiederherstellen
**Wiederherstellen …** an einer geschützten Maschine — im Reiter **Backup** der Maschine oder oben in
**Backup → Wiederherstellen** — fragt zuerst **Was ist passiert?** und führt dann durch Zeitpunkt und
Weg. Was der Schutz einer Maschine nicht hergibt, ist gesperrt und sagt, warum.

| Was ist passiert? | So geht es |
|---|---|
| **Einzelne Dateien zurückholen** | die Sicherung durchsuchen, auswählen und in einen neuen Ordner oder an den alten Platz holen; die Daten einer Anwendung oder der Export einer Datenbank; unter Windows und bei einer VM ohne Agent wird ein Laufwerk der Sicherung nur lesend eingehängt |
| **Auf einen früheren Stand zurücksetzen** | alle Dateien genau auf den Stand der Sicherung — Geändertes wird überschrieben, und was seither hinzukam, wird gelöscht; eine Vorschau nennt vorher, was —, danach die Anwendungen; eine VM ohne Agent: Platten und Einstellungen werden überschrieben, die VM ist dafür ausgeschaltet |
| **Auf neuer Hardware oder als neue VM** | Linux: das Rettungsmedium herunterladen, das leere Gerät davon starten, den Rettungscode eingeben; Windows Server: maxsedo holt das Abbild und stellt es im Netz bereit, die Wiederherstellung von Windows liest es dort; eine VM: als neue VM auf einem Hypervisor |
| **Als zweites System mit gleichem Stand** | derselbe Weg mit **Als Kopie**: das zweite System bekommt einen eigenen Namen und eigene Kennungen und meldet sich in maxsedo als eigene Maschine an |

Der Zeitpunkt ist eine Sicherung des Schutzes, die jüngste ist vorgewählt. Besteht ein Fall aus
mehreren Schritten, gehören sie zusammen und laufen nacheinander. Wird etwas überschrieben, verlangt
der letzte Schritt den eingetippten Namen von Maschine, Anwendung oder VM. Auf welcher Maschine ein Weg
läuft, wählt maxsedo selbst; nur wo mehrere in Frage kommen — etwa mehrere Hypervisoren für eine neue
VM —, steht **Ausführen auf** zur Wahl.

**Mehrere Anwendungen** kommen in einem Lauf zurück (ab Agent 11.1): nacheinander, jede steht nur für
ihre eigenen Daten. Scheitert eine, folgen die übrigen, und der Lauf nennt am Ende, was fehlt.
Lief eine Datenbank während der Sicherung weiter, gehört ihr Export zu dieser Sicherung: das Zurückholen
wartet, bis die Datenbank wieder Verbindungen annimmt (höchstens drei Minuten), und spielt ihn ein.
Gelingt das nicht, nennt der Lauf den Weg von Hand.

**Als Kopie** (ab Agent 11.1) — damit zwei Maschinen nicht mit demselben Namen, denselben Schlüsseln
und demselben Agenten im Netz stehen:
- **Eine VM unter Linux (libvirt):** die Kopie entsteht ausgeschaltet als neue VM mit neuen
  MAC-Adressen. Bei einem Linux-Gast setzt maxsedo in ihren Platten einen eigenen Namen (auch in
  `/etc/hosts`), leert die `machine-id`, legt neue SSH-Schlüssel des Rechners an, trägt die neuen
  MAC-Adressen in die Netzkonfiguration ein und gibt ihrem Agenten eine eigene Kennung und ein eigenes
  Token (sieben Tage gültig bis zum ersten Start): sie erscheint in maxsedo als eigene Maschine. Das
  geschieht in einer eigenen kleinen VM ohne Netz (libguestfs, Reiter **Software** des Hypervisors);
  der Hypervisor selbst hängt den Gast nie ein. Eine feste IP-Adresse des Originals trägt auch die
  Kopie — ändern Sie sie vor dem Start an der Konsole.
- **Gelingt das nicht** — ein Windows-Gast, ein Gast ohne lesbares Linux, libguestfs fehlt —,
  entsteht die Kopie **mit getrennten Netzkarten**, und der Lauf nennt den Grund und die Schritte:
  Name, Adresse und Agent an der Konsole ändern, dann die Karten verbinden. Unter **Hyper-V** entsteht
  eine Kopie immer so; ein Windows-Gast bekommt seine eigene Identität mit `sysprep` im Gast.
- **Ein Gerät vom Rettungsmedium (Linux):** der Rettungscode wird mit einem Namen für die Kopie
  ausgestellt. Das Rettungsmedium setzt Namen, Kennungen, SSH-Schlüssel und den Agenten wie oben, bevor
  das zweite Gerät das erste Mal startet. Das geht mit Sicherungen ab Agent 11.1.
- **Ein Windows Server aus dem Abbild:** das zweite Gerät ist danach das Original noch einmal. Starten
  Sie es nie neben dem Original im selben Netz, bevor Name und Adresse geändert sind.

Unter dem Einstieg steht **Alle Sicherungen**: je Maschine und Speicherort jede einzelne Sicherung
(„Alle Sicherungen“, unten) — für eine Maschine ohne Schutz, für eigene Pläne und zum Suchen und
Vergleichen.

### Speicherorte
Ein Speicherort ist der Speicher, auf dem Sicherungen liegen — außerhalb der gesicherten Maschine. Er
wird einmal angelegt (**Backup → Speicherorte**) und gilt für alle Maschinen; jede Maschine bekommt
dort ihren eigenen Bereich: einen Ordner mit ihrer Kennung (technisch ein restic-Repository).

| Speicher | Wofür |
|---|---|
| SMB | eine Freigabe von Windows, Samba oder einem NAS (Synology, QNAP) mit eigenem Benutzer, ohne sie an der Maschine einzuhängen; für Linux- und Windows-Maschinen gleich |
| SFTP | ein anderer Linux-Server, ein NAS, eine Storage Box |
| restic-REST-Server | ein [restic-REST-Server](https://github.com/restic/rest-server), auch mit eigener CA; auf Wunsch nur anhängend |
| Datenträger | eine USB-Platte, eine zweite Platte oder ein eingehängtes Netzlaufwerk (NFS, SMB) an der Maschine |
| Amazon (AWS) S3 | ein Bucket bei Amazon Web Services |
| Google Drive | ein Ordner im eigenen Drive oder in einer geteilten Ablage |
| Backblaze B2 | ein Bucket bei Backblaze (Auswahl von Bucket und Ordner ab Agent 10.8) |
| OneDrive | ein Ordner im persönlichen OneDrive, im OneDrive einer Organisation oder in einer SharePoint-Bibliothek (ab 10.9 wieder) |

**Speicherort anlegen** bietet diese acht an. WebDAV, S3 an einem eigenen Endpunkt (MinIO, Wasabi und
andere) und die freie restic-Adresse (Azure Blob, Google Cloud Storage, Swift) legt es seit 10.8
nicht mehr an; ein Speicherort, den es so schon gibt, sichert weiter und lässt sich bearbeiten.

**Speicherort anlegen** führt in fünf Schritten (ab 10.6), für jeden Speicher gleich:

1. **Speicher:** den Speicher als Karte wählen und dem Speicherort einen Namen geben.
2. **Verbinden:** Adresse und Zugang eingeben und **Verbinden** wählen. Eine Maschine prüft, ob der
   Speicher antwortet und den Zugang annimmt — erst danach geht es weiter. Welche Maschine das ist,
   wählt maxsedo selbst (im Reiter einer Maschine diese, sonst die Maschine, auf der maxsedo läuft);
   scheitert die Verbindung, lässt sich von einer anderen Maschine aus verbinden oder ohne Prüfung
   fortfahren. Die Verbindung zu prüfen braucht eine Maschine mit Agent 10.4 oder neuer.
3. **Ordner:** den Ordner am verbundenen Speicher auswählen statt eintippen — bei Amazon S3 und
   Backblaze B2 zuerst die Buckets, bei SMB die Freigaben, bei SFTP die Ordner; ein neuer
   Unterordner lässt sich dabei gleich benennen. Gelesen werden nur Namen von Ordnern, am Speicher
   ändert sich nichts. Bei „Datenträger“ zeigt die Auswahl die Ordner der Maschine. Ein REST-Server
   nennt seinen Ort in der Adresse und hat diesen Schritt nicht.
4. **Verschlüsselung:** ein Schalter, in der Vorgabe an (ab 11.1): maxsedo verschlüsselt die
   Sicherungen mit einem eigenen Schlüssel, ein Passwort brauchen Sie dafür nicht („Verschlüsselung
   und Schlüsseldatei“, unten). Unter **Erweitert** stehen ein eigenes Passwort statt des Schlüssels
   von maxsedo, „Alte Sicherungen entfernen“ und die Bandbreite; jede hat eine Vorgabe, die für die
   meisten Speicher passt.
5. **Prüfen:** die Zusammenfassung, dann **Anlegen**. Danach prüft eine Maschine den Speicherort, und
   **Maschinen schützen** führt gleich weiter.

Speicherorte stehen auf der Seite **Backup** und im Reiter **Backup** jeder angebundenen Maschine; sie
gelten für alle Maschinen.

Was am Speicher einzurichten ist — Platzhalter in spitzen Klammern ersetzen Sie:

| Speicher | Als | Am Speicher einzurichten |
|---|---|---|
| Hetzner Storage Box — SFTP (empfohlen) | SFTP, Port 23 | im Robot „SSH-Support" einschalten. Ein Unterkonto: Rechner und Benutzer `<uXXXXX>-sub<N>`, es sieht nur seinen Ordner |
| Hetzner Storage Box — SMB | SMB, Port 445 | im Robot „Samba/CIFS-Unterstützung" einschalten; die Freigabe heißt `backup`, bei einem Unterkonto `<uXXXXX>-sub<N>` |
| Synology (DSM 7.2) — SMB | SMB | Dateidienste → SMB, höchstes Protokoll SMB3; ein eigener Benutzer, der nur in diesen gemeinsamen Ordner schreibt |
| QNAP (QTS) — SFTP | SFTP, Port wie am NAS eingestellt | SFTP am NAS einschalten und dem Benutzer erlauben. Der Ordner liegt unter `/share/<Freigabe>`. Das NAS nimmt keinen Schlüssel von maxsedo an (die SFTP-Sitzung beginnt nicht im Heimatordner des Benutzers): maxsedo meldet sich mit Benutzer und Passwort an (ab 10.7) |
| Synology (DSM 7.2) — SFTP | SFTP, Port 22 | Dateidienste → FTP → SFTP; der Benutzer braucht Schreibrecht und den „Benutzer-Home-Dienst" (für `~/.ssh/authorized_keys`); der Pfad beginnt mit dem gemeinsamen Ordner |
| Synology (DSM 7.2) — restic-REST-Server | REST | im Container Manager `restic/rest-server` mit `--append-only` starten, dann unter „Erweitert“ bei „Alte Sicherungen entfernen“ die Wahl „Nie — der Speicher lässt kein Löschen zu“ — der stärkste Schutz gegen eine übernommene Maschine |

Die Angaben zu Hetzner Storage Box und Synology folgen den Anleitungen der Anbieter und sind am
echten Dienst noch nicht gemessen. An einem QNAP ist über SFTP die Anmeldung und die Lage der
Ordner gemessen, eine Sicherung dorthin noch nicht.

- **Nie auf dem System selbst.** Ein Speicherort auf dem Datenträger, auf dem das System der Maschine liegt
  (auch eine zweite Partition, ein LVM-Volume oder eine Abbild-Datei darauf), im Arbeitsspeicher,
  auf der Maschine selbst über das Netz oder auf dem Rechner, auf dem maxsedo läuft, nimmt maxsedo
  nicht an — das gilt auch für den Rechner eines SMB-Speicherorts. Lässt sich nicht
  feststellen, worauf ein Pfad liegt, gilt er nicht als Speicherort.
- **Nie auf dem Datenträger einer Quelle.** Liegt ein eingehängter Speicherort auf derselben Platte wie
  etwas, das der Lauf sichert (etwa `/mnt/backup` auf `sdb2` und `/data` auf `sdb1`), scheitert der
  Lauf mit diesem Grund — fiele die Platte aus, wären Daten und Sicherung weg. Bei der ganzen Maschine
  zählt das Dateisystem des Speicherorts selbst nicht: es wird ohne den Speicherort mitgesichert.
- **Amazon (AWS) S3:** die Region aus der Liste, dazu Zugriffsschlüssel (Access Key) und geheimer
  Zugriffsschlüssel (Secret Access Key) eines IAM-Benutzers. Der Bereich im Bucket legt maxsedo
  beim ersten Lauf an. Fehlt der Bucket, antwortet der Speicherort nicht in der Frist, und die Probe sagt
  es. Einmal in der [AWS-Konsole](https://console.aws.amazon.com) einzurichten (der Dialog zeigt
  dieselben Schritte):
  1. Unter [„S3“](https://console.aws.amazon.com/s3/) einen Bucket erstellen (Allzweck). Der
     öffentliche Zugriff bleibt gesperrt; die Region des Buckets wählen Sie danach in maxsedo.
  2. Unter [„IAM“](https://console.aws.amazon.com/iam/) → „Richtlinien“ eine Richtlinie erstellen,
     die nur diesen Bucket freigibt — `MEIN-BUCKET` an beiden Stellen durch seinen Namen ersetzen:

     ```json
     {
       "Version": "2012-10-17",
       "Statement": [
         { "Effect": "Allow", "Action": "s3:ListAllMyBuckets", "Resource": "*" },
         { "Effect": "Allow",
           "Action": ["s3:ListBucket", "s3:GetBucketLocation", "s3:GetBucketObjectLockConfiguration"],
           "Resource": "arn:aws:s3:::MEIN-BUCKET" },
         { "Effect": "Allow",
           "Action": ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"],
           "Resource": "arn:aws:s3:::MEIN-BUCKET/*" }
       ]
     }
     ```
  3. Unter „Benutzer“ einen Benutzer erstellen, ohne Zugang zur Konsole, und ihm diese Richtlinie
     direkt anfügen.
  4. Am Benutzer unter „Sicherheitsanmeldeinformationen“ einen Zugriffsschlüssel erstellen,
     Anwendungsfall „Andere“.
  5. Zugriffsschlüssel und geheimen Zugriffsschlüssel in maxsedo eintragen. Den geheimen zeigt AWS
     nur dieses eine Mal.

  Die Rechte an Bucket und Objekten sind die aus der Anleitung von restic. `s3:ListAllMyBuckets`
  braucht „Verbinden“ für die Auswahl des Buckets, `s3:GetBucketObjectLockConfiguration` die Probe,
  die die Objektsperre liest. Mit einem Benutzer, der genau diese Richtlinie trägt, ist an AWS
  nicht gemessen; gemessen ist ein Zugriffsschlüssel mit weiter gefassten Rechten.
- **Backblaze B2:** Schlüssel-ID (keyID) und Anwendungsschlüssel (applicationKey); auch der
  Master-Schlüssel des Kontos geht. Einmal bei Backblaze einzurichten (der Dialog zeigt dieselben
  Schritte; die Bezeichner sind die der Oberfläche von Backblaze):
  1. Unter [„Buckets“](https://secure.backblaze.com/b2_buckets.htm) mit „Create a Bucket“ einen
     Bucket anlegen, Einstellung „Private“.
  2. Unter [„Application Keys“](https://secure.backblaze.com/app_keys.htm) „Add a New Application
     Key“ wählen.
  3. Als Zugriff diesen Bucket (oder „All“) und „Read and Write“ wählen, die übrigen Felder leer
     lassen, dann „Create New Key“.
  4. „keyID“ und „applicationKey“ in maxsedo eintragen. Den applicationKey zeigt Backblaze nur
     dieses eine Mal.

  Ein Schlüssel, der nur für einen Bucket gilt, zeigt in der Auswahl nur diesen.
- **S3 mit Object Lock:** die Probe (**Prüfen** am Speicherort) liest die Sperre des Buckets und urteilt
  gegen „Alte Sicherungen entfernen“:
  - rot: Sperrfrist gewählt, aber der Bucket sperrt nicht (Object Lock lässt sich nur beim Anlegen
    des Buckets einschalten); Object Lock an, aber ohne Standard-Aufbewahrung; die Frist des Buckets
    ist kürzer als die des Speicherorts;
  - Hinweis: die Frist des Buckets ist länger; der Bucket sperrt, aber maxsedo soll aufbewahren
    (dann „nach Ablauf einer Sperrfrist“ wählen); Modus GOVERNANCE — wer `s3:BypassGovernanceRetention`
    hat, löscht trotzdem; COMPLIANCE ist der Modus dafür.
  - Zum Lesen der Sperre braucht der Zugang `s3:GetBucketObjectLockConfiguration`.
- **SFTP:** Server, Port, Benutzer und einmal dessen Passwort — wie beim Anbinden einer Maschine.
  **Verbinden** zeigt zuerst den Fingerabdruck des Servers; stimmt er mit der Anzeige am Server
  überein (`ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`), bestätigen Sie ihn. Erst danach
  meldet sich maxsedo einmal mit dem Passwort an und trägt den eigenen Schlüssel dieses Speicherorts in
  `~/.ssh/authorized_keys` des Benutzers ein — angehängt, vorhandene Zeilen bleiben. Das Passwort
  wird nicht gespeichert und geht an keine Maschine; künftig melden sich die Maschinen mit dem Schlüssel
  an. Diese eine Anmeldung kommt vom Rechner, auf dem maxsedo läuft.
  - **Mit Benutzer und Passwort (ab 10.7):** Lässt sich der Schlüssel nicht hinterlegen — etwa an
    einem QNAP, dessen SFTP-Sitzung nicht im Heimatordner des Benutzers beginnt, oder weil der
    Rechner von maxsedo den Server nicht selbst erreicht —, richtet der Dialog einen neuen Speicherort von
    sich aus mit Benutzer und Passwort ein und sagt es. Das Passwort wird dann verschlüsselt am Speicherort
    gespeichert und geht für jede Sicherung an die Maschine, die sichert; die Maschinen brauchen dafür
    Agent 10.7. Der Fingerabdruck des Servers wird bei jeder Verbindung geprüft, wie mit Schlüssel.
    Ändern Sie später Server, Port oder Benutzer oder bestätigen Sie einen neuen Fingerabdruck,
    geben Sie das Passwort neu ein.
  - Ein bestehender Speicherort mit Schlüssel wechselt nie von selbst: scheitert dort das Hinterlegen,
    zeigt der Dialog die Zeile, und „Dauerhaft mit Benutzer und Passwort anmelden“ ist Ihre Wahl.
    Der Schlüssel des Speicherorts entfällt damit; zurück zum Schlüssel führt ein neuer Speicherort.
  - **Schlüssel von Hand:** Wer kein Passwort eingeben oder speichern will („Ohne Passwort
    einrichten“, „Stattdessen einen Schlüssel von Hand eintragen“), bekommt die Zeile von maxsedo
    und trägt sie selbst in `~/.ssh/authorized_keys` des Benutzers ein.
  - Hat maxsedo seine Zeile eingetragen, der Server nimmt sie aber nicht an (Chroot: sie liegt dann
    nicht dort, wo der Server sie liest), meldet sich ein neuer Speicherort ebenfalls mit Benutzer und
    Passwort an. Den dabei angelegten Ordner `.ssh` im Datenbereich können Sie entfernen.
  - Die Zeile endet auf `maxsedo-backup` und eine Kennung. Sie bleibt am Server, auch wenn Sie den
    Dialog abbrechen oder der Speicherort später löschen; entfernen Sie sie dort von Hand.
  - Mit Link-Local-Adressen und dem System, auf dem maxsedo läuft, verbindet sich maxsedo nicht
    selbst.
- **SMB:** Rechner, Port (Vorgabe 445), Freigabe, Ordner darin, Benutzer, Passwort und auf Wahl die
  Domäne. Eine Verwaltungsfreigabe (Name endet auf `$`) nimmt maxsedo nicht an.
- **Google Drive:** ein Ordner (Pflicht) und der Zugriff: nur auf Dateien, die maxsedo angelegt hat
  (Vorgabe), oder auf das ganze Drive — eine geteilte Ablage braucht das ganze Drive. Gelöschte
  Dateien gehen nicht in den Papierkorb, sonst hielte er den Platz.
- **Anmeldung bei Google** mit einer eigenen App. Google verlangt dafür ein Projekt in der
  [Google Cloud Console](https://console.cloud.google.com), einmal einzurichten (der Dialog zeigt
  dieselben Schritte mit denselben Links):
  1. [Ein Projekt anlegen](https://console.cloud.google.com/projectcreate); der Name ist frei
     wählbar.
  2. In diesem Projekt die
     [Google Drive API](https://console.cloud.google.com/flows/enableapi?apiid=drive.googleapis.com)
     aktivieren.
  3. Die [Google Auth Platform](https://console.cloud.google.com/auth/branding) öffnen und die App
     einrichten: App-Name und E-Mail-Adressen sind frei wählbar (ohne Logo), als Zielgruppe
     „Extern“.
  4. Unter [„Datenzugriff“](https://console.cloud.google.com/auth/scopes) nur den Bereich
     `.../auth/drive.file` hinzufügen und speichern. Google führt ihn als nicht vertraulich: eine
     App nur mit solchen Bereichen muss Google nicht überprüfen. Jeder vertrauliche oder
     eingeschränkte Bereich daneben verlangt Googles Überprüfung der App.
  5. Unter [„Zielgruppe“](https://console.cloud.google.com/auth/audience) die App veröffentlichen,
     bis der Veröffentlichungsstatus „In Produktion“ lautet. Im Status „Test“ endet jede Anmeldung
     nach sieben Tagen, und die Sicherung bleibt dann stehen, bis sich jemand neu anmeldet.
  6. Unter [„Clients“](https://console.cloud.google.com/auth/clients) einen Client vom Typ
     „Desktop-App“ anlegen. Google zeigt danach Client-ID und Client-Geheimnis: beide gehören in
     den Dialog von maxsedo. Das Geheimnis zeigt Google nur beim Anlegen vollständig.

  Danach im Dialog „Bei Google anmelden“: nach der Anmeldung springt der Browser auf
  `http://127.0.0.1:53682/` und zeigt einen Fehler — das ist richtig: die ganze Adresse aus der
  Leiste in das Feld einfügen. Die Anmeldung gilt 15 Minuten.
  - **Das ganze Drive** (auch für eine geteilte Ablage) braucht statt `drive.file` den Bereich
    `.../auth/drive`. Google führt ihn als eingeschränkt: nach Googles Regeln verlangt er eine
    Überprüfung der App, oder die Anmeldung zeigt eine Warnung (mit einer veröffentlichten App nicht
    gemessen). Wer das ganze Drive nicht braucht, bleibt bei der Vorgabe.
  - Unter `drive.file` hängt der Zugriff an der App, die die Dateien angelegt hat (so beschreibt es
    rclone): ein Speicherort bleibt bei der App, mit der er angelegt wurde.
  - Der Hub prüft das Konto und nennt es; das Token zeigt die Oberfläche nie wieder. Erneuert eine
    Maschine das Token, nimmt der Hub es nur für dasselbe Konto zurück.
- **OneDrive:** ein Ordner (Pflicht), die Cloud (weltweit, US Government, China) und nach der
  Anmeldung das Laufwerk: das eigene oder eine SharePoint-Bibliothek, die das Konto sieht.
- **Anmeldung bei Microsoft** mit einer eigenen App; sie verlangt ein Azure-Konto. Einmal im
  [Microsoft-Entra-Admin-Center](https://entra.microsoft.com) einzurichten (der Dialog zeigt
  dieselben Schritte):
  1. Unter „App-Registrierungen“ eine App registrieren, Kontotypen „Konten in allen
     Organisationsverzeichnissen und persönliche Microsoft-Konten“.
  2. Als Umleitungs-URI `http://localhost:53682/` eintragen, Plattform „Mobile und Desktop“.
  3. Unter „API-Berechtigungen“ für Microsoft Graph die delegierten Berechtigungen `Files.Read`,
     `Files.ReadWrite`, `Files.Read.All`, `Files.ReadWrite.All`, `Sites.Read.All` und
     `offline_access` hinzufügen.
  4. Von der Seite „Übersicht“ die „Anwendungs-ID (Client)“ in maxsedo eintragen. Ein Geheimnis
     braucht die App nicht, und maxsedo fragt keines. Die „Geheime ID“ und der „Wert“ eines
     Geheimnisses sind keine Anwendungs-ID; maxsedo erkennt die Verwechslung an der Form und sagt
     es.

  Danach „Bei Microsoft anmelden“: der Browser springt auf `http://localhost:53682/` und zeigt
  einen Fehler — die ganze Adresse aus der Leiste in das Feld einfügen.
  - Gemessen am 19.12.2026 mit einer eigenen App: die Anmeldung und eine Sicherung in das OneDrive
    einer Organisation. Nicht gemessen: ein persönliches Konto, das Zurückholen und eine Sicherung
    später als eine Stunde nach der Anmeldung (dann erneuert die Maschine das Token).
- **Bandbreite** (am Speicherort, ab Agent 9.6): höchstens hoch- und herunterladen, in Mbit/s; leer heißt
  ohne Grenze. Ein älterer Agent lässt die Grenze aus.
- **Datenträger:** maxsedo hängt nichts ein und legt den Ordner nicht an. Ist der
  Datenträger nicht eingehängt, scheitert der Lauf mit diesem Grund, statt auf die Systemplatte zu
  schreiben.
- **Je Maschine ein eigenes Passwort:** für jede Maschine leitet maxsedo das Passwort ihres Bereichs
  ab. Eine Maschine bekommt nur dieses; die Sicherung einer anderen Maschine kann sie damit nicht lesen.
- **Was das nicht verhindert:** den Zugang zum Speicher (SFTP-Schlüssel oder -Passwort, S3-Kennung, SMB-Benutzer,
  Anmeldung bei Google) benutzen alle Maschinen eines Speicherorts. Wer eine Maschine übernimmt,
  kann damit löschen, was dieser Zugang löschen darf — auch die Sicherungen anderer Maschinen. Dagegen
  hilft nur der Speicher: ein REST-Server mit `--append-only`, Object Lock bei S3, File Lock bei
  B2, ein WORM-Ordner oder Snapshots des NAS, oder je Maschine ein eigener Speicherort mit eigenem Zugang.
- **Alte Sicherungen entfernen** (unter „Erweitert“) sagt maxsedo, was der Speicher zulässt:
  - **maxsedo, nach der Aufbewahrung des Plans** (Vorgabe): die Aufbewahrung der Pläne löscht
    alte Sicherungen am Speicherort.
  - **Nie — der Speicher lässt kein Löschen zu:** für einen Speicher, der nichts löschen lässt (REST-Server
    mit `--append-only`, ein WORM-Ordner des NAS, ein Zugang nur zum Schreiben). maxsedo löscht
    dort nie etwas; die Aufbewahrung macht der Speicher oder sein Verwalter. **Löschen**,
    **Festhalten** und **Schlüssel erneuern** sind aus.
  - **maxsedo, nach Ablauf einer Sperrfrist am Speicher** (1 bis 3650 Tage): der Speicher hält jede Datei
    n Tage und merkt ein Löschen darin nur vor (S3 Object Lock, B2 File Lock). maxsedo löscht nur
    Sicherungen, die älter sind als die Frist und ein Tag dazu (der Speicher sperrt ab dem Hochladen,
    nicht ab dem Beginn einer Sicherung); den Platz alter Versionen gibt eine Regel des Speichers frei.
    Ein Speicher, der das Löschen ablehnt, nimmt nur an — `restic prune` ersetzt auch frische
    Index-Dateien. **Schlüssel erneuern** ist aus: den alten Schlüssel ließe der Speicher nicht
    löschen.

### Verschlüsselung und Schlüsseldatei
Verschlüsselung ist ein Schalter am Speicherort (ab 11.1), in der Vorgabe an:
- **An:** maxsedo verschlüsselt die Sicherungen mit einem eigenen Schlüssel. Niemand, der nur den
  Speicher liest, liest die Sicherungen. Ein Passwort geben Sie dafür nicht ein.
- **Die Schlüsseldatei** (Administrator, **Backup → Speicherorte**, mit dem Passwort des Kontos
  bestätigt): eine Textdatei `maxsedo-schluesseldatei-<JJJJ-MM-TT>.txt`. Geht maxsedo verloren,
  öffnet nur sie die Sicherungen — laden Sie sie **einmal** und bewahren Sie sie offline auf, nie
  neben den Sicherungen. Sie gilt für jeden Speicherort, auch für später angelegte; bis sie geladen
  ist, erinnert die Seite daran. Mit ihr kommt auch maxsedo selbst zurück (Abschnitt 6).
- **Aus:** wer Zugriff auf den Speicher hat, liest die Sicherungen; die Liste der Speicherorte sagt es
  je Speicherort. **maxsedo selbst** ist auch dort verschlüsselt. Einschalten lässt es sich jederzeit:
  die Maschinen stellen ihre Bereiche dann auf den Schlüssel um. Ausschalten geht nur, solange dort
  keine Sicherungen liegen.
- **Mit einem eigenen Passwort** (unter „Erweitert“) — für Sicherungen, die auch andere Werkzeuge mit
  einem bekannten Passwort öffnen sollen. maxsedo speichert es verschlüsselt und zeigt es nie wieder
  an; ohne es ist keine Sicherung lesbar, auch nicht durch maxsedo, und die Schlüsseldatei öffnet
  diese Sicherungen nicht. Bewahren Sie es außerhalb dieses Systems auf. Ein Speicherort aus einer
  Version vor 11.1 mit Passwort behält es.
- **Schlüssel erneuern** (Administrator, an den Sicherungen einer Maschine unter „⋯“): der Bereich
  bekommt ein neues Passwort. Der Agent fügt es hinzu und liest damit nach; erst dann gilt es, und
  erst danach entfernt er das alte. An einem Speicherort mit dem Schlüssel von maxsedo öffnet die
  Schlüsseldatei den Bereich weiterhin. Nur bei „Alte Sicherungen entfernen“ = maxsedo und ohne
  laufende Sicherung.
- **Zugang ohne maxsedo** (bis 11.0 „Notfall-Kit“; Administrator, **Backup → Speicherorte**): ein
  Dokument `maxsedo-notfall-kit-<JJJJ-MM-TT>.txt` für den Fall, dass es maxsedo nicht mehr gibt — je
  Speicherort Ort, Zugang und Passwort, je Bereich sein Passwort und die Befehle für restic; in einem
  zweiten, getrennt aufzubewahrenden Teil der Schlüssel der Zugangsdaten des Hubs. Wer es hat, liest
  jede Sicherung: ausdrucken oder offline ablegen. Um maxsedo selbst zurückzubringen, genügt die
  Schlüsseldatei.
- **Vorhandene Sicherungen einbinden** (Administrator, am Speicherort unter „⋯“): Sicherungen, die an
  einem Speicherort liegen, maxsedo aber unbekannt sind — etwa die einer Maschine aus einer früheren
  Installation. Anzugeben sind der Name des Ordners am Speicherort (die Kennung der alten Maschine; er
  steht in „Zugang ohne maxsedo“) und, wenn es nicht das des Speicherorts ist, das Passwort dieser
  Sicherungen. Eine Maschine öffnet den Bereich nur lesend und legt keinen fehlenden an. Danach
  stehen die Sicherungen unter **Wiederherstellen**.

### Eigene Pläne (Erweitert)
Wer eine Maschine schützt, braucht diesen Abschnitt nicht: die Pläne dafür führt maxsedo selbst. Ein
eigener Plan (**Backup → Erweitert → Plan anlegen**) ist für alles, was davon abweicht — ein
einzelner Umfang mit eigenem Zeitplan, eigener Aufbewahrung, Befehlen vor und nach dem Lauf oder
einem Totmann-Ping. Eine Maschine nur mit eigenen Plänen gilt nicht als geschützt; die Liste der
Maschinen nennt sie „einzelne Pläne“.

Ein Plan sagt, was auf welcher Maschine wohin gesichert wird, wann, und wie lange die Sicherungen bleiben.
Die Sicherungen eines Plans stehen unter **Wiederherstellen → Alle Sicherungen**.

**Welcher Plan wofür** (ab 10.13 mit diesen Namen):

| Was nach einem Ausfall wieder da sein soll | Umfang des Plans | Nicht enthalten |
|---|---|---|
| Eine Anwendung in Docker mit ihren Daten und Datenbanken | **Docker-Anwendungen** | Betriebssystem, Dateien außerhalb der Container |
| Eine virtuelle Maschine | **Virtuelle Maschinen** (Plan am Hypervisor, auf dem sie läuft) | der Hypervisor selbst; VMs, die nicht gewählt sind |
| Einzelne Ordner, etwa eine Freigabe | **Ausgewählte Ordner** | alles andere |
| Irgendeine Datei der Maschine | **Alle Dateien der Maschine** | Partitionen und Startbereich: Mit diesen Dateien allein startet keine Maschine |
| Die startfähige Maschine auf leerer Hardware | **Ganze Maschine (Systemabbild)** | Platten von VMs; unter Windows Laufwerke, die Windows nicht zum Starten braucht (etwa `D:`); unter Linux Datenträger unter `/mnt` und `/media` |
| maxsedo mit Maschinen, Speicherorten und Konten | **maxsedo selbst** (läuft seit 11.1 von selbst mit, sobald eine Maschine geschützt ist) | die Schlüsseldatei |

Ein Plan sichert genau eine dieser Arten; für eine Maschine lassen sich mehrere Pläne anlegen. Für eine
physische Maschine mit Docker sind das zum Beispiel „Docker-Anwendungen“ jede Nacht und „Ganze Maschine
(Systemabbild)“ jede Woche.

**Plan anlegen** führt in sechs Schritten (ab 10.13):

1. **Umfang:** die Maschine und die Art der Sicherung. Vorgewählt ist nichts. maxsedo kennzeichnet eine
   Art als **Empfohlen** und nennt den Grund, etwa Container, die in keinem Zeitplan sind. Unter der
   Wahl steht, was enthalten ist, was nicht, und wie es zurückkommt.
2. **Auswahl:** die Projekte, VMs oder Ordner, dazu **Ausnahmen** und die Schätzung der Größe. Bei
   Docker-Anwendungen nennt maxsedo die Datenbanken, die es in Ihrer Auswahl erkennt.
3. **Speicherort:** einer der Speicherorte, oder von hier aus einen neuen anlegen; auf Wahl eine zweite Kopie an
   einem anderen Speicherort.
4. **Zeitplan:** wann gesichert wird, und was währenddessen geschieht: Die Maschine läuft weiter;
   Container laufen weiter, werden kurz angehalten oder beendet und neu gestartet, wie Sie es
   wählen (unten, „Wie gelesen wird“).
5. **Aufbewahrung:** wie lange Sicherungen bleiben — **Standard** (7 Tage, 4 Wochen, 12 Monate), **Kurz**
   (7 Tage, 4 Wochen), **Lang** (14 Tage, 8 Wochen, 24 Monate, 5 Jahre), **Alles behalten** oder
   **Eigene** Stufen. Unter **Erweitert**: Prüfung der Sicherungen, Probe-Wiederherstellung,
   Wartungsfenster, Befehle vor und nach dem Lauf, Totmann-Ping.
6. **Prüfen:** der Name (ein Vorschlag aus Maschine und Umfang), die Zusammenfassung mit dem, was nicht
   enthalten ist, und was auf dieser Maschine danach weiterhin ohne Zeitplan ist; auf Wahl „Nach dem
   Anlegen sofort sichern“.

Begriffe, die leicht zu verwechseln sind:
- **Projekt:** eine Anwendung mit allem, was zu ihr gehört, etwa ein Webshop mit seiner Datenbank
  (eine Compose-Datei, ein oder mehrere Container). Ist das Projekt gewählt, sind alle seine
  Container dabei, auch später hinzugefügte.
- **Export einer Datenbank (Dump):** Die Datenbank schreibt ihren Inhalt selbst in eine Datei. Eine
  laufende Datenbank ändert ihre Dateien ständig; eine einfache Kopie davon kann unbrauchbar sein,
  der Export nicht.
- **Schnappschuss des Dateisystems:** ein Hilfsmittel während eines Laufs, damit alle Dateien vom
  selben Zeitpunkt stammen. Er wird danach entfernt und ist keine Sicherung.
- **Snapshot (libvirt) und Prüfpunkt (Hyper-V) einer VM:** ein Rücksprungpunkt, etwa vor einem
  Update. Er liegt auf demselben Hypervisor wie die VM und geht mit ihm verloren. Er ersetzt keinen Plan.
- **WindowsImageBackup:** der Ordner, in dem Windows Server ein Abbild ablegt. maxsedo überträgt
  ihn bei jeder Sicherung an den Speicherort und entfernt ihn von der Maschine („Windows Server“, unten).

Dazu im Schritt „Auswahl“:
- **Ordnerbaum:** Ordner und Ausschlüsse wählt man im Baum der Maschine (höchstens 2000 Einträge je
  Ordner); `/proc` und `/sys` zeigt er nicht.
- **Größe schätzen:** die Maschine zählt nach den Regeln, mit denen restic liest (Ausschlüsse,
  Cache-Ordner mit `CACHEDIR.TAG`, bei der ganzen Maschine die Grenze des Dateisystems), höchstens 45 s
  und 5 000 000 Einträge, und nennt die zwölf größten Ordner. Gezählt wird vor Deduplizierung und
  Kompression; harte Links einmal. Den Plan „maxsedo selbst“ schätzt er nicht.

Der Umfang:
- **Alle Dateien der Maschine** (bis 10.16 „Alle Dateien des Hosts“, bis 10.12 „Der ganze Host“): die Systemwurzel und jeder Datenträger mit
  Daten. Nie dabei sind `/proc`, `/sys`, `/dev`, `/run` und der Speicherort selbst; die Vorgabe der Ausschlüsse lässt weg, was sich neu
  erzeugen lässt (Wegwerf-Ordner, die Schichten von Docker, Platten virtueller Maschinen) und ist
  änderbar. Docker-Volumes bleiben in der Sicherung. Was ein Container außerhalb seiner Volumes
  geschrieben hat, liegt in den Schichten — das sichert ein Plan für Container.
- **Ausgewählte Ordner:** gewählte Ordner und Dateien, höchstens 50.
- **Docker-Anwendungen:** je Container sein Projektordner, seine Volumes und eingehängten Ordner, seine
  Beschreibung (`docker inspect`) und seine schreibbare Schicht. Nutzt Docker den Image-Store von
  containerd (die Vorgabe ab Docker 29), kennt der Agent diese Schicht nur bei einem laufenden
  Container; für einen gestoppten sagt es eine Zeile des Laufs. Sein Image kommt nach Wahl mit:
  nie, nur wenn es aus keinem Register stammt (selbst gebaut; die Vorgabe) oder immer. Ein Image
  wird dafür als Archiv abgelegt und braucht für die Dauer des Laufs seinen Platz auf der Maschine.
  Ein Volume, das Docker erst mit dem Container einhängt — NFS, SMB (CIFS) oder ein Blockgerät,
  also der Treiber `local` mit Optionen —, hält der Agent ab 10.12.2 selbst fest, solange ein Lauf
  den Container stoppt: sein Inhalt steht in der Sicherung. Steht der Container schon vor dem Lauf, hängt
  ein solches Volume nicht; der Lauf nennt es, lässt es aus und gilt als gescheitert, die
  Aufbewahrung ruht (bis 10.12.1 stand ein leerer Ordner in der Sicherung, und der Lauf galt als gelungen).
  Hängt ein Container Systembäume der Maschine ein (`/`, `/etc`, `/var/log`, `/boot` und ähnliche, wie
  ein Monitor), sind sie nicht seine Daten und bleiben draußen; die Zeile des Laufs nennt sie. Die
  Maschine selbst sichert ein Plan „Alle Dateien der Maschine“. Der Container von maxsedo selbst gehört nie dazu.
- **Ganze Maschine (Systemabbild):** die Maschine samt Aufbau ihrer Platten, für die Rückkehr auf leere oder
  neue Hardware. Unter Linux mit Relax-and-Recover (ReaR): in der Sicherung liegt ein Rettungsmedium, das
  die Platten wie im Original anlegt und die Sicherung über maxsedo zurückholt; dafür stellt der
  Administrator einen Rettungscode aus. Unter Windows über die Windows Server-Sicherung (zurück:
  „Eine Windows-Maschine auf leere oder neue Hardware“). Fehlt
  ReaR oder ist es zu alt, sagt es der Plan-Assistent und richtet es mit **Jetzt einrichten** ein
  (ab 10.15; auf einer Maschine mit UEFI samt `efibootmgr`); dasselbe bietet der Reiter **Software** der
  Maschine. Debian 13 führt die nötige Version 2.9 nur in seiner offiziellen Zusatzquelle
  `trixie-backports`. Fehlt sie an der Maschine, trägt maxsedo sie dabei selbst ein: mit der Adresse, von der
  die Maschine Debian schon bezieht (auch über https oder von einem eigenen Spiegel), sonst mit
  `https://deb.debian.org`. Daraus kommt nur ReaR; alle anderen Pakete bleiben bei ihrer Quelle.
  Vorher prüft maxsedo das an der Maschine: Kämen wegen eigener Prioritäten in apt oder von Hand eingespielter
  Pakete auch andere von dort, trägt es nichts ein und nennt den Grund. Die Quelle steht unter **Software → Quellen und Verlauf** und lässt sich dort wieder entfernen.
- **Virtuelle Maschinen** (ein Hypervisor mit libvirt, ab Agent 9.7): je VM ihre Platten und ihre
  Einstellungen (Definition, bei UEFI die NVRAM). Eine laufende VM läuft weiter, ihre Platten
  werden auf den Beginn der Sicherung fixiert. Antwortet im Gast der QEMU-Gast-Agent, stehen seine
  Dateisysteme dafür einen Augenblick still; ohne ihn und bei einer pausierten VM ist die Sicherung
  wie nach einem Stromausfall — das Dateisystem im Gast spielt beim ersten Start sein Journal ein.
  Eine ausgeschaltete VM wird nur lesend geöffnet; bis ihre Platten gelesen sind, lässt sie sich
  nicht starten. Welcher Fall galt, nennt eine Zeile des Laufs. Der Hypervisor braucht dafür `qemu-img`
  und `qemu-storage-daemon` (Reiter **Software**, „maxsedo auf dieser Maschine“).
- **maxsedo selbst** (Abschnitt 6).

Wie gelesen wird:
- **Während des Lesens** läuft ein Container weiter („Weiterlaufen lassen“), wird angehalten („Kurz
  anhalten“, die Vorgabe) oder gestoppt („Beenden und neu starten“) und danach fortgesetzt. Ein Befehl vor dem Lauf und einer danach laufen auf der Maschine; der danach läuft nach
  jedem Ausgang, `$MAXSEDO_BACKUP_STATUS` nennt ihn (`fertig`, `gescheitert`, `abgebrochen`). Der
  Container von maxsedo selbst läuft immer weiter.
- **Datenbanken zusätzlich exportieren** (Container-Pläne auf Linux, ab Agent 9.6): Postgres, MySQL/MariaDB,
  MongoDB und Redis sichert der Agent im laufenden Betrieb mit ihrem eigenen Werkzeug, bevor er
  Container anhält — je Datenbank ein eigener Export, der sich einspielen lässt:

  | Erkannt am Image | Werkzeug im Container | In der Sicherung |
  |---|---|---|
  | `postgres`, `postgis`, `timescaledb` | `pg_dumpall --clean --if-exists`, Benutzer aus `POSTGRES_USER` (sonst `postgres`) | `<container>-postgres.sql` |
  | `mysql`, `mariadb`, `percona` | `mariadb-dump` bzw. `mysqldump --all-databases --single-transaction`, Passwort aus `MARIADB_ROOT_PASSWORD` bzw. `MYSQL_ROOT_PASSWORD` (auch `…_FILE`) | `<container>-mysql.sql` |
  | `mongo`, `mongodb-community-server` | `mongodump --archive --gzip`, Zugang aus `MONGO_INITDB_ROOT_USERNAME`/`…_PASSWORD` (auch `…_FILE`) | `<container>-mongo.archive.gz` |
  | `redis`, `redis-stack-server`, `valkey`, `keydb` | `redis-cli --rdb -` (bzw. `valkey-cli`, `keydb-cli`), Passwort aus `REDIS_PASSWORD` | `<container>-redis.rdb` |

  Die Zugangsdaten liest das Werkzeug aus der Umgebung des Containers; der Agent sieht sie nicht.
  Ein gestoppter oder pausierter Datenbank-Container bekommt keinen Export, seine Dateien werden
  gesichert; ebenso ein Container mit dem Image einer Datenbank, in dem kein Server läuft (etwa
  ein Client, ab Agent 10.12). Scheitert ein Export, sind die Dateien gesichert und der Lauf heißt
  „gescheitert".
  **SQLite:** läuft der Container während des Lesens weiter, sucht der Agent SQLite-Dateien in
  seinen Volumes und Ordnern und sichert je eine stimmige Kopie aus dem laufenden Betrieb.
- **Zeitplan:** stündlich, täglich, an Wochentagen, monatlich oder nur von Hand. War die Maschine aus,
  wird ein versäumter Lauf einmal nachgeholt; ein gescheiterter Lauf nach Plan nach 5, 10 und
  20 Minuten.
- **Aufbewahrung:** die letzten n Sicherungen, dazu Tage, Wochen, Monate, Jahre. Gelöscht werden nur
  Sicherungen dieses Plans; ohne Angabe bleibt jede Sicherung. Eine festgehaltene Sicherung bleibt immer
  (Zurückholen, unten). Ab Agent 10.12 ruht die Aufbewahrung in einem Lauf, dessen Sicherung nicht
  vollständig ist — Dateien, die es an der Maschine gibt, ließen sich nicht lesen, ein Datenträger war
  nicht eingehängt, oder die Sicherung ist leer: so verdrängt eine lückenhafte Sicherung keine ältere,
  die die Daten noch trägt. Der Lauf sagt es in einer Zeile; der nächste vollständige räumt auf.
- **Fehlende Datenträger** (Linux, ab Agent 10.12): nennt `/etc/fstab` einen Datenträger im
  Umfang des Plans, der beim Lauf nicht eingehängt ist, sichert der Lauf den Rest und heißt
  „gescheitert“ mit dem Pfad — sonst gälte ein leerer Einhängepunkt als gelungene Sicherung. Ein
  Eintrag mit `noauto` zählt nicht; darf ein Datenträger fehlen, schließen Sie seinen Pfad im
  Plan aus. Ebenso scheitert ein Lauf, dessen Sicherung keine Datei trägt, wenn der vorige welche
  trug.
- **Prüfung:** nie, wöchentlich die Struktur der Sicherungen oder monatlich dazu ein Zehntel der
  Daten (Vorgabe); von Hand auch alles.
- **Probe-Wiederherstellung** (ab Agent 9.6): nie (Vorgabe), wöchentlich oder
  monatlich. Der Agent holt aus der jüngsten Sicherung des Plans zufällig gewählte Dateien —
  höchstens 2000 und 1 GiB, nie mehr als die Hälfte des freien Platzes — in einen Wegwerf-Ordner
  unter `/var/lib/maxsedo-agent/backup/`, liest sie gegen ihre Prüfsummen, vergleicht die Größen
  und räumt den Ordner wieder ab. Von Hand: **Probeweise zurückholen** am Plan („⋯“).
- **Wartungsfenster** (auf Wahl, etwa 01:00 bis 05:00, auch über Mitternacht, in der Zeit der
  Maschine wie der Zeitplan, ab 11.1; meldet die Maschine keine Zeitzone, in der des Hubs): Prüfung,
  Probe-Wiederherstellung und das Freigeben von Platz laufen nur darin. Eine Sicherung außerhalb
  löscht alte Sicherungen nur; den Platz gibt das nächste Fenster frei. Ohne Fenster läuft alles, wenn
  es fällig ist.
- **Danach kopieren nach (3-2-1**, ab Agent 9.6): nach jeder Sicherung kopiert der Agent sie mit
  `restic copy` an einen zweiten Speicherort und hält dort dieselbe Aufbewahrung. Scheitert die Kopie,
  bleibt die Sicherung am ersten Speicherort und der Lauf heißt „gescheitert". Nicht jedes Paar geht: zwei
  Speicherorte, die dieselbe Variable mit verschiedenem Wert brauchen (etwa zwei S3-Konten), liest restic
  nicht in einem Aufruf. Zwischen zwei S3-Speicherorten geht es, wenn die Quelle nur
  `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` (dazu auf Wahl `AWS_SESSION_TOKEN`,
  `AWS_DEFAULT_REGION`) trägt. Das Speichern des Plans nennt den Grund, wenn nicht.
- **Totmann-Ping** (auf Wahl): der Hub meldet jeden Lauf einem Wächter, der Alarm schlägt, wenn die
  Meldung ausbleibt.
  - **healthchecks.io** (auch ein eigener Server): die Ping-Adresse des Checks; Start, Erfolg und
    jedes Scheitern samt Grund.
  - **Uptime Kuma:** die Adresse eines Push-Monitors (`…/api/push/<Token>`); „up" nach jeder
    gelungenen Sicherung, „down" mit dem Grund nach jeder anderen.
  - **Eigene Adresse:** ein Aufruf (GET) nach jeder gelungenen Sicherung.

  Eine Sicherung mit Lücken zählt als Fehler. Die Adresse (http oder https, ohne Benutzer und Passwort)
  speichert maxsedo verschlüsselt — ihr Pfad ist die Kennung beim Wächter — und zeigt danach nur
  noch Schema und Rechner und wann zuletzt gepingt wurde. Frist 10 s, einer Umleitung folgt der Hub
  nicht. Eine neue Adresse trägt der Administrator ein.

Läufe gleichzeitig (ab Agent 9.6): je Bereich einer, je Maschine bis zu drei. Allein läuft ein Lauf,
der Container anhält (Container-Pläne), jede Sicherung unter Windows und jedes Zurückholen, das
nicht in einen Ordner geht. Ein älterer Agent nimmt je Maschine einen Lauf.

### Was die Zustände heißen
- **gelungen:** der letzte Lauf hat eine Sicherung angelegt und alles gelesen.
- **mit Lücken:** die Sicherung ist angelegt, aber einzelne Dateien oder Ordner waren nicht lesbar;
  welche, nennt das Protokoll des Laufs.
- **gescheitert**, **abgebrochen**, **überfällig:** es gibt keine Sicherung vom letzten Termin; als
  überfällig zeigt die Oberfläche einen Plan 15 Minuten nach seinem Termin, der Wochenbericht nennt
  ihn nach einer Stunde, die Alarmregel „Backup überfällig“ nach ihren eingestellten Minuten.
- **Prüfung gescheitert:** die letzte Prüfung der Sicherungen hat Fehler gefunden oder kam nicht
  durch — die Sicherung ist nicht verlässlich, bis eine Prüfung gelingt.
- **Probe-Wiederherstellung gescheitert:** die letzte Probe-Wiederherstellung kam nicht durch.

Alles außer „gelungen" steht auf der Übersicht unter den Hinweisen, unter **Backup → Maschinen** und im Reiter **Backup** der Maschine.

Kann ein Lauf nach Zeitplan gar nicht beginnen (ab 10.12) — der Speicherort ist gelöscht, seine
Zugangsdaten sind nicht lesbar, ein Riegel greift —, steht er als gescheiterter Lauf mit dem Grund
in der Liste und geht an die Benachrichtigungen; versucht wird er wieder zum nächsten Termin. Ein Lauf an einer Maschine, die sich nicht mehr
meldet, bleibt eine Stunde „läuft“ und gilt dann als abgebrochen; **Abbrechen** schließt ihn sofort.
Bis dahin hält er den Bereich der Maschine am Speicherort belegt, auch für das Zurückholen über eine andere Maschine.

**Maschinen** (der erste Reiter unter **Backup**): je Maschine eine Zeile, auch für Maschinen ohne
Schutz und für VMs ohne Agent; wer Aufmerksamkeit braucht, steht oben. Die Spalten: Zustand,
**Zurückholbar** (Dateien, Zurücksetzen, Neue Hardware, Zweites System — je möglich oder nicht),
letzte und nächste Sicherung, Speicherort (mit „3-2-1“, wenn eine zweite Kopie läuft), **Geprüft**
und **Probeweise zurückgeholt**. „geschützt“ heißt: ein Schutz für die ganze Maschine mit Zeitplan;
„nur Daten gesichert“: ein Schutz für bestimmte Daten oder nur eigene Pläne — die Maschine selbst kommt
daraus nicht zurück; „ungeschützt“: nichts davon; „kein Backup möglich“: der Agent meldet kein Backup.
Sonst zählt der schwerste Zustand der Sicherungen. Eine Maschine ohne Schutz hat hier **Schützen …**,
eine mit Schutz **Jetzt sichern**, **Ändern …** und **Wiederherstellen**.

**Wochenbericht:** montags ab 8 Uhr (Zeit des Hubs) fasst der Hub die letzten sieben Tage zusammen
— ein Plan ohne gelungene Sicherung, gescheiterte oder überfällige Läufe, Prüfungen und Probe-Wiederherstellungen,
Sicherungen mit Lücken, ein gescheiterter Ping — und schickt ihn über jeden Kanal, der „Wochenbericht des
Backups" abonniert hat (**Einstellungen → Benachrichtigungen**). Ohne Pläne geht keiner hinaus. Die
Vorschau zeigt **Wochenbericht** unter **Backup → Erweitert**; **Jetzt senden** gehört dem
Administrator.

### Alle Sicherungen
Unter dem Einstieg zeigt **Wiederherstellen** jede einzelne Sicherung über alle Speicherorte: je Maschine
und Speicherort, wie viele es gibt und von wann die jüngste ist — zum Durchsuchen, Vergleichen und
Zurückholen, auch für Maschinen ohne Schutz und für eigene Pläne. In drei Schritten kommt etwas zurück:

1. **Maschine und Speicherort wählen.** Ein Klick öffnet die Sicherungen, die jüngste oben, jede mit
   Zeit, Inhalt und Plan.
2. **An der Sicherung „Wiederherstellen“ drücken.** Der Ablauf fragt, was zurück soll, und bietet nur an, was
   in dieser Sicherung liegt: eine oder mehrere Anwendungen, eine Datenbank, eine virtuelle Maschine, die
   ganze Maschine, einzelne Dateien und Ordner oder alle Dateien. Danach folgen Auswahl und Ort.
3. **Prüfen und starten.** Der letzte Schritt sagt, was geschieht. Wird etwas überschrieben, verlangt
   er den eingetippten Namen von Maschine, Container oder VM.

maxsedo merkt sich die Listen und liest sie nach jeder Sicherung selbst neu; daneben steht, wann das
zuletzt war. **Aktualisieren** liest am Speicherort nach, etwa wenn jemand dort außerhalb von maxsedo etwas
geändert hat. Die Listen stehen auch da, wenn Maschine oder Speicher gerade nicht antworten.

Ist die gesicherte Maschine ausgefallen oder entfernt, öffnen Sie ihre Sicherung: maxsedo schlägt dort
eine andere verbundene Maschine vor, über die Sie lesen und zurückholen. Diese Maschine bekommt dafür den
Zugang zum Speicherort; von selbst geschieht das nie.

An den Sicherungen einer Maschine:
- **Datei suchen:** ein Name oder ein Muster mit `*` und `?`, auf Wahl ohne Rücksicht
  auf Groß und Klein, über alle Sicherungen; höchstens 500 Treffer, neueste Sicherungen zuerst.
- **Vergleichen:** zwei Sicherungen wählen; die Liste nennt neue, entfernte und geänderte Pfade
  (höchstens 2000, gezählt werden alle).
- **Herunterladen** (Administrator): eine Datei aus einer Sicherung roh, ein Ordner als zip, direkt im
  Browser. Eine ganze Sicherung lädt maxsedo nicht herunter.
- **Festhalten** und **Löschen** (an der Sicherung unter „⋯“): eine festgehaltene Sicherung bleibt, was die Aufbewahrung auch sagt; „Löschen"
  lehnt sie ab, bis sie losgelassen ist. restic schreibt sie dafür mit einer Marke neu: Inhalt und
  Zeit bleiben, ihre Kennung ändert sich. Löschen lässt sich nicht rückgängig machen; der Dialog
  nennt, wie viele Sicherungen gehen.

Eine Sicherung kommt ganz oder in Teilen zurück:
- **in einen neuen Ordner** (Vorgabe: unter `/srv/maxsedo-wiederherstellung`), die Pfade darunter
  wie in der Sicherung;
- **an den Ursprung** — dort werden bestehende Dateien überschrieben, darum erst nach dem Eintippen
  des Hostnamens;
- **genau auf den Stand** (an den Ursprung, ab Agent 9.6): dazu wird gelöscht, was an den gewählten
  Pfaden seit der Sicherung dazukam. Nur für gewählte Ordner ab der zweiten Ebene (`/srv/app`, nicht
  `/` oder `/etc`; Windows `C:\Ordner\Unterordner`). Erst zeigt eine **Vorschau**, wie viel gelöscht
  und ersetzt würde (je bis zu 50 Beispiele); findet der Lauf mehr zu löschen, bricht er ab. Was
  beim Sichern ausgeschlossen war (Ausschlüsse des Plans, Cache-Ordner, andere Dateisysteme), bleibt
  stehen. Einen Socket sichert restic nicht: liegt einer im gewählten Ordner, nennt ihn die Vorschau
  unter „gelöscht“, und der Dienst, dem er gehört, legt ihn beim nächsten Start neu an. Haben sich
  die Ausschlüsse des Plans seit der Sicherung geändert oder ist der Plan gelöscht,
  geht nur das Zurückholen ohne „genau"; ebenso (ab 10.12) aus einer Sicherung, deren Lauf nicht
  gelang oder Lücken meldete — ihm fehlt, was es an der Maschine gibt —, und in einen Ordner, der an der Maschine
  inzwischen eine Verknüpfung ist;
- **ein Container mit einem Klick** (Linux, ab Agent 9.6): aus einer Sicherung eines Container-Plans,
  nach dem Eintippen seines Namens. Seine Daten kommen an den Ursprung; fehlt der Container an der Maschine,
  legt der Agent ihn neu an — über sein Compose-Projekt, wenn dessen Dateien an der Maschine liegen, sonst
  aus seiner Beschreibung in der Sicherung. Das Image kommt aus der Sicherung, sonst aus dem Register; fehlende
  lokale Volumes legt er an. Die Netze eines Compose-Projekts legt Compose dabei selbst an (ab
  Agent 10.12.2); ohne Compose-Projekt müssen die Netze des Containers an der Maschine bestehen. Ein Volume
  mit einem anderen Treiber als `local` legt er nicht an. Gibt es den Container noch, kommen nur
  seine Daten zurück. In ein Volume, das Docker erst mit dem Container einhängt (NFS, SMB, ein
  Blockgerät), schreibt der Agent ab 10.12.2 nur, während es hängt: läuft der Container, hält er es
  über den Stopp fest; fehlt der Container, kommt sein Inhalt nach dem Anlegen; steht der Container,
  kommt alles andere zurück, das Volume bleibt aus, und der Lauf scheitert mit dem Grund — erst den
  Container starten, dann noch einmal zurückholen. Ab Agent 10.12 stehen seine Volumes und die Ordner, die er aus seinem Projektordner
  beschreibbar einbindet, danach **genau auf dem Stand**: was dort seither dazukam, wird gelöscht —
  eine Datenbank startet nicht mit einer Mischung aus alten Dateien und neueren Journalen. Was der
  Plan beim Sichern ausschloss, bleibt stehen. Gelöscht wird nur, wo die Sicherung die Daten belegt
  ganz trägt und sie dem Container allein gehören; überall sonst wird **nur überschrieben**, und
  der Lauf nennt je Pfad den Grund:
    - der Projektordner selbst und eingebundene Ordner außerhalb davon;
    - was nur lesend eingebunden ist, und worin auch ein anderer Container schreibt;
    - ein Ordner, in dem ein weiteres Dateisystem eingehängt ist, den die Sicherung leer trägt oder
      der an der Maschine inzwischen eine Verknüpfung ist;
    - eine Sicherung, deren Lauf nicht gelang oder Lücken meldete, die der Hub nicht mehr führt (ältere
      Läufe, die Kopie am zweiten Speicherort, eingebundene Sicherungen) oder die von einer anderen
      Maschine stammt;
    - ein gelöschter Plan oder seit der Sicherung geänderte Ausschlüsse.

  Wer einen solchen Ordner trotzdem genau auf den Stand bringen will, wählt ihn an den Ursprung
  mit „genau auf den Stand“ — dort zeigt die Vorschau, was gelöscht würde. Was andere Container
  in seinen Ordnern oder im Projektordner für sich einbinden, bleibt unberührt. Nach dem Start
  prüft der Lauf, ob der Container läuft; endet er gleich wieder, heißt der Lauf „gescheitert“;
- **eine Datenbank einspielen** (ab Agent 9.6): ein Export in einen laufenden Container derselben Art,
  nach dem Eintippen seines Namens. Postgres und MySQL/MariaDB legen jede Datenbank im Export neu an
  (was seit der Sicherung geschrieben wurde, ist weg; Datenbanken, die nur im Container liegen,
  bleiben); MongoDB löscht jede Sammlung aus dem Export vorher (`--drop`). Der Export von Redis kommt als
  Datei zurück, nicht eingespielt;
- **eine VM** (aus der Sicherung einer VM über ihren Hypervisor, ab Agent 9.7):
  - **als neue VM** unter einem neuen Namen: definiert und ausgeschaltet, ihre Platten als
    eigenständige Dateien im Pool von maxsedo. Hostname, Maschinenkennung und SSH-Schlüssel im
    Gast sind die des Originals. Ab Agent 10.12 behält sie die MAC-Adressen des Originals, wenn
    auf dem Hypervisor keine andere VM sie trägt — der Gast findet sein Netz wie vorher; sonst bekommt
    sie neue, und der Lauf sagt es (ein Gast, der sein Netz an die MAC bindet, braucht dann die
    neue Adresse in seiner Netzkonfiguration). Soll sie **neben** dem Original laufen, wählen Sie
    **Als Kopie** („Wiederherstellen“, oben): sonst stehen zwei Maschinen mit demselben Namen und
    demselben Agenten im Netz. Eine neue VM entsteht auf jedem Hypervisor derselben Art (libvirt oder
    Hyper-V), nicht nur auf dem, der gesichert hat;
  - **an den Ursprung:** nur bei ausgeschalteter VM und nach dem Eintippen ihres Namens; ihre
    Platten werden überschrieben;
  - **Dateien aus dem Gast:** der Hypervisor hängt die Dateisysteme aus der Sicherung nur lesend unter
    `/srv/maxsedo-wiederherstellung` ein, bis Sie die Sitzung schließen (braucht libguestfs,
    Reiter **Software**).

Was nicht heil zurückkommt, sagt der Lauf: lassen sich einzelne Dateien nicht zurückholen, nennt
er jede und heißt „gescheitert“ — alles andere ist zurück. Dünn besetzte Dateien (etwa Abbilder
von Platten) kommen ab Agent 10.12 dünn zurück und belegen nicht ihre volle Länge.

An den Ursprung kommt nicht zurück (ab Agent 9.1; ein älterer Agent bekommt den Auftrag nicht):
- nie: der Agent von maxsedo, die Daten des Hubs, wenn er auf dieser Maschine läuft (er schreibt
  weiter hinein — dafür das Zurückholen in einen Ordner, Abschnitt 6), und `/proc`, `/sys`,
  `/dev`, `/run`;
- nur, wenn Sie es selbst oder etwas darin wählen: Name, Kennung und Schlüssel der Maschine
  (`/etc/hostname`, `/etc/hosts`, `/etc/machine-id`, die SSH-Schlüssel des Rechners), ihr Netz
  (netplan, `/etc/network/interfaces`, NetworkManager, systemd-networkd, `/etc/resolv.conf`), ihre
  Datenträger (`/etc/fstab`, `/etc/crypttab`), die Verwaltung von Docker und containerd (nicht die
  Volumes) und `/var/lib/libvirt`.

So bringt eine ganze Sicherung die Daten zurück, ohne der Maschine Namen, Schlüssel oder Netz zu nehmen;
was ausgelassen wurde, nennt der Lauf. Laufende Container, deren Volumes, Ordner oder Schicht
zurückkommen, stoppt der Lauf vorher und startet sie danach wieder. Unter Windows bleibt der Agent
draußen (`C:\Program Files\maxsedo-agent`, `C:\ProgramData\maxsedo-agent`).

Läuft die gesicherte Maschine nicht mehr, liest und holt eine andere Maschine die Sicherungen: maxsedo sagt es über
der Liste und lässt dort wählen, über welche. Solange die Maschine läuft, steht dieselbe Wahl unter „⋯“ →
**Über eine andere Maschine zurückholen**. Im Reiter **Backup** einer Maschine (Ansicht **Wiederherstellen**) stehen die Sicherungen der
anderen Maschinen unter „Von anderen Maschinen hierher zurückholen“.

Von Hand: ein mitgesichertes Image liegt in der Sicherung als `<image-id>.tar` und wird mit
`docker load -i <datei>` geladen.

### Eine Maschine auf leere oder neue Hardware (Linux)
Aus dem Systemabbild im Schutz einer Maschine kommt die ganze Maschine zurück — auf dieselbe Maschine
mit leeren Platten oder auf eine andere. **Wiederherstellen … → Auf neuer Hardware oder als neue VM**
führt durch die Schritte; nötig ist dafür keine laufende Maschine außer maxsedo selbst und einer, die
den Speicherort liest:

1. **Das Rettungsmedium herunterladen** (`maxsedo-rettung.iso`) und auf einen Stick schreiben oder als
   CD einlegen. Es liegt in jeder Sicherung des Systemabbilds.
2. **Den Rettungscode ausstellen** (Administrator; ab 11.1 direkt an der Sicherung, auch wenn ihr Lauf
   längst aus dem Verlauf ist oder maxsedo selbst inzwischen aus einer Sicherung zurückkam): 16
   Zeichen, zwei Stunden gültig bis zur ersten Verbindung, widerrufbar.
3. **Die Maschine vom Medium starten,** als `root` anmelden und `rear recover` aufrufen. Das Medium
   fragt nach dem Rettungscode, prüft maxsedo, Zugang und Sicherung, bevor es etwas anlegt, legt dann die
   Platten wie im Original an (Partitionen mit denselben Kennungen), holt die Sicherung über maxsedo
   zurück und richtet den Start ein (auch UEFI mit Secure Boot). maxsedo muss von dort erreichbar
   sein.
4. **Neu starten.** Der Agent meldet sich mit einem neuen Token; erst damit verliert das alte
   seine Gültigkeit. Die Maschine läuft mit ihren Diensten und Containern weiter und sichert
   weiter wie zuvor.

Für ein **zweites System** neben dem Original stellen Sie den Rettungscode **als Kopie** mit einem
eigenen Namen aus (Sicherungen ab Agent 11.1): das Medium gibt dem zweiten Gerät vor dem ersten Start
Namen, Kennungen, SSH-Schlüssel und einen eigenen Agenten. Ohne das gilt: solange das Original noch
läuft, starten Sie die zurückgeholte Maschine nicht im selben Netz — beide tragen denselben Namen und
dieselbe Adresse.

Auf **anderer Hardware** trägt die Netzwerkkarte eine andere MAC-Adresse. Bindet die
Netzkonfiguration der Maschine ihr Netz an die alte (netplan mit `match: macaddress`, wie
cloud-init es anlegt, systemd-networkd, NetworkManager), stand die Maschine nach der Rettung ohne
Netz da. Ab Agent 10.12 ersetzt die Rettung die Adresse in diesen Dateien, wenn es eindeutig ist —
genau eine genannte Karte fehlt, genau eine vorhandene ist ungenannt — und sagt es; sonst nennt
sie die Datei, die von Hand anzupassen ist. Adressen, die das System selbst vergibt (eine Brücke,
ein Bond, eine geklonte Adresse), bleiben dabei, wie sie sind. Eine **Swap-Datei** schreibt die
Rettung aus: die Dateien kommen dünn besetzt zurück, und eine Swap-Datei mit Löchern nähme der
Kernel nicht an. Ein Rettungsmedium trägt den Agenten seiner Sicherung: beides gilt für
Systemabbilder, die mit Agent 10.12 oder neuer gesichert sind.

### Einen Windows Server auf leere oder neue Hardware
Die Sicherung eines Windows Servers ist ein Abbild der Windows Server-Sicherung über alle Laufwerke.
Zurück kommt es mit der Wiederherstellung von Windows — ohne getippten Befehl (ab 11.1; gemessen an
Windows Server 2025, in eine leere VM mit zwei leeren Platten). **Wiederherstellen … → Auf neuer
Hardware oder als neue VM** führt durch die Schritte:

1. **Das Abbild holen:** auf eine Maschine, die läuft — ein anderer Windows Server oder eine
   Linux-Maschine mit Samba. maxsedo wählt sie selbst und lässt wählen, wenn mehrere in Frage kommen.
2. **Im Netz bereitstellen** (Administrator, am fertigen Lauf): die Maschine gibt das Abbild für 4, 24
   oder 72 Stunden nur lesend frei. maxsedo legt dafür ein eigenes Konto an, das nur dieses Abbild lesen
   darf, und zeigt Netzwerkpfad, Benutzer und Passwort — das Passwort nur dieses eine Mal. Unter
   Windows öffnet es Port 445 der Windows-Firewall für das eigene Subnetz; unter Linux muss Samba
   laufen und Port 445 offen sein. Konto, Freigabe und Regel verschwinden, wenn die Zeit abläuft oder
   Sie die Bereitstellung beenden. maxsedo prüft, ob Port 445 der Maschine antwortet, und sagt es.
3. **Den neuen Rechner oder die neue VM vom Installationsmedium derselben Windows-Version starten**
   und „Computer reparieren“ wählen, dann „Problembehandlung“ → „Systemimage-Wiederherstellung“.
4. **„Systemabbild auswählen“ → „Erweitert“ → „Im Netzwerk nach einem Systemabbild suchen“:** den
   Netzwerkpfad eintragen und mit Benutzer und Passwort aus Schritt 2 anmelden — den Benutzer mit der
   Adresse davor, genau wie maxsedo ihn zeigt.
5. **Die Sicherung wählen und dem Assistenten folgen.** „Datenträger formatieren und neu
   partitionieren“ löscht alles, was auf dem Zielrechner liegt.

Kennt das Installationsmedium die Netzwerkkarte oder den Plattencontroller nicht (etwa virtio in einer
VM), bietet derselbe Dialog „Treiber installieren“. Ein Domänencontroller hat keine eigenen Konten:
dort melden Sie sich an der Freigabe mit einem Administrator der Domäne an; der Dialog sagt es.

**Von Hand** geht es weiter wie bis 11.0: den geholten Ordner `WindowsImageBackup` an die Wurzel eines
Datenträgers (etwa eine USB-Platte mit NTFS) oder einer Freigabe legen, vom Installationsmedium starten,
mit Umschalt+F10 die Eingabeaufforderung öffnen (für eine Freigabe `wpeinit` und
`net use \\rechner\freigabe /user:benutzer *`) und
`wbadmin start sysrecovery -version:<Version> -backupTarget:<Laufwerk oder \\rechner\freigabe>
-machine:<Rechner> -restoreAllVolumes -recreateDisks` aufrufen; den Befehl mit Version und Rechnername
nennt der Lauf unter „Erweitert“. Danach `wpeutil reboot`.

Die Platte der Maschine muss mindestens so groß sein wie die des Originals.

**Kehrt die Firmware nach dem Neustart sofort in ihr Menü zurück,** weist Secure Boot den
Startlader ab: ein aktuelles Windows startet mit einem Lader, der mit dem Zertifikat „Windows UEFI
CA 2023“ signiert ist, und eine Firmware, die nur die Zertifikate von 2011 kennt, lädt ihn nicht.
Dieselbe Maschine mit neuer Platte kennt das Zertifikat schon, es liegt im Speicher der Firmware —
dort startet das zurückgeholte System mit Secure Boot. Auf einer Maschine, deren Firmware es nicht
kennt, startet es mit ausgeschaltetem Secure Boot.

Solange das Original noch läuft, starten Sie den zurückgeholten Rechner nicht im selben Netz: beide
tragen denselben Namen und dieselbe Adresse, und ihr Agent meldet sich mit demselben Token. Für ein
zweites System ändern Sie erst Name und Adresse (mit `sysprep` bekommt Windows eine eigene Identität)
und binden den Agenten neu an.

### Beschädigte Sicherungen
**Prüfen** mit Daten liest jede Datei im Bereich einer Maschine gegen ihre Prüfsumme und nennt, was am
Speicher beschädigt ist (die Prüfung nur der Struktur findet verfälschte Daten nicht). Die
übrigen Sicherungen bleiben lesbar: beim Zurückholen nennt der Lauf jede Datei, die nicht heil
ankommt, und holt alle anderen — falsche Daten kommen nie still zurück.

Liegt eine zweite Kopie (3-2-1) vor, ist sie der Weg: von dort zurückholen. Repariert wird von Hand mit
restic, mit den Angaben aus „Zugang ohne maxsedo“; maxsedo selbst löscht am Speicherort nur Sicherungen,
die Sie oder die Aufbewahrung zum Löschen bestimmt haben:

```sh
restic check --read-data                 # nennt die beschädigten Dateien („pack …“) und die Befehle
restic repair packs <kennung>            # rettet daraus, was lesbar ist, und entfernt die Datei
restic repair snapshots --forget         # schreibt die betroffenen Sicherungen ohne die verlorenen Inhalte neu
restic check --read-data                 # danach ohne Fehler
```

Die reparierten Sicherungen bekommen neue Kennungen; Dateien, deren Inhalt verloren ist, fehlen darin
ganz oder teilweise — restic nennt jede. Liegen sie an der Maschine noch, bringt sie die nächste
Sicherung wieder an den Speicherort.

### Ohne maxsedo zurückholen
Der Bereich einer Maschine am Speicherort ist ein gewöhnliches restic-Repository. Nötig sind ein
aktuelles restic, der Zugang zum Speicher und das Passwort des Bereichs. Alles zusammen steht in
**Zugang ohne maxsedo** („Verschlüsselung und Schlüsseldatei“, oben) — das ist der Weg für jeden
Speicherort, den maxsedo mit seinem eigenen Schlüssel verschlüsselt.

Ohne das Dokument geht es an einem Speicherort **mit eigenem Passwort oder ohne Verschlüsselung**: die
Kennung der Maschine ist der Name des Ordners am Speicher; maxsedo nennt sie unter
**Backup → Wiederherstellen** an den Sicherungen als „Ordner am Speicherort". Das Passwort des Bereichs
ist aus dem Passwort des Speicherorts abgeleitet — außer nach **Schlüssel erneuern** und bei
eingebundenen Sicherungen mit eigenem Passwort: dann steht es nur im Dokument. Abgeleitet wird mit
scrypt (N 32768, r 8, p 1, 32 Bytes) und dem Salz `maxsedo-repo:<host-id>`, als Base64 mit `-` und `_`
ohne `=` am Ende. Mit Python:

```sh
umask 077
python3 -c 'import base64,getpass,hashlib,sys; p=getpass.getpass("Passwort des Speicherorts: "); print(base64.urlsafe_b64encode(hashlib.scrypt(p.encode(), salt=("maxsedo-repo:"+sys.argv[1]).encode(), n=32768, r=8, p=1, dklen=32, maxmem=2**26)).decode().rstrip("="))' <host-id> > repo-passwort
restic -r sftp:backup@192.0.2.10:/volume1/backup/<host-id> --password-file repo-passwort snapshots
restic -r sftp:backup@192.0.2.10:/volume1/backup/<host-id> --password-file repo-passwort restore <kennung der sicherung> --target /srv/zurueck
rm repo-passwort
```

Der Aufruf von Python fragt nach dem Passwort des Speicherorts und legt das abgeleitete in die Datei
`repo-passwort`, die nur Sie lesen können. Hat der Speicherort kein Passwort, bestätigen Sie die Frage
leer mit der Eingabetaste.

Die Adresse hinter `-r` ist die des Speicherorts mit der Kennung der Maschine am Ende: bei einem Datenträger
`<pfad>/<host-id>`, bei einem REST-Server `rest:https://<rechner>/<host-id>/`, bei Amazon S3
`s3:https://<endpunkt>/<bucket>/<pfad>/<host-id>`, bei Backblaze B2 `b2:<bucket>:<pfad>/<host-id>`.
Bei SMB und Google Drive geht
restic über rclone: die Konfiguration aus „Zugang ohne maxsedo“ in eine Datei, `RCLONE_CONFIG=<datei>`,
Adresse `rclone:maxsedo:<freigabe>/<ordner>/<host-id>` (SMB),
`rclone:maxsedo:<ordner>/<host-id>` (Google Drive, SFTP mit Benutzer und Passwort — dort
steht in der Konfiguration statt `<known_hosts>` der Pfad einer Datei mit dem Schlüssel des Servers,
etwa der Ausgabe von `ssh-keyscan -p <port> <server>`, nachdem Sie den Fingerabdruck verglichen haben).

### Windows Server
**Diese Maschine schützen** sichert einen Windows Server mit der Technik, die Windows dafür vorsieht
(ab Agent 11.1): die **Windows Server-Sicherung** über alle Laufwerke samt Systemstatus, zu einem
Zeitpunkt, mit VSS. maxsedo legt das Ergebnis verschlüsselt und mit Verlauf am Speicherort ab.
- **Das Feature „Windows Server-Sicherung“** muss auf der Maschine vorhanden sein. Fehlt es, steht
  es im Schritt **Prüfen** unter „Das steht im Weg“, und **Einrichten …** fügt es mit einem Klick
  hinzu.
- **Anwendungen:** vor und nach jeder Sicherung liest maxsedo die VSS-Schreiber. Für SQL Server,
  Active Directory, Exchange und Hyper-V nennt die Maschine beim Schutz **anwendungskonsistent
  gesichert** oder den Grund, warum nicht; eine Sicherung mit einer nicht konsistenten Anwendung
  zählt als „mit Lücken“ und geht an die Benachrichtigungen.
- **Vollsicherung** ist die Vorgabe: die Anwendungen kürzen danach ihre Protokolle, wie es die
  Sicherung einer Maschine soll. Sichert ein anderes Programm die Maschine auch, setzen Sie unter
  „Erweitert“ den Haken **Ein anderes Programm sichert diese Maschine auch** — maxsedo sichert dann
  als Kopie und lässt die Protokolle dem anderen Programm.
- **Ablage während der Sicherung:** Windows legt das Abbild zuerst auf der Maschine ab, maxsedo trägt
  es von dort zum Speicherort und räumt es wieder weg. Dafür braucht ein Laufwerk so viel freien
  Platz, wie alle Laufwerke zusammen belegen; welches, wählen Sie unter „Erweitert“ (Vorgabe: das
  Laufwerk des Agenten).
- **Abbrechen** hält auch die Sicherung von Windows an und räumt die Ablage. Meist dauert das
  Sekunden; manchmal schreibt Windows erst das laufende Laufwerk zu Ende — so lange bleibt der Lauf
  offen und sagt es in seiner letzten Zeile.
- **Nicht enthalten** und im Lauf mit Grund genannt: angesteckte Laufwerke (USB, FireWire,
  Speicherkarte), eingehängte Abbild-Dateien und das Laufwerk, auf dem ein Speicherort der Maschine
  selbst liegt.
- **Einzelne Dateien:** **Wiederherstellen … → Einzelne Dateien zurückholen** hängt die gewählten
  Laufwerke der Sicherung nur lesend unter `C:\maxsedo-wiederherstellung` ein; daraus kopieren Sie
  im Datei-Explorer von maxsedo, was fehlt. Die Sitzung schließt nach ihrer Frist oder auf Wunsch.
- **Auch über Windows** (unter „Erweitert“ im Schutz): die jüngste Sicherung liegt dann zusätzlich im
  Format von Windows an einem Speicherort Ihrer Wahl — einer SMB-Freigabe oder einem Datenträger —,
  lesbar ohne maxsedo; die Wiederherstellung von Windows findet sie dort selbst. Dafür ist sie
  **unverschlüsselt**, und es gibt dort nur den jüngsten Stand — der Verlauf bleibt in der Sicherung
  von maxsedo. Eine Sicherung der Maschine, die nicht maxsedo dort abgelegt hat, überschreibt maxsedo
  nie. Endet die Wahl, bleibt die letzte offene Kopie liegen: dort von Hand entfernen.
- **Als VM an einem angebundenen Hypervisor** sichert maxsedo einen Windows Server ohne weitere Wahl
  als ganze VM über den Hypervisor; der Gastagent friert Windows dafür über VSS ein. Soll sich
  Windows selbst sichern — mit den VSS-Schreibern der Anwendungen, einzelnen Dateien aus dem Abbild
  und „Auch über Windows“ —, setzen Sie unter „Erweitert“ den Haken **Über Windows sichern
  (Windows Server-Sicherung)**. Die Wahlen dieses Abschnitts gelten dort erst mit dem Haken.
- **Die ganze Maschine zurück:** „Einen Windows Server auf leere oder neue Hardware“, oben.

Mit einem **eigenen Plan** (Erweitert) sichert maxsedo auf einem Windows Server auch nur Ordner und
ganze Laufwerke (`C:\Daten`, `D:\`) mit einer Schattenkopie (VSS): auch geöffnete Dateien kommen in
einem einheitlichen Zustand an. Ein Datenträger
als Speicherort ist ein Ordner, ein ganzes Laufwerk (`F:\`, etwa eine eigene USB-Platte) oder eine
Freigabe (`\\nas\backup`) — nie auf der Platte des Systems, nie auf derselben Platte wie eine
gesicherte Quelle (das prüft jeder Lauf) und nie über eine Verknüpfung (Junction, symbolischer
Link). SMB mit eigenem Benutzer und Google Drive gehen wie unter Linux. Zurückgeholt
wird in einen neuen Ordner unter `C:\maxsedo-wiederherstellung`, den nur Administratoren lesen, an
den Ursprung, auch „genau auf den Stand". Befehle davor und danach laufen in PowerShell. Anwendungen
in Docker und „maxsedo selbst“ gibt es auf Windows nicht.

Nie Teil einer Sicherung ist, was Windows selbst führt und was sich nicht zurückholen ließe: an der
Wurzel jedes Laufwerks Schattenkopien, Auslagerungsdatei, Ruhezustand und Papierkorb, und in jedem
Benutzerprofil der Ordner `AppData\Local\Microsoft\WindowsApps`. Dort liegen die
App-Ausführungsaliase (`winget.exe`, `wt.exe`, `python.exe`): Verknüpfungen ohne Inhalt, die Windows
je installierter App selbst anlegt. „Genau auf den Stand“ lässt sie an der Maschine stehen.

Legt Windows keine Schattenkopie an (der Dienst „Volumeschattenkopie“ ist abgeschaltet oder
gestört), sichert maxsedo trotzdem: es liest die Dateien, wie sie gerade sind. Der Lauf nennt
„Ohne Schattenkopie gelesen: C:“, die Sicherung zählt als lückenhaft (was geöffnet war, kann darin
uneinheitlich sein), die Aufbewahrung ruht, und Benachrichtigung und Ping melden es — bis eine
Sicherung mit Schattenkopie gelingt. Prüfen Sie dann an der Maschine den Dienst und `vssadmin list writers`.

Was unter Windows nicht zurückkommt, wie es war (gemessen an Windows Server 2025): alternative
Datenströme einer Datei (ADS) fehlen nach dem Zurückholen; ein harter Link kommt als zwei eigene Dateien
zurück, eine Junction als symbolischer Link auf ihr Ziel; das Attribut „Komprimiert“ geht
verloren. Inhalt, Zeiten und die eigenen Berechtigungen einer Datei kommen zurück; geerbte
Berechtigungen ergeben sich am Ziel aus dem Ordner darüber.

### Was der Agent dafür auf der Maschine ablegt
`/var/lib/maxsedo-agent/backup/` (Windows: `C:\ProgramData\maxsedo-agent\backup\`): der Cache von
restic, die Beschreibungen der Container des letzten Laufs, für die Dauer eines Laufs die Archive
der Images, die Kopien von SQLite-Dateien und den Wegwerf-Ordner einer Probe-Wiederherstellung, und zwei kleine
Dateien, mit denen der Agent nach einem Absturz angehaltene Container fortsetzt und den Befehl nach
dem Lauf nachholt. Zugangsdaten — auch die Konfiguration von rclone, mit Rechten 600 — liegen dort
nur für die Dauer eines Aufrufs von restic; ein Token, das rclone dabei erneuert, geht an den Hub
zurück.


## 4. Aktualisieren

Hub und Agenten gehören zusammen: erst den Hub, dann die Agenten. Seit 10.6 trägt der Agent dieselbe
Versionsnummer wie der Hub; davor nennt der [Changelog](changelog.md) je Version, welcher Agent
dazugehört (8.10.0: Agent 8.8.0). Hat eine Maschine einen älteren, bietet das Menü **⋯** ihrer Seite
**„Agent: Update auf <Version> …“** an; für mehrere zugleich auf der Seite **Maschinen** auswählen
und **„Agent-Update …“**. Ein Agent mit älterer Version läuft weiter; was er noch nicht
kann, bietet der Hub für diese Maschine nicht an.

### Über die Oberfläche
Voraussetzung: der Rechner des Hubs ist selbst als Maschine angebunden (das Installskript tut das;
sonst Abschnitt 2).
1. Gibt es eine neue Version, nennt sie ein Band oben (für Administratoren). Ab 11.2 trägt es den
   Knopf **Jetzt aktualisieren**, wenn das Image des Hubs der Version folgt (Tag `latest`, oder ein
   festgelegter Tag wie `11` für 11.x); sonst sagt es, was zu tun ist. Derselbe Weg von Hand:
   unter **Container** zeigt `maxsedo-hub` „Update verfügbar", dort **Deploy**.
2. Der Agent des Rechners lädt das neue Image und startet den Hub neu; für etwa eine Minute ist die
   Oberfläche nicht erreichbar. Sie verbindet sich danach von selbst wieder und bietet **Neu laden**
   an, weil die offene Seite noch von der vorigen Version stammt.
3. Danach nennt ein Band die Agenten, die noch mit der älteren Version laufen: **In Wellen
   aktualisieren …** hebt erst eine Maschine, dann die übrigen, die des Hubs zuletzt. Oder je
   Maschine **Agent-Update**. Der Agent lädt sein Bundle vom Hub, prüft dessen Signatur mit dem
   Schlüssel der Maschine und schaltet erst um, wenn der Hub den neuen Stand bestätigt; sonst läuft
   der vorige weiter.

### Von Hand
Im Ordner der Compose-Datei:

```bash
sudo docker compose pull && sudo docker compose up -d
```

Danach je Maschine **Agent-Update**. Was eine Version verlangt, steht in [changelog.md](changelog.md)
unter „Aktualisieren". Ab 10.1 zeigt der Hub selbst einen Hinweis, wenn es eine neue Version gibt
(einmal am Tag, abschaltbar unter **Einstellungen → Hub → Neue Versionen**).

### Bei einer Version bleiben
Die Compose-Datei nennt ab 10.4 den Tag `latest`: er folgt jeder freigegebenen Version, auch einer
neuen Hauptversion. Aktualisiert wird trotzdem nur, wenn Sie es auslösen (**Deploy** oder `pull` und
`up -d`). Wer nicht jeder Version folgen will, legt den Tag in einer `compose.override.yml` neben
`compose.yml` fest — die Compose-Datei selbst bleibt unverändert:

| Tag | folgt |
|---|---|
| `latest` | jeder Version, auch 11, 12, … |
| `10` | jeder Version 10.x; eine neue Hauptversion kommt erst, wenn Sie den Tag ändern |
| `10.4.0` | keiner: genau diese Version |

```yaml
services:
  hub:
    image: "ghcr.io/maxvelop/maxsedo-hub:10"
```

Eine Installation von vor 10.4 nennt in ihrer `compose.yml` den Tag `10` und bleibt dabei; wer
`latest` will, ändert dort die Zeile `image:`. Eine neue Hauptversion ändert oder entfernt
Verhalten: was sie verlangt, steht vorher in [changelog.md](changelog.md) unter „Aktualisieren".

### Zurück zu einer früheren Version
Jede Version bleibt unter ihrem exakten Tag abrufbar. Der Tag steht in einer
`compose.override.yml` neben `compose.yml` — die Compose-Datei selbst bleibt unverändert:

```yaml
services:
  hub:
    image: "ghcr.io/maxvelop/maxsedo-hub:8.10.0"
```

```bash
cd /srv/docker/maxsedo && sudo docker compose up -d
```

Die Agenten laufen weiter; verlangt die frühere Version einen älteren Agenten, nennt der Changelog
das. Hat die neuere Version die Datenbank erweitert, liest die ältere sie nicht immer; dann kommt
die Datenbank aus der eigenen Sicherung zurück (Abschnitt 6). Der Changelog nennt das je Version.
Für arm64 gibt es das Image ab 8.10.0, eine frühere Version nur für x86_64. Wieder nach vorn: die
Zeile `image` aus der `compose.override.yml` nehmen und `sudo docker compose up -d`.


## 5. Sicherheit
- **Der Hub steuert jede angebundene Maschine als root.** Wer den Hub bedienen kann, kann jede Maschine
  bedienen. Den Hub nie ins Internet stellen (keine Portweiterleitung); von außen nur über ein VPN.
- **Die Oberfläche über http** (Port 8091) überträgt das Passwort im LAN unverschlüsselt. Über
  https mit der CA des Hubs (Abschnitt 1, „Die CA auf den eigenen Geräten") ist sie verschlüsselt.
- **Konten** mit Rollen, auf Wahl mit zweitem Faktor (Abschnitt 1, „Konten, Rollen und
  Anmeldung"). Fehlversuche bremsen die Anmeldung, je Name und je Adresse.
- **Sitzung und Herkunft:** eine Sitzung gilt nur im Browser unter der Adresse (samt Port), unter der
  sie angemeldet wurde — ein anderer Dienst auf demselben Rechner sieht zwar das Cookie, kann es
  aber nicht benutzen. Schreiben und Kanäle nimmt der Hub nur von seiner eigenen Herkunft an
  (Abschnitt 1, „Hinter einem Reverse-Proxy").
- **Agenten** verbinden sich nur zu ihrem Hub, über TLS mit der CA des Hubs und einem eigenen Token
  je Maschine. Bundles nehmen sie nur mit gültiger Signatur von maxsedo an.
- **Nach außen** sprechen Hub und Agenten nur, was „Verbindungen des Hubs nach außen" nennt;
  nichts davon geht an maxsedo.


## 6. Sicherung des Hubs
maxsedo sichert sich selbst (ab 11.1 von selbst): an jedem Speicherort, den der Schutz einer Maschine
benutzt, läuft **maxsedo selbst** mit — auf der Maschine, auf der der Container des Hubs läuft; sie
braucht dafür einen Agenten und Linux. Diese Sicherung ist immer mit dem Schlüssel von maxsedo
verschlüsselt, auch an einem Speicherort ohne Verschlüsselung oder mit eigenem Passwort. Der Plan
steht unter **Backup → Erweitert**.

Was in einer Sicherung des Hubs liegt:
- eine stimmige Kopie seiner Datenbank aus dem laufenden Betrieb (`hub.db`, Online-Sicherung von
  SQLite) und `hub-info.json` mit Version, Zeit und Container. Der Hub legt beide zu Beginn jedes
  Laufs im Ordner `sicherung` neben seiner Datenbank an und räumt sie danach ab; dafür braucht er
  dort freien Platz von rund 1,2-mal der Datenbank;
- der Ordner seiner Einrichtung (`/app/env`): die CA und das Zertifikat (`tls/`) — **ohne**
  `secret.key` und `.env`.

Der Schlüssel der Zugangsdaten (`secret.key`) liegt mit Absicht in keiner Sicherung: wer die Sicherung
liest, liest damit noch keinen Zugang. Er steht in der **Schlüsseldatei** (Abschnitt 3,
„Verschlüsselung und Schlüsseldatei“); ohne ihn liest kein Hub die gesicherte Datenbank. Laden Sie
die Schlüsseldatei einmal und bewahren Sie sie offline auf.

Voraussetzungen: die Datenbank liegt auf einem Volume (in der Compose-Datei der Anleitung
`maxsedo-data`), und der Hub kennt seinen Container (im Log beim Start
`[hub] eigener Container: <Kurz-ID>`). Der Container des Hubs läuft während des Laufs weiter; es
läuft höchstens eine Sicherung des Hubs zur Zeit. Die erste Zeile des Laufs nennt die Ordner auf der
Maschine: `Umfang: der Hub — Kopie seiner Datenbank (<ordner>) und Einrichtung (<ordner>) ohne secret.key
und .env`.

Auf die Maschine des Hubs an den Ursprung kommt eine Sicherung des Hubs nie zurück, solange der Hub dort läuft
(Abschnitt 3): er schriebe weiter in seine Datenbank.

### maxsedo aus einer Sicherung wiederherstellen
Nach einem Verlust des Hubs, ohne getippten Befehl (ab 11.1). Gebraucht werden die **Schlüsseldatei**
und der Zugang zum Speicherort. Läuft der neue Hub unter **derselben Adresse** wie der alte
(`HUB_HOST`), finden ihn die Agenten von selbst wieder — sie verbinden sich zu der Adresse, mit der
sie angebunden wurden.

1. **maxsedo installieren** wie in Abschnitt 1. Das Installskript bindet die Maschine an, auf der
   maxsedo läuft; über ihren Agenten liest maxsedo gleich den Speicherort.
2. **Ein Konto anlegen** — nur für den Übergang; die Seite des ersten Starts nennt den Weg
   („maxsedo aus einer Sicherung wiederherstellen“).
3. **Den Speicherort anlegen**, an dem die Sicherungen liegen (**Backup → Speicherorte**): derselbe
   Speicher wie vor dem Verlust. maxsedo legt dort nichts Neues an, solange Sie nur suchen.
4. **Backup → Wiederherstellen → „maxsedo wiederherstellen …“:** den Speicherort und die Schlüsseldatei
   wählen, nach den Sicherungen suchen, eine wählen und bestätigen, dass dieses maxsedo ersetzt wird.
   maxsedo holt die Sicherung, prüft sie, startet neu und setzt sie ein.
5. **Anmelden** mit einem Konto aus der Sicherung. Konten, Maschinen, Speicherorte, Schutz und
   Einstellungen sind wieder da; das Konto für den Übergang gibt es nicht mehr. Die Maschine des Hubs
   bleibt angebunden.

Angeboten wird das nur an einem frischen maxsedo: höchstens ein Konto und höchstens eine Maschine. Für
eine Sicherung aus einer Version vor 11.1 nimmt der Dialog unter „Erweitert“ statt der Schlüsseldatei
den Schlüssel der Zugangsdaten (die 64 Zeichen aus Teil 2 des früheren Notfall-Kits); der Speicherort
braucht dann dasselbe Passwort wie damals.

### Den Hub von Hand zurückholen
Der Weg ohne die Oberfläche. Gebraucht werden: eine Sicherung des Hubs am Speicherort, das Dokument
**Zugang ohne maxsedo** (Teil 1 für den Zugang zum Speicherort, Teil 2 für den Schlüssel) und ein
Rechner unter derselben Adresse wie der alte Hub.

1. **maxsedo installieren** wie in Abschnitt 1. Der erste Start legt eine neue Datenbank, einen
   neuen Schlüssel und eine neue CA an; alle drei werden gleich ersetzt.
2. **Die Sicherung in einen Ordner holen** mit restic (Abschnitt 3, „Ohne maxsedo zurückholen"),
   Zugang und Passwort aus Teil 1 des Dokuments:
   `sudo restic … restore <kennung der sicherung> --target /srv/zurueck` (als root, damit Besitzer und
   Rechte aus der Sicherung bleiben). Den neuen Hub dafür nicht an Maschinen anbinden: seine Datenbank wird gleich
   ersetzt.

   Unter dem Ordner liegen die Pfade wie in der Sicherung, also die Ordner der Volumes des alten Hubs —
   bei der Compose-Datei dieser Anleitung etwa `…/maxsedo_maxsedo-data/_data/sicherung/hub.db` und
   `…/maxsedo_maxsedo-env/_data/tls/`. Welche genau, nennt die erste Zeile des Sicherungslaufs.
3. **Den Hub stoppen:** im Ordner der Compose-Datei `sudo docker compose stop`. Beim Stoppen
   schreibt er seine Datenbank zurück.
4. **Die Dateien einsetzen.** Die Ordner der Volumes nennt
   `sudo docker volume inspect maxsedo_maxsedo-data maxsedo_maxsedo-env --format '{{.Mountpoint}}'`.
   - `hub.db` aus `…/sicherung/` nach `<maxsedo-data>/hub.db` (ersetzt die neue). Nach dem
     Stoppen liegt dort nur `hub.db`; liegen doch `hub.db-wal` oder `hub.db-shm` daneben, gehören
     sie zur neuen Datenbank und kommen weg.
   - den Ordner `tls/` nach `<maxsedo-env>/tls/` (ersetzt CA und Zertifikat der neuen Installation);
   - den Wert hinter `MAXSEDO_SECRET_KEY=` aus Teil 2 des Dokuments als einzige Zeile in
     `<maxsedo-env>/secret.key` (64 Zeichen 0–9 und a–f):
     `sudo install -o 1000 -g 1000 -m 600 /dev/stdin <maxsedo-env>/secret.key`, den Wert einfügen,
     Enter, dann Strg+D — so steht er in keiner Befehlszeile.

   Der Hub läuft im Container als Benutzer `node` (Kennung 1000): jede Datei braucht diesen
   Besitzer. `sudo cp -a` behält ihn aus der Sicherung; einen Schlüssel, den root besitzt, liest der Hub
   nicht und startet nicht.
5. **Den Hub starten:** `sudo docker compose start`, dann
   `sudo docker compose ps` bis `(healthy)`. Er liest die alte Datenbank mit dem alten Schlüssel;
   Konten, Maschinen, Speicherorte und Schutz sind wieder da, die Agenten verbinden sich mit ihren Tokens.
   Stammt die Datenbank von einer älteren Version als das Image, hebt der Start sie an.

Ohne Schlüsseldatei und ohne Teil 2 des Dokuments ist die gesicherte Datenbank nicht lesbar: dann den
Hub neu einrichten und jede Maschine neu anbinden; die alten Sicherungen holt **Vorhandene Sicherungen
einbinden** zurück. Ohne die alte CA
(`tls/`) müssen alle Maschinen über **Reparieren über SSH …** neu angebunden werden.

Wer den Hub zusätzlich selbst sichert: beide Volumes, getrennt voneinander — `maxsedo-data` mit der
Datenbank und `maxsedo-env` mit `secret.key` und der CA —, bei gestopptem Hub
(`sudo docker compose stop`, danach `start`).

### Den Hub auf eine neue Maschine umziehen
Ab 10.1, ohne eine Maschine neu anzubinden; die Agenten brauchen dafür die Version 10.1.
1. Am bisherigen Hub: **Einstellungen → Hub → Umzug des Hubs → „1. Umzugspaket erstellen“**: eine
   Passphrase (mindestens 12 Zeichen) zweimal eingeben, „Paket herunterladen“. Das Paket enthält
   Datenbank, Schlüssel der Zugangsdaten, CA und Zertifikat, verschlüsselt; ohne Passphrase ist es
   unlesbar.
2. Auf der neuen Maschine den Hub mit dem Installskript einrichten, **kein Konto anlegen**. Auf der
   Einrichtungsseite „Stattdessen einen bisherigen Hub übernehmen (Umzug)“: Einmal-Code aus
   `sudo docker logs maxsedo-hub`, Paket, Passphrase. Ohne Browser:
   `sudo docker exec -i maxsedo-hub node dist/admin/umzug.js ablegen < maxsedo-umzug.paket`, dann
   `sudo docker exec -i maxsedo-hub node dist/admin/umzug.js uebernehmen` und die Passphrase
   eingeben. Der neue Hub startet neu und kennt dieselben Konten, Maschinen und Zugänge.
3. Am bisherigen Hub: **„3. Agenten schicken“** mit der Adresse des neuen Hubs (Name oder IP, auf
   Wunsch `:Port`), einer Frist (1 bis 60 Minuten) und, nur wenn der neue Hub eine eigene CA hat,
   deren PEM. Der bisherige Hub prüft vorher, dass der neue mit seiner Datenbank läuft. Jeder Agent
   probiert den neuen Hub und bleibt dort; gelingt es in der Frist nicht, kehrt er zurück und nennt
   den Grund. Agenten vor 10.1 ziehen nicht um: vorher **Agent-Update**.
4. Wenn alle Maschinen beim neuen Hub stehen: **„Abschließen“**. Danach weist der bisherige Hub
   umgezogene Agenten ab; er kann abgeschaltet werden. Bis dahin ist er der Weg zurück.


## 7. Lizenz
maxsedo ist kostenlos nutzbar, ohne Gewähr; der Quelltext ist nicht offen: [LIZENZ.md](LIZENZ.md).
Die Lizenzen der enthaltenen Software Dritter stehen in [FREMDLIZENZEN.md](FREMDLIZENZEN.md); beide
Dateien liegen auch im Image unter `/app/`.


## 8. Den Hub entfernen
1. Zuerst jede Maschine über **Agent entfernen …** abmelden: das nimmt den Agenten und den Schlüssel des
   Hubs von den Maschinen. Eine Maschine, die übrig bleibt, versucht weiter, ihren Hub zu erreichen.
2. Dann im Ordner der Compose-Datei `sudo docker compose down`.
3. Die Volumes löschen, wenn nichts davon gebraucht wird: `sudo docker volume ls` zeigt sie
   (`maxsedo_maxsedo-data`, `maxsedo_maxsedo-env`); gelöscht wird jedes mit
   `sudo docker volume rm <name>`. Mit ihnen sind Datenbank, Zugänge und CA weg.
