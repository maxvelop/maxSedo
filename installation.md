# maxsedo installieren und Hosts anbinden

maxsedo ist ein Panel für die eigenen Server: ein **Hub** (ein Container mit Oberfläche, API und
Datenbank) und ein **Agent** je angebundenem Host (ein systemd-Dienst unter Linux, ein
Windows-Dienst auf Windows Server). Über den Agenten sieht und steuert der Hub Container, Images,
Netze, Pakete, virtuelle Maschinen und Hardware des Hosts.

Diese Anleitung gilt ab Version 8.10.0. Was sich je Version ändert, steht in
[changelog.md](changelog.md).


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
- Frei: Port 8091 (Oberfläche) und 443 (Agenten, Oberfläche über https). Der Hub lauscht im
  Container außerdem an 80 und leitet dort auf 8091 um; nach außen gibt die Compose-Datei 80 nicht
  frei. Wer `http://<HUB_HOST>` ohne Port öffnen will und 80 frei hat, ergänzt `"80:80"`.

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
5. Es bindet diesen Rechner als ersten Host an: der Agent als systemd-Dienst `maxsedo-agent`
   (Abschnitt 2, „Was maxsedo auf dem Host installiert und ändert" — hier ohne SSH und ohne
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

Der Rechner selbst wird danach in der Oberfläche über **Hosts → + Host anbinden** angebunden
(Abschnitt 2).

### Der Ordner
Der Ort `/srv/docker/maxsedo` ist fest: **Deploy** und der Reiter **Dateien** arbeiten nur mit
Projekten unter `/srv/docker` (Abschnitt 4). Der Hub erscheint dort wie jedes Projekt; seinen
Ordner löscht maxsedo nicht, solange der Container ihn benutzt.

Eigene Ergänzungen — etwa eine feste Adresse und MAC im Docker-Netz — gehören in eine
`compose.override.yml` daneben, nicht in `compose.yml`. Compose liest sie beim Start mit, und der
**Deploy** aus der Oberfläche auch: er nimmt die Dateien, mit denen der Container gestartet wurde.
So bleibt `compose.yml` unverändert und lässt sich mit einer neuen Hauptversion ersetzen; auch eine
bestimmte Version wird dort festgelegt (Abschnitt 4, „Zurück zu einer früheren Version").

Die Agent-Bundles für die Hosts liegen im Image; sie sind von maxsedo signiert, und jeder Host
prüft die Signatur vor einer Installation und vor jedem Update.

### Der erste Start
Der erste Start legt im Volume `maxsedo-env` an, was fehlt:
- den Schlüssel, mit dem gespeicherte SSH-Zugänge verschlüsselt werden (`secret.key`),
- eine eigene CA und das Zertifikat des Hubs für `HUB_HOST` (825 Tage).

Ein späterer Start benutzt sie weiter. Ändert sich `HUB_HOST`, stellt der Hub mit derselben CA ein
neues Zertifikat aus; angebundene Hosts vertrauen der CA und bleiben verbunden. Ebenso erneuert er
das Zertifikat von selbst, bevor es abläuft (ab 60 Tagen Rest, beim Start und einmal am Tag im
Betrieb). Die CA gilt zehn Jahre.

Das Volume `maxsedo-data` trägt die Datenbank. Beide Volumes gehören in die eigene Sicherung,
getrennt voneinander: die Datenbank enthält die verschlüsselten Zugänge, `secret.key` den
Schlüssel dazu.

### Das erste Konto
Solange es kein Konto gibt, nennt der Hub bei jedem Start einen **Einmal-Code**, nur in seinem Log;
das Installskript zeigt ihn am Ende an:

```bash
sudo docker logs maxsedo-hub | grep Einmal-Code
```

`http://<HUB_HOST>:8091` öffnen, Benutzername, Passwort (mindestens 12 Zeichen) und den Code
eingeben. Ohne den Code legt niemand das Konto an, der zufällig zuerst die Seite öffnet.

### Sprache der Oberfläche
Die Oberfläche gibt es auf Deutsch und Englisch (ab 10.1). Gewählt wird im **Kontomenü** unter
„Sprache“; die Wahl gilt für diesen Browser, die Seite lädt dabei neu. Ohne Wahl folgt sie der
Sprache des Browsers: der erste Wunsch, der Deutsch oder Englisch nennt, sonst Englisch. Deutsch
bleiben die Sätze des Protokolls und Meldungen des Hubs, in die ein Wert eingesetzt ist.

### Konten, Rollen und Anmeldung
Weitere Konten legt ein Administrator unter **Einstellungen → Benutzer & Anmeldung** an, je mit einer Rolle:

| Rolle | Darf |
|---|---|
| Leser | den Zustand seiner Hosts sehen; löst nichts aus, ohne Dateiinhalte und Logs |
| Bediener | Hosts, Container, VMs, Pakete und Backup-Läufe bedienen, Terminal, Konsole und Logs; Alarme quittieren und stummschalten |
| Verwalter | dazu „System“ eines Hosts, Units, die Speicherverwaltung, Pools, das XML einer VM, USB- und PCI-Geräte durchreichen, Befehle vor und nach einem Backup, Tags; Alarmregeln, Wartungsfenster und Dienst-Checks seiner Hosts; eine VM zu einem anderen Host ziehen (Verwalter auf beiden); das Protokoll seiner Hosts lesen |
| Administrator | dazu Konten, Gruppen, die Anmeldung (OIDC, Richtlinie), eigener Name und Zertifikat, Benachrichtigungen, Totmannschalter, Syslog, Einstellungen, Hosts anbinden (auch über einen Beitritt) und entfernen, Umzug des Hubs, Backup-Ziele, Registry-Zugänge, Agent-Update in Wellen, das ganze Protokoll |

Was eine Rolle nicht darf, zeigt die Oberfläche nicht an; entschieden wird am Hub.

**Rechte je Host und Gruppe:** ein Konto sieht alle Hosts oder nur eine Auswahl — einzelne Hosts
und Host-Gruppen, je mit einer Rolle bis zu seiner eigenen (**Einstellungen → Benutzer &
Anmeldung**, „Hosts“). Gruppen legt ein Administrator auf der Seite **Hosts** unter „Weitere
Aktionen → Gruppen …“ an; Tags an einem Host dienen nur dem Ordnen und Filtern. Die Auswahl gilt überall: Listen, Live-Daten, Terminal, Backup, Protokoll.
Ein Administrator sieht immer alle Hosts. API-Tokens und Registry-Zugänge lassen sich ebenso auf
Hosts und Gruppen beschränken.

- **Bestätigung:** ein Konto anlegen, eine Rolle oder ein fremdes Passwort ändern, einen zweiten
  Faktor abschalten und ein Konto löschen verlangen vorher noch einmal das eigene Passwort (und,
  wo eingeschaltet, einen Code oder Passkey); ein Konto aus OIDC meldet sich dafür beim Anbieter
  neu an (ein kurzes eigenes Fenster: Pop-ups für den Hub erlauben). Die Bestätigung gilt zehn
  Minuten.
- **Zweiter Faktor:** unter **Einstellungen → Konto** mit einer Authenticator-App (TOTP) oder einem
  Passkey; dazu gibt es zehn Wiederherstellungscodes, je einmal gültig. Wer App, Passkeys und
  Codes verloren hat: `sudo docker exec maxsedo-hub node dist/admin/anmeldung.js 2fa-aus <benutzer>`
  (entfernt App und Passkeys des Kontos).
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
- **Pflicht des zweiten Faktors:** ebenfalls unter **Einstellungen → Benutzer & Anmeldung → Anmeldung**, je Rolle. Ein
  Konto dieser Rolle ohne Faktor kann sich danach nur noch einen einrichten; seine API-Tokens ruhen
  bis dahin.
- **Protokoll** (**Protokoll** in der Navigation): jede Handlung mit Konto, Rolle, Ergebnis und
  Adresse, 365 Tage lang, ab 10.1 als Satz („Container web auf host-a neu gestartet“). Filter nach
  Konto, Host, Art, Ergebnis und Zeitraum, Suche im ganzen Bestand, jeder Eintrag einzeln, Export als
  CSV oder JSON (der Export steht selbst im Protokoll). Administratoren sehen alles, Verwalter die
  Einträge ihrer Hosts.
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
  oder von einem Host), Wartungsfenster und Stummschaltungen. Die bisherigen festen Alarme stehen
  dort als vorgegebene Regeln. Regeln und Checks für ihre Hosts legen Verwalter an; Leser sehen nur.
- **Totmannschalter** (**Einstellungen → Benachrichtigungen → Totmannschalter**): der Hub ruft in einem Takt eine Adresse
  bei healthchecks.io, Uptime Kuma (Push) oder eine eigene auf. Bleibt der Ruf aus, alarmiert der
  fremde Dienst — auch wenn der Hub selbst nicht mehr läuft.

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
   abgewiesen. Die Rolle wird bei jeder Anmeldung neu aus den Gruppen gesetzt.
4. **Verbindung prüfen** holt die Beschreibung und die Schlüssel des Anbieters.

Die Anmeldeseite zeigt dann **Anmelden mit …**. Ein Konto entsteht beim ersten Anmelden oder nach
Ihrer Freigabe; ein lokales Konto mit gleichem Namen wird nie still übernommen — die Anmeldung
erscheint unter „Warten auf Freigabe“, dort **Verknüpfen …**. Über http nur mit „Unverschlüsselt
erlauben“ und nur im eigenen Netz. „Anbieter prüft den zweiten Faktor“ nur setzen, wenn der Anbieter
für diesen Client wirklich einen verlangt. **Nur über OIDC anmelden** nimmt allen außer den
Administratoren die Anmeldung mit Passwort — der Notweg, falls der Anbieter ausfällt.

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

### Die CA auf den eigenen Geräten
Über `http://<HUB_HOST>:8091` läuft die Oberfläche ohne Zertifikat. Für https, und um die
Oberfläche als App zu installieren, muss das Gerät der CA des Hubs vertrauen:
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

Am besten vor jedem weiteren Host umstellen: ein Host, der vorher angebunden wurde, kennt noch die
bisherige Adresse und bekommt dieselbe Änderung mit `wss://192.0.2.193/ws`.

### Verbindungen des Hubs nach außen
Für den Reiter „Abhängigkeiten" eines Containers fragt der Hub über HTTPS die öffentlichen
Register (registry.npmjs.org, pypi.org, proxy.golang.org, index.crates.io, repo.packagist.org,
rubygems.org) nach der neuesten Version und api.osv.dev nach Sicherheitsmeldungen. Gesendet werden
Name und Version der Pakete, nichts über Hosts oder Projekte; Pakete aus einem eigenen Register,
einem Workspace oder git fragt er nicht. Ein eigenes npm-Register erkennt er an der Quelle im
Lockfile und an `.npmrc` oder `.yarnrc.yml` im Projekt; steht es nur in der Konfiguration eines
Benutzers außerhalb des Projekts, sieht er es nicht. Die Dateien wertet der Hub in einem
abgeschotteten Prozess aus, ohne Netz und ohne Zugriff auf seine Daten. Abschalten: der Schalter
„Online-Abfragen" im Reiter Abhängigkeiten eines Containers (gilt für alle). Ohne Weg nach außen
zeigt der Reiter den Stand aus den Lockfiles, die neueste Version als „unbekannt".

Jeder **Agent** fragt für die Update-Prüfung die Registry der Images, mit denen Container auf
seinem Host laufen, nach dem aktuellen Stand des Tags (Docker Hub, ghcr.io und jede andere, die im
Namen eines Images steht). Hat root auf dem Host `docker login` ausgeführt, schickt er diese
Anmeldung an den Anmeldedienst der Registry — nur an `auth.docker.io`, `ghcr.io` oder einen Dienst
auf dem Host der Registry selbst, nie woandershin. Ohne Update-Prüfung: Label
`maxsedo.update=false` am Container.

Nicht der Hub, sondern ein Host lädt beim Anlegen einer VM aus einem Cloud-Image die Summen-Datei
und das Image über HTTPS von cloud.debian.org (Weiterleitung auf einen Spiegel) bzw.
cloud-images.ubuntu.com — nur diese Adressen.

Für ein Backup verbindet sich ein Host mit dem Ziel, das Sie dafür anlegen (Abschnitt 3), und nur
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
Ziele der **Dienst-Checks** des Hubs. Ein Dienst-Check „über einen Host“ geht vom Host aus. Adressen
der Schleife (`127.0.0.1`, `::1`) und seine eigenen nimmt der Hub nicht an, ein Host schon;
Link-Local, Multicast und den Metadaten-Dienst von Clouds (`169.254.169.254`) nimmt keiner an.


## 2. Hosts anbinden

### Unterstützte Systeme
- Linux mit **systemd**, auf **x86_64** oder **aarch64**, mit **glibc ab 2.28**.
- Paketmanager: apt (Debian, Ubuntu), dnf (Fedora, RHEL, Rocky, Alma), zypper (openSUSE, SLES),
  pacman (Arch), apk (Alpine). Unveränderliche Systeme (Fedora Atomic mit rpm-ostree, openSUSE
  MicroOS, NixOS) werden erkannt; ihre Updates zeigt maxsedo nicht an und spielt sie nicht ein.
- Nicht unterstützt: Systeme ohne systemd (Alpine mit OpenRC, Unraid, Synology DSM, QNAP QTS),
  Systeme mit musl statt glibc und TrueNAS (es lässt keine Pakete installieren; die Verbindungsprobe
  sagt das vor der Installation).

### Was der Host braucht
- SSH mit einem Benutzer, der root ist oder sudo hat (mit oder ohne Passwort) — oder, ab 10.1, eine
  Shell als root auf dem Host für den Befehl eines Beitritts („Einen Host ohne SSH anbinden“).
- Der Hub erreicht den Host per SSH (nicht beim Beitritt), der Host den Hub unter
  `https://<HUB_HOST>` (Port 443).

### Anbinden
In der Oberfläche **Hosts → + Host anbinden** (Rolle Administrator): Adresse, Benutzer und Passwort oder Schlüssel
eingeben, **Verbindung testen**. Beim ersten Kontakt zeigt maxsedo den Fingerabdruck des Hostkeys
zum Vergleich; erst nach der Bestätigung läuft etwas.

Der Test zeigt, was der Host hat und was fehlt: Architektur, Paketmanager, die Voraussetzungen des
Agenten mit Version, dazu Docker und libvirt. Dann:
- **Docker mitinstallieren** ist vorgewählt, wenn Docker fehlt — außer auf einem Hypervisor
  (Proxmox VE oder ein Host mit libvirt): Docker setzt die Weiterleitung der Firewall auf DROP und
  kann VMs an einer Bridge vom Netz trennen. Container gehören dort in eine VM.
- **libvirt mitinstallieren** wird angeboten, wenn `/dev/kvm` da ist und die CPU virtualisieren
  kann; es ist nicht vorgewählt.
- **Zugang speichern** ist vorgewählt (siehe unten).

### Einen Host ohne SSH anbinden
Ab 10.1, für Linux und Windows Server.
1. **Einstellungen → Hub → Anbinden mit einem Befehl → „Neuer Beitritt“**: Beschreibung, Gültigkeit, ein Host oder
   mehrere, auf Wunsch Name, Gruppen, Tags und Rollen (Docker, libvirt). „Befehl erzeugen“ verlangt
   Ihr Passwort. Den Befehl sehen Sie nur jetzt. Alternativ: **Hosts → + Host anbinden → „Ein Befehl
   auf dem Host“**.
2. Linux: den Befehl als root oder mit sudo in einer Shell des Hosts ausführen. Er prüft den
   Einstieg an seiner Prüfsumme, holt den Agenten über TLS mit der CA des Hubs und richtet ihn als
   systemd-Dienst ein. Windows Server: den Befehl in PowerShell als Administrator ausführen.
3. Der Host erscheint in der Liste, sobald sich sein Agent meldet. Ein Beitritt endet mit Ablauf,
   Höchstzahl oder „Widerrufen“; schon angebundene Hosts bleiben. Ein Beitritt bindet nur neue
   Hosts an, nie einen, den der Hub schon kennt.
4. **Reparieren** an einem Host ohne gespeicherten SSH-Zugang bietet denselben Weg an: der Befehl
   gilt nur für diesen Host.

Voraussetzung: der Hub hat seine CA (Standard ab dem Installskript). Ohne sie nennt die Oberfläche
das und erzeugt keinen Befehl. Der Befehl trägt ein Token; im Hub liegt nur seine Prüfsumme.

### Was maxsedo auf dem Host installiert und ändert
- **Voraussetzungen**, über den Paketmanager des Hosts, nur was fehlt: systemd und glibc werden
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
    `/etc/maxsedo-agent.env`,
  - `/usr/local/libexec/maxsedo-agent-tausch`, `/etc/systemd/system/maxsedo-agent.service`,
    `/var/lib/maxsedo-agent/`.
- **Der Schlüssel des Hubs** (wenn der Zugang gespeichert wird): eine Zeile
  `ssh-ed25519 … maxsedo-hub <host-id>` in `~/.ssh/authorized_keys` des Anmeldebenutzers.

### Was maxsedo nicht anfasst
- Das Node des Hosts, falls er eines hat: der Agent läuft auf seinem eigenen. Updates des Host-Node
  zeigt der Reiter **Software** wie jedes andere Paket.
- Andere Paketquellen, bestehende Container und Dateien. Ein schon installiertes Docker (auch
  `docker.io` der Distribution) bleibt, wie es ist.
- VMs, die maxsedo nicht angelegt hat: es ändert und löscht sie nur auf Knopfdruck, mit Bestätigung
  (Abschnitt „VMs bearbeiten“); eine Platte löscht es nur, wenn sie im Dialog einzeln angehakt ist.
- Einen zweiten Paketmanager installiert maxsedo nie.

### Der gespeicherte Zugang
Damit **Reparieren** und **Entfernen** auch ohne laufenden Agenten gehen, speichert der Hub einen
Zugang zum Host: nicht das eingegebene Passwort, sondern einen eigenen Schlüssel, den er beim
Anbinden erzeugt und einträgt (siehe oben), verschlüsselt mit `secret.key`. Ein sudo-Passwort wird
nur gespeichert, wenn sudo eines verlangt. Gespeichert wird erst, wenn der Agent sich gemeldet hat
und ein Login mit dem neuen Schlüssel gelungen ist.

### Nach dem Anbinden
Alles Weitere läuft über den Agenten, nicht mehr über SSH. Die Reiter eines Hosts folgen den
Fragen, die man an ihn hat; was es auf dem Host nicht gibt, fehlt:
- **Übersicht** mit Auslastung und Zustand.
- **Container**, **Projekte**, **Images**, **Volumes** und **Docker-Netze** (Netze anlegen,
  unbenutzte löschen, Container verbinden). Fehlt Docker, bieten sie die Installation an. Ein
  Container zeigt unter **Dateien** seinen Projektordner zum Bearbeiten und Deployen.
- **VMs** (Host mit libvirt, unten). Fehlt libvirt auf einem Host, der virtualisieren kann, bietet
  der Reiter die Installation an — kann er es nicht, sagt der Reiter das.
- **System:** Name und Zeit (Hostname, Zeitzone, Zeitabgleich, eigene Zeitserver, die Uhr ohne
  Abgleich stellen), Benutzer und Gruppen (anlegen, sperren, löschen, sudo, SSH-Schlüssel; nie root,
  ein Systemkonto, den Benutzer des Hubs oder das letzte Konto mit sudo) und Prozesse (beenden,
  außer System, Zugang und Agent).
- **Software:** zuerst, was maxsedo auf dem Host braucht und was fehlt — die Voraussetzungen des
  Agenten, die Werkzeuge für die Anzeige und die Rollen Docker und libvirt, je mit
  „Installieren"; ein Werkzeug für eine einzelne Funktion (ReaR und `efibootmgr` für das
  Systemabbild) kommt nur auf diesen Knopf, nie mit „Fehlende installieren“ —, darunter alle
  installierten Pakete mit verfügbarem Update und Quelle.
  Paketquellen hinzufügen (nur über https mit Signaturschlüssel) und entfernen, Pakete halten, der
  Verlauf, und **Automatisch**: Updates melden oder in einem Wartungsfenster installieren (nur
  Sicherheitsupdates oder alle), Neustart nach Bedarf oder geplant — mit Benachrichtigung.
- **Dienste & Aufgaben:** Dienste und Units aller Typen starten, stoppen, neu starten, beim Start
  ein- und ausschalten; Timer und Cron mit Kalender-Assistent und „jetzt ausführen".
- **Netz & Sicherheit:** Schnittstellen (Brücke, VLAN, Bond, Adressen — über netplan, ifupdown,
  NetworkManager oder systemd-networkd), Routen und DNS, die Firewall (ufw, firewalld oder eine
  eigene nftables-Tabelle) und die offenen Ports. Jede Änderung an Netz, Firewall und SSH kehrt nach
  60 s von selbst zurück, wenn Sie sie nicht behalten — und maxsedo sperrt nie den Weg zum Hub und
  zu SSH.
- **Speicher:** Dateisysteme nur auf freien Geräten anlegen, unter `/mnt`, `/media`, `/srv` und
  `/data` einhängen (auf Wunsch dauerhaft), LVM, RAID und ZFS (auch eine Platte ersetzen,
  Eigenschaften, Rollback, Import), NFS- und SMB-Freigaben, Netzlaufwerke einhängen, Swap. Was ein
  Gerät beschreibt oder löscht, verlangt den eingetippten Namen.
- **Hardware:** Datenträger mit Zustand (SMART, Selbsttest), Speichermodule, Board, Netzkarten und
  Geräte.
- **Dateien:** der Datei-Explorer des ganzen Hosts. Geheimnisse wie Schlüssel und Passwörter zeigt
  er nie; Systempfade ändert er nicht, bestehende Dateien unter `/etc` bearbeitet der Administrator.
- **Journal** mit Zeitspanne, Priorität, Unit und Suche, auch zum Herunterladen.
- **Backup** (Abschnitt 3).

Terminal und Logs öffnen sich im Dock unten auf der Seite. Was System, Firewall, Benutzer,
Aufgaben, Paketquellen, Wartung und Dateien ändert, darf nur der Administrator (Agent ab 9.3). Eine
Ausnahme: Richtet ein Bediener das Werkzeug für ein Systemabbild ein, trägt maxsedo unter Debian die
dafür nötige offizielle Paketquelle mit ein (Abschnitt 3).

### VMs und Projekte anlegen
- **VM anlegen** (Reiter **VMs**, Host mit libvirt auf x86_64): ein Assistent in vier Schritten —
  **Quelle** (ein Cloud-Image wie Debian 13 oder Ubuntu 24.04, eine ISO aus einem Pool, im Dialog
  hochgeladen oder von einer https-Adresse geladen, ein vorhandenes Abbild als Import — qcow2, raw,
  VMDK, VHDX, OVA, gewandelt in eine Kopie, das Original bleibt — oder leer mit Netzstart),
  **Profil** (Linux, Windows oder andere: Firmware UEFI, UEFI mit Secure Boot oder BIOS, Bus der
  Platten, Netzkartenmodell, Uhr, TPM 2.0; für Windows die Treiber-CD virtio-win, die der Host von
  ihrer festen Adresse lädt und gegen ihre Summe prüft), **Ressourcen** (vCPU mit CPU-Modus und
  Topologie, Arbeitsspeicher, bis zu acht Platten in beliebigen Pools, Netzkarten an einem Netz
  oder einer Brücke des Hosts, auf Wunsch mit VLAN) und **Prüfen** mit „danach starten". Aus einem
  Cloud-Image richtet cloud-init einen Benutzer mit sudo und deinen öffentlichen SSH-Schlüsseln ein
  — ohne Passwort. Eigene Dateien liegen im Pool `maxsedo` unter `/var/lib/libvirt/maxsedo`. Aus
  einer ISO bedienen Sie den Installer in der grafischen **Konsole** im Browser; der Host öffnet
  dafür nur `127.0.0.1`, kein Port nach außen. Passt eine Platte oder ein Import nicht in seinen
  Pool, sagt es der Assistent vorher.
- Kennt der Host die Adresse der VM, bindet **Als Host anbinden** sie an wie jeden Host, mit
  Adresse und Benutzer vorbelegt; angemeldet wird mit deinem privaten Schlüssel.
- Die VM, in der der Hub selbst läuft, lässt sich in maxsedo nur starten.
- **Löschen** nur ausgeschaltet und ohne Snapshots, mit dem eingetippten Namen, und nie eine VM
  mit **Schutz** oder eine Vorlage, von der ein verknüpfter Klon abhängt. Eine VM, die maxsedo
  angelegt hat, geht samt Definition, Platten, Seed, NVRAM und AppArmor-Profil, wenn keine andere
  VM eine ihrer Platten benutzt; von einer anderen VM gehen die Definition und nur die Platten, die
  Sie anhaken. maxsedo sichert vorher nichts.

### VMs bearbeiten
Ein Klick auf eine VM öffnet ihre Seite (Host mit libvirt und Agent ab 8.11; was ab 9.4 dazukam,
braucht Agent 9.4):
- **Übersicht** mit Zustand, Adressen und der grafischen **Konsole** (noVNC, über den Hub; nur an
  einer laufenden VM): Tastenkombinationen wie Strg+Alt+Entf, Text als Tastendruck einfügen,
  Skalierung, Vollbild, „Nur ansehen“ und ein eigenes Fenster. Reißt die Verbindung ab — etwa
  weil der Agent des Hosts neu startet —, verbindet die Konsole ab 10.8 von selbst neu (bis zu
  achtmal, in wachsenden Abständen).
- **Die VM als Host:** ist die VM selbst als Host angebunden, steht ihre Konsole ab 10.8 auch auf
  ihrer Host-Seite, als Reiter **Konsole (Bildschirm)** — so bleibt etwa ein
  Neustart des Hosts im Blick. Zugeordnet wird über die MAC-Adresse ihrer Netzkarte. Ein
  Windows-Gast mit Agent zeigt auf der Seite der VM dazu **Remote-Desktop**. Die Konsole ist der
  Bildschirm der VM: Sie geht auch beim Start, ohne Netzwerk und wenn das Betriebssystem nicht mehr
  reagiert. Remote-Desktop ist eine Anmeldung am laufenden Windows.
- **Schalten:** starten, herunterfahren (auf Wunsch mit Frist, danach hart aus), neu starten,
  Reset, pausieren und fortsetzen, **Speichern** (der Zustand auf die Platte, die VM ist aus und
  kehrt beim Start dorthin zurück), ausschalten.
- **Hardware:** vCPU samt CPU-Modus und Topologie, Arbeitsspeicher, Platten (neu, aus einem Pool,
  vergrößern, Bus, in einen anderen Pool **verschieben** — auch im Betrieb), Netzkarten an Netz
  oder Brücke mit VLAN, Firmware und Secure Boot, TPM, Uhr und Enlightenments, CD-Laufwerk,
  Bootreihenfolge, Autostart, USB- und PCI-Geräte durchreichen (ein Gerät, das der Host selbst
  benutzt — eine eingehängte Platte, auch in einem ZFS-Pool, eine Netzkarte in Betrieb, die Grafik
  der Konsole —, sperrt maxsedo). Ein Volume hängt mit dem Format seines Namens ein (`.qcow2`
  qcow2, sonst raw); VMDK und VHDX kommen über den Import. Was nur ausgeschaltet geht, sagt der
  Dialog. Während eine VM geklont wird, nimmt sie keine Änderung an.
- **Optionen:** **Schutz** (kein Löschen, kein Zurücksetzen oder Löschen von Snapshots;
  Ausschalten bleibt), **Startreihenfolge** beim Hochfahren des Hosts mit Wartezeit,
  **Umbenennen** und **Vorlage**.
- **Snapshots:** anlegen, zurücksetzen (mit dem eingetippten Namen; der Stand danach ist weg) und
  löschen — als interne Snapshots in qcow2; eine VM mit einer Platte in einem anderen Format
  bekommt keine, die Seite nennt den Grund. Ein Snapshot liegt in den Platten der VM und ersetzt
  keine Sicherung (Abschnitt „Pläne“). Eine UEFI-NVRAM als Rohdatei stellt „NVRAM umstellen“
  (ausgeschaltet) auf qcow2 um.
- **Klonen**, ausgeschaltet; der Klon bekommt neue MAC-Adressen. Von einer **Vorlage** auch als
  **verknüpfter Klon**: seine Platten sind schlanke Schichten über denen der Vorlage. Eine Vorlage
  startet nicht und bekommt keine Snapshots und keine größere Platte; „Vorlage“ aufheben geht erst,
  wenn kein verknüpfter Klon mehr an ihr hängt.
- **XML:** die Definition im Editor, gespeichert erst nach der Prüfung durch libvirt. Neu
  hinzukommen darf nur, was auch der Reiter **Hardware** zuließe: keine Einträge im Namensraum
  qemu, Platten aus einem Pool oder eine freie ganze Platte des Hosts, Geräte, die der Host nicht
  benutzt.
- Der Reiter **VMs** des Hosts führt daneben **Netze** (NAT, isoliert, an einer Bridge des Hosts;
  bearbeiten: DHCP-Bereich und feste Adressen) und **Speicher** (Pools in einem leeren Ordner, als
  Administrator auch auf NFS, einer Volume Group von LVM oder einem ZFS-Dataset; Volumes, ISO von
  einer https-Adresse laden oder hochladen — ein raw-Abbild, das sich am Kopf als anderes Format
  zeigt, weist maxsedo ab). Gelöscht wird nur, was keine VM nennt; ein Pool wird nur aus libvirt
  entfernt, seine Dateien bleiben.
- **Projekt anlegen** (Container): ein Ordner `/srv/docker/<name>` mit einer `compose.yaml`,
  angelegt als Besitzer von `/srv/docker`, nach einer Prüfung durch `docker compose config`; ein
  bestehender Ordner wird nie überschrieben — gibt es ihn schon und benutzt ihn kein Container,
bietet der Dialog an, ihn zu ersetzen. Danach auf Wunsch der Deploy. Eine `env_file` braucht
beim Anlegen `required: false`. Weitere Dateien kommen
  im Reiter **Dateien** des Containers dazu; entfernt wird ein Projekt über seine Container und
  „Ordner löschen".

### VMs zu einem anderen Host ziehen
Ab 10.1, zwischen Hosts mit libvirt und zwischen Windows Servern mit Hyper-V; beide Hosts brauchen
den Agenten 10.1 (Linux dazu `qemu-img` und `qemu-storage-daemon`, wie für das Sichern von VMs als
Ganzes), und Sie die Rolle Verwalter auf beiden.
- An einer **ausgeschalteten** VM: **„Zu anderem Host …“** — kopieren oder verschieben, mit
  Vorschau: Platz im Ziel-Pool und ob der Name frei ist, Netze je Netzkarte, Maschinentyp und
  CPU-Modell (mit angebotener Anpassung), Firmware und TPM, durchgereichte Geräte (werden entfernt),
  Snapshots, Autostart. Bei libvirt ist das Ziel ein Pool in einem Verzeichnis.
- Es geht alles mit: jede Platte, NVRAM, der Zustand des TPM und die Definition. Die Daten gehen über
  den Hub, leere Bereiche bleiben leer, jede Platte wird am Ziel an ihrer Prüfsumme geprüft; erst
  danach legt das Ziel die VM an. Fortschritt an der VM und unter **VMs → Migrationen**; Abbrechen
  geht jederzeit, beide Seiten räumen dann ab, was der Lauf anlegte.
- **Kopieren** lässt die Quelle stehen; die Kopie bekommt eine neue UUID und neue MAC-Adressen (auf
  Wunsch die alten). **Verschieben** behält UUID und MAC und löscht die Quelle mit dem eingetippten
  Namen erst nach geprüfter Ankunft, und nur, wenn sie sich seither nicht geändert hat.
- **Snapshots:** Verschieben nur ohne; Kopieren auf Wunsch mit „zusammenführen“ (der heutige Stand
  als eine Platte, am Ziel ohne Snapshots). Hyper-V mit vTPM: die Schlüssel des Wächters gehen nur
  mit, wenn Sie es ausdrücklich wählen.

### Host bearbeiten
**Bearbeiten** auf der Seite des Hosts: Name; SSH-Zugang neu hinterlegen (gespeichert erst nach
gelungener Verbindung zu genau diesem Host) oder löschen; den Hostkey ansehen und vergessen (nach
dem Neuaufsetzen des Hosts); ein neues Agent-Token ausstellen.

### Reparieren und Entfernen
- **Reparieren** installiert den Agenten über SSH neu, mit dem gespeicherten Zugang oder einem
  eingegebenen; ab 10.1 ohne SSH über einen Befehl auf dem Host („Einen Host ohne SSH anbinden“).
  Für einen Host, dessen Agent nicht mehr läuft.
- **Host entfernen** startet auf dem Host die Deinstallation des Agenten; der Host meldet sich danach
  selbst ab, und der Hub nimmt den Schlüssel des Hubs aus `authorized_keys`.
- Was nach dem Entfernen bleibt: Voraussetzungen, Docker und libvirt samt Containern und VMs, die
  Paketquelle von Docker. maxsedo deinstalliert keine Rollen: der Weg zurück ginge über die
  Container und VMs des Hosts.

### Windows als Host (Server ab 9.0, Windows 10 und 11 ab 9.5)
Ein Windows-Rechner wird angebunden wie ein Linux-Host: **+ Host anbinden**, Adresse, Benutzer,
Passwort oder Schlüssel. maxsedo erkennt Windows an der Antwort des Hosts. Ein Windows Server lässt
sich ab 10.1 auch ohne SSH anbinden („Einen Host ohne SSH anbinden“); dafür braucht er den
OpenSSH-Server unten nicht.

**Was der Host braucht**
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

- Der Host erreicht den Hub unter `https://<HUB_HOST>` (Port 443).

**Was maxsedo installiert:** den Windows-Dienst `maxsedo-agent` (Konto LocalSystem) mit seinem
Programm unter `C:\Program Files\maxsedo-agent\` — es wird auf dem Host aus der Quelle im
signierten Bundle übersetzt (.NET Framework 4, Teil von Windows Server) — und seine Daten unter
`C:\ProgramData\maxsedo-agent\`, lesbar nur für SYSTEM und Administratoren. Der Schlüssel des Hubs
steht in `C:\ProgramData\ssh\administrators_authorized_keys`. Voraussetzungen, Docker und libvirt
gibt es auf Windows nicht.

**Was Sie danach sehen und tun können** — dieselben Reiter wie unter Linux, mit den Wörtern von
Windows:
- **Übersicht** und **Hardware**: Auslastung, Prozessor, Speichermodule, Platten mit Zustand,
  Laufwerke, Netzkarten. Ab Agent 9.5 dazu Edition und Build, Aktivierung, Domäne oder
  Arbeitsgruppe, Zeitquelle, warum Windows einen Neustart verlangt, Microsoft Defender, BitLocker je
  Laufwerk (nur Zustand und Art der Schutzvorrichtung, nie ein Schlüssel) und der Remote-Desktop.
- **System:** Name und Zeit (mit `w32time`; auf einem Domänenmitglied gibt die Domäne die Zeit),
  lokale Benutzer und Gruppen (nie das Konto des Hubs oder das letzte aktive Mitglied der
  Administratoren), Prozesse.
- **Updates & Rollen:** ausstehende Windows-Updates suchen und installieren (alle oder einzelne),
  Rollen und Features hinzufügen und entfernen — mit einer Vorschau, was dazukommt oder mitgeht; was
  Windows und maxsedo selbst brauchen (.NET, PowerShell), lässt sich nicht entfernen —, dazu die
  installierten Programme. Ab Agent 9.5: die Rollen als Baum, Capabilities (Features on Demand),
  auf Windows 10 und 11 die optionalen Features, Programme über winget (für alle Benutzer); unter
  „Richtlinie und Verlauf“, was eine Gruppenrichtlinie für Windows Update vorgibt (WSUS,
  Automatik, Zeitplan, Aufschub), die Update-Dienste, der Verlauf und ausgeblendete Updates
  (ausblenden in der Liste, einblenden dort). Die Wartung im Fenster (System → Wartung) installiert
  Windows-Updates nur, wenn keine Richtlinie selbst installiert — sie stünden sonst gegeneinander.
- **Dienste & geplante Aufgaben:** alle Windows-Dienste mit Zustand und Starttyp; starten, stoppen,
  neu starten, den Starttyp setzen — Automatisch, Automatisch (verzögert), Manuell, Deaktiviert (nie
  den Dienst von maxsedo selbst). Stoppen, Neustart und Deaktivieren warten, bis ein Lauf auf dem
  Host (Update, Backup) fertig ist. Geplante Aufgaben anlegen (im Ordner `\maxsedo\`), ausführen,
  ein- und ausschalten.
- **Netz & Sicherheit:** Netzkarten und Adressen, Routen und DNS, die Windows-Firewall (mit
  Rückkehr nach 60 s wie unter Linux) und die offenen Ports. Ab Agent 9.5 lässt sich jede Netzkarte
  bearbeiten — IPv4 und IPv6 (DHCP oder statisch), DNS-Server, DNS-Suffix, MTU und Routen —, ebenso
  mit Rückkehr nach 60 s ohne „Behalten“.
- **Speicher** (Agent 9.5): Datenträger mit Partitionen und Volumes — initialisieren (GPT oder MBR),
  online und offline schalten, leeren, Partitionen anlegen, formatieren (NTFS, ReFS, exFAT, FAT32),
  vergrößern und verkleinern in den Grenzen, die Windows nennt, Bezeichnung und Laufwerksbuchstabe,
  löschen —, Speicherpools mit virtuellen Datenträgern (einfach, Spiegel, Parität) und
  SMB-Freigaben mit Rechten je Konto, auf Wahl mit den Rechten im Dateisystem, zugriffsbasierter
  Aufzählung, Verschlüsselung, Offline-Verfügbarkeit und einer Grenze der Verbindungen; dazu die
  Einstellungen des SMB-Servers (Signieren, Verschlüsseln; SMB 1 bleibt aus). Was das System trägt
  (Datenträger von Windows, Auslagerungsdatei, Speicherorte von Hyper-V, eine benutzte Freigabe),
  lässt sich nicht löschen oder formatieren; was ein Gerät leert, verlangt den eingetippten Namen.
- **Dateien** und die **Ereignisanzeige** (Kanal, Stufe, ID, Suche, Herunterladen). Das
  **Terminal** im Dock ist PowerShell in einem echten Pseudo-Terminal von Windows (ConPTY, ab
  Windows Server 2019 und Windows 10 1809) — Pfeiltasten, Vervollständigung, Strg+C, Editoren und
  Rückfragen wie an der Konsole; das kleine Hilfsprogramm dafür übersetzt der Host beim ersten
  Öffnen selbst (einige Sekunden). Ohne ConPTY läuft das Terminal zeilenweise und nennt den Grund.
  An Windows Server 2019 verschluckt die Eingabezeile von PowerShell (PSReadLine 2.0.0) ein
  eingegebenes „€“; in `cmd` oder nach `Remove-Module PSReadLine` kommt es an.
- **Remote-Desktop (Anmeldung)** (Agent 9.5): der Desktop des Hosts im Browser, angemeldet mit einem
  Windows-Konto, das sich per Remote-Desktop anmelden darf; die Anmeldung geht vom Browser zum Host,
  der Hub sieht kein Passwort. maxsedo verbindet über den Agenten am Host selbst — die Firewall darf
  RDP aus dem Netz gesperrt lassen. Zwischenablage, Tastenkombinationen, die Auflösung nach der
  Größe des Fensters, Vollbild und ein eigenes Fenster. Der Stand (an, Anmeldung auf Netzwerkebene,
  Port, Firewall, Gruppenrichtlinie) steht darüber; ein Administrator schaltet ihn dort ein und aus —
  nie gegen eine Gruppenrichtlinie. Über http gilt dasselbe wie bei der Konsole einer Hyper-V-VM.
- **VMs** (mit der Rolle Hyper-V): starten, herunterfahren, neu starten, Reset, pausieren,
  **Speichern**, ausschalten; anlegen mit dem Assistenten (Generation 1 oder 2, Secure Boot für
  Windows oder Linux, TPM, dynamischer Speicher mit Grenzen, mehrere Platten, Switch mit VLAN,
  ISO, Prüfpunkt-Typ, Startverhalten, „danach starten"; eine vorhandene VHDX oder VHD an Ort und
  Stelle nur als Administrator); ändern (Prozessoren, Speicher, Autostart, DVD, Netzkarten über
  ihre Kennung, Platten hinzufügen oder vergrößern, Integrationsdienste, Prüfpunkt-Typ, TPM,
  **Schutz**, Umbenennen, Konfigurationsversion heben — ohne Weg zurück, mit dem eingetippten
  Namen); Prüfpunkte anlegen, zurücksetzen (mit dem eingetippten Namen) und löschen; löschen nur
  ausgeschaltet, ohne Prüfpunkte und mit dem eingetippten Namen — von den Platten nur die
  angehakten. Virtuelle Switches anlegen und einen ohne VM löschen. Ab 10.1 eine ausgeschaltete VM
  auf einen anderen Windows Server kopieren oder verschieben („VMs zu einem anderen Host ziehen“).
- **Konsole einer Hyper-V-VM** im Browser wie VMConnect (Agent 9.4): angemeldet wird mit einem
  Windows-Konto mit Rechten an Hyper-V; die Anmeldung geht vom Browser zum Host, der Hub sieht kein
  Passwort. Wählbar sind der Bildschirm (auch BIOS und Installer) und die erweiterte Sitzung eines
  Windows-Gasts mit Zwischenablage. Über http geht die Anmeldung unverschlüsselt durchs Netz — die
  Oberfläche sagt es und verbindet nur nach Ihrem ausdrücklichen Ja; sicher ist https.
- **Backup** (Abschnitt 3).
- **Neu starten** und **Host entfernen** wie bei Linux; das Entfernen nimmt Dienst, Programm und
  Daten des Agenten restlos weg.


## 3. Backup
maxsedo sichert Hosts und Container mit [restic](https://restic.net): dedupliziert, je Lauf ein
Stand, aus dem sich alles oder ein Teil zurückholen lässt, auf Wunsch mit einem Passwort geschützt. restic bringt der Agent mit,
ab Agent 9.6 auch [rclone](https://rclone.org) für SMB und Google Drive; auf dem
Host wird nichts installiert. Für ein Ziel über SFTP braucht der Host den SSH-Client (`ssh` und
`ssh-keyscan`; Paket `openssh-client` bzw. `openssh-clients`).

Unter **Backup** stehen fünf Reiter: **Übersicht** (welcher Host ist geschützt?), **Pläne** (was wird
wann wohin gesichert), **Wiederherstellen** (alle Sicherungen über alle Ziele), **Verlauf** (was
geschah) und **Ziele** (der Speicher). Am Host hat der Reiter **Backup** dieselben Bereiche ohne die
Übersicht.

Wer was darf:
- **Leser** sieht Übersicht, Pläne, Stände, Verlauf und den Wochenbericht.
- **Bediener** legt Pläne an, startet Läufe, holt zurück und sieht den Ordnerbaum eines Hosts.
- **Administrator** legt Ziele an und ändert sie, legt den Plan „maxsedo selbst“ an, trägt eine neue
  Ping-Adresse ein, lädt aus einem Stand herunter, erneuert Schlüssel, bindet Repositorys ein, holt
  das Notfall-Kit und sendet den Wochenbericht von Hand.

### Ziele
Ein Ziel ist der Speicher, auf den gesichert wird. Es wird einmal angelegt (**Backup → Ziele**)
und gilt für alle Hosts; jeder Host bekommt dort sein eigenes Repository in einem Ordner mit
seiner Kennung.

| Speicher | Wofür |
|---|---|
| SMB | eine Freigabe von Windows, Samba oder einem NAS (Synology, QNAP) mit eigenem Benutzer, ohne sie am Host einzuhängen; für Linux- und Windows-Hosts gleich |
| SFTP | ein anderer Linux-Server, ein NAS, eine Storage Box |
| restic-REST-Server | ein [restic-REST-Server](https://github.com/restic/rest-server), auch mit eigener CA; auf Wunsch nur anhängend |
| Datenträger | eine USB-Platte, eine zweite Platte oder ein eingehängtes Netzlaufwerk (NFS, SMB) am Host |
| Amazon (AWS) S3 | ein Bucket bei Amazon Web Services |
| Google Drive | ein Ordner im eigenen Drive oder in einer geteilten Ablage |
| Backblaze B2 | ein Bucket bei Backblaze (Auswahl von Bucket und Ordner ab Agent 10.8) |
| OneDrive | ein Ordner im persönlichen OneDrive, im OneDrive einer Organisation oder in einer SharePoint-Bibliothek (ab 10.9 wieder) |

**Ziel anlegen** bietet diese acht an. WebDAV, S3 an einem eigenen Endpunkt (MinIO, Wasabi und
andere) und die freie restic-Adresse (Azure Blob, Google Cloud Storage, Swift) legt es seit 10.8
nicht mehr an; ein Ziel, das es so schon gibt, sichert weiter und lässt sich bearbeiten.

**Ziel anlegen** führt in fünf Schritten (ab 10.6), für jeden Speicher gleich:

1. **Speicher:** den Speicher als Karte wählen und dem Ziel einen Namen geben.
2. **Verbinden:** Adresse und Zugang eingeben und **Verbinden** wählen. Ein Host prüft, ob der
   Speicher antwortet und den Zugang annimmt — erst danach geht es weiter. Welcher Host das ist,
   wählt maxsedo selbst (im Reiter eines Hosts dieser, sonst der Host, auf dem maxsedo läuft);
   scheitert die Verbindung, lässt sich von einem anderen Host aus verbinden oder ohne Prüfung
   fortfahren. Die Verbindung zu prüfen braucht einen Host mit Agent 10.4 oder neuer.
3. **Ordner:** den Ordner am verbundenen Speicher auswählen statt eintippen — bei Amazon S3 und
   Backblaze B2 zuerst die Buckets, bei SMB die Freigaben, bei SFTP die Ordner; ein neuer
   Unterordner lässt sich dabei gleich benennen. Gelesen werden nur Namen von Ordnern, am Speicher
   ändert sich nichts. Bei „Datenträger“ zeigt die Auswahl die Ordner des Hosts. Ein REST-Server
   nennt seinen Ort in der Adresse und hat diesen Schritt nicht.
4. **Verschlüsselung:** freiwillig und in der Vorgabe aus (ab 10.8). Mit dem Haken „Sicherungen
   mit einem Passwort verschlüsseln“ geben Sie das Passwort des Ziels zweimal ein. Unter **Erweitert**
   stehen „Alte Sicherungen entfernen“ und die Bandbreite; beide haben eine Vorgabe, die für die
   meisten Speicher passt.
5. **Prüfen:** die Zusammenfassung, dann **Anlegen**. Danach prüft ein Host das Ziel, und **Plan
   anlegen** führt gleich weiter.

Ziele stehen auf der Seite **Backup** und im Reiter **Backup** jedes Hosts; sie gelten für alle
Hosts.

Was am Speicher einzurichten ist — Platzhalter in spitzen Klammern ersetzen Sie:

| Speicher | Als | Am Speicher einzurichten |
|---|---|---|
| Hetzner Storage Box — SFTP (empfohlen) | SFTP, Port 23 | im Robot „SSH-Support" einschalten. Ein Unterkonto: Rechner und Benutzer `<uXXXXX>-sub<N>`, es sieht nur seinen Ordner |
| Hetzner Storage Box — SMB | SMB, Port 445 | im Robot „Samba/CIFS-Unterstützung" einschalten; die Freigabe heißt `backup`, bei einem Unterkonto `<uXXXXX>-sub<N>` |
| Synology (DSM 7.2) — SMB | SMB | Dateidienste → SMB, höchstes Protokoll SMB3; ein eigener Benutzer, der nur in diesen gemeinsamen Ordner schreibt |
| QNAP (QTS) — SFTP | SFTP, Port wie am NAS eingestellt | SFTP am NAS einschalten und dem Benutzer erlauben. Der Ordner liegt unter `/share/<Freigabe>`. Das NAS nimmt keinen Schlüssel von maxsedo an (die SFTP-Sitzung beginnt nicht im Heimatordner des Benutzers): maxsedo meldet sich mit Benutzer und Passwort an (ab 10.7) |
| Synology (DSM 7.2) — SFTP | SFTP, Port 22 | Dateidienste → FTP → SFTP; der Benutzer braucht Schreibrecht und den „Benutzer-Home-Dienst" (für `~/.ssh/authorized_keys`); der Pfad beginnt mit dem gemeinsamen Ordner |
| Synology (DSM 7.2) — restic-REST-Server | REST | im Container Manager `restic/rest-server` mit `--append-only` starten, dann unter „Erweitert“ bei „Alte Sicherungen entfernen“ die Wahl „Nie — der Speicher lässt kein Löschen zu“ — der stärkste Schutz gegen einen übernommenen Host |

Die Angaben zu Hetzner Storage Box und Synology folgen den Anleitungen der Anbieter und sind am
echten Dienst noch nicht gemessen. An einem QNAP ist über SFTP die Anmeldung und die Lage der
Ordner gemessen, eine Sicherung dorthin noch nicht.

- **Nie auf dem System selbst.** Ein Ziel auf dem Datenträger, auf dem das System des Hosts liegt
  (auch eine zweite Partition, ein LVM-Volume oder eine Abbild-Datei darauf), im Arbeitsspeicher,
  auf dem Host selbst über das Netz oder auf dem Rechner, auf dem maxsedo läuft, nimmt maxsedo
  nicht an — das gilt auch für den Rechner eines SMB-Ziels. Lässt sich nicht
  feststellen, worauf ein Pfad liegt, gilt er nicht als Ziel.
- **Nie auf dem Datenträger einer Quelle.** Liegt ein eingehängtes Ziel auf derselben Platte wie
  etwas, das der Lauf sichert (etwa `/mnt/backup` auf `sdb2` und `/data` auf `sdb1`), scheitert der
  Lauf mit diesem Grund — fiele die Platte aus, wären Daten und Sicherung weg. Beim ganzen Host
  zählt das Dateisystem des Ziels selbst nicht: es wird ohne das Ziel mitgesichert.
- **Amazon (AWS) S3:** die Region aus der Liste, dazu Zugriffsschlüssel (Access Key) und geheimer
  Zugriffsschlüssel (Secret Access Key) eines IAM-Benutzers. Das Repository im Bucket legt maxsedo
  beim ersten Lauf an. Fehlt der Bucket, antwortet das Ziel nicht in der Frist, und die Probe sagt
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
- **S3 mit Object Lock:** die Probe (**Prüfen** am Ziel) liest die Sperre des Buckets und urteilt
  gegen „Alte Sicherungen entfernen“:
  - rot: Sperrfrist gewählt, aber der Bucket sperrt nicht (Object Lock lässt sich nur beim Anlegen
    des Buckets einschalten); Object Lock an, aber ohne Standard-Aufbewahrung; die Frist des Buckets
    ist kürzer als die des Ziels;
  - Hinweis: die Frist des Buckets ist länger; der Bucket sperrt, aber maxsedo soll aufbewahren
    (dann „nach Ablauf einer Sperrfrist“ wählen); Modus GOVERNANCE — wer `s3:BypassGovernanceRetention`
    hat, löscht trotzdem; COMPLIANCE ist der Modus dafür.
  - Zum Lesen der Sperre braucht der Zugang `s3:GetBucketObjectLockConfiguration`.
- **SFTP:** Server, Port, Benutzer und einmal dessen Passwort — wie beim Anbinden eines Hosts.
  **Verbinden** zeigt zuerst den Fingerabdruck des Servers; stimmt er mit der Anzeige am Server
  überein (`ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`), bestätigen Sie ihn. Erst danach
  meldet sich maxsedo einmal mit dem Passwort an und trägt den eigenen Schlüssel dieses Ziels in
  `~/.ssh/authorized_keys` des Benutzers ein — angehängt, vorhandene Zeilen bleiben. Das Passwort
  wird nicht gespeichert und geht an keinen Host; künftig melden sich die Hosts mit dem Schlüssel
  an. Diese eine Anmeldung kommt vom Rechner, auf dem maxsedo läuft.
  - **Mit Benutzer und Passwort (ab 10.7):** Lässt sich der Schlüssel nicht hinterlegen — etwa an
    einem QNAP, dessen SFTP-Sitzung nicht im Heimatordner des Benutzers beginnt, oder weil der
    Rechner von maxsedo den Server nicht selbst erreicht —, richtet der Dialog ein neues Ziel von
    sich aus mit Benutzer und Passwort ein und sagt es. Das Passwort wird dann verschlüsselt am Ziel
    gespeichert und geht für jede Sicherung an den Host, der sichert; die Hosts brauchen dafür
    Agent 10.7. Der Fingerabdruck des Servers wird bei jeder Verbindung geprüft, wie mit Schlüssel.
    Ändern Sie später Server, Port oder Benutzer oder bestätigen Sie einen neuen Fingerabdruck,
    geben Sie das Passwort neu ein.
  - Ein bestehendes Ziel mit Schlüssel wechselt nie von selbst: scheitert dort das Hinterlegen,
    zeigt der Dialog die Zeile, und „Dauerhaft mit Benutzer und Passwort anmelden“ ist Ihre Wahl.
    Der Schlüssel des Ziels entfällt damit; zurück zum Schlüssel führt ein neues Ziel.
  - **Schlüssel von Hand:** Wer kein Passwort eingeben oder speichern will („Ohne Passwort
    einrichten“, „Stattdessen einen Schlüssel von Hand eintragen“), bekommt die Zeile von maxsedo
    und trägt sie selbst in `~/.ssh/authorized_keys` des Benutzers ein.
  - Hat maxsedo seine Zeile eingetragen, der Server nimmt sie aber nicht an (Chroot: sie liegt dann
    nicht dort, wo der Server sie liest), meldet sich ein neues Ziel ebenfalls mit Benutzer und
    Passwort an. Den dabei angelegten Ordner `.ssh` im Datenbereich können Sie entfernen.
  - Die Zeile endet auf `maxsedo-backup` und eine Kennung. Sie bleibt am Server, auch wenn Sie den
    Dialog abbrechen oder das Ziel später löschen; entfernen Sie sie dort von Hand.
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
    rclone): ein Ziel bleibt bei der App, mit der es angelegt wurde.
  - Der Hub prüft das Konto und nennt es; das Token zeigt die Oberfläche nie wieder. Erneuert ein
    Host das Token, nimmt der Hub es nur für dasselbe Konto zurück.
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
    später als eine Stunde nach der Anmeldung (dann erneuert der Host das Token).
- **Bandbreite** (am Ziel, ab Agent 9.6): höchstens hoch- und herunterladen, in Mbit/s; leer heißt
  ohne Grenze. Ein älterer Agent lässt die Grenze aus.
- **Datenträger:** maxsedo hängt nichts ein und legt den Ordner nicht an. Ist der
  Datenträger nicht eingehängt, scheitert der Lauf mit diesem Grund, statt auf die Systemplatte zu
  schreiben.
- **Passwort des Ziels** (freiwillig ab 10.8): damit ist jede Sicherung so verschlüsselt, dass sie
  nur mit diesem Passwort lesbar ist. maxsedo speichert es verschlüsselt (mit `secret.key`) und
  zeigt es in der Oberfläche nie wieder an; das Notfall-Kit (unten) trägt es. Liegen auf einem Ziel
  schon Repositorys mit abgeleitetem Passwort, lässt es sich nicht mehr ändern, setzen oder
  entfernen — dafür ein neues Ziel anlegen.
- **Ohne Passwort** sind die Sicherungen nicht geschützt: wer an den Speicher kommt und die Kennung
  des Hosts kennt (sie ist der Name des Ordners), kann sie mit dem Aufruf unter „Ohne maxsedo
  zurückholen“ lesen. Die Liste der Ziele sagt es je Ziel. Für einen Speicher außer Haus oder einen,
  den andere mitbenutzen, setzen Sie ein Passwort. Der Plan „maxsedo selbst“ verlangt ein Ziel mit
  Passwort: in seinem Stand liegen die Datenbank und der Schlüssel der CA.
- **Je Host ein eigenes Passwort:** aus dem Passwort des Ziels leitet maxsedo für jeden Host das
  Passwort seines Repositorys ab. Ein Host bekommt nur dieses; die Sicherung eines anderen Hosts
  kann er damit nicht lesen.
- **Was das nicht verhindert:** den Zugang zum Speicher (SFTP-Schlüssel oder -Passwort, S3-Kennung, SMB-Benutzer,
  Anmeldung bei Google) benutzen alle Hosts eines Ziels. Wer einen Host übernimmt,
  kann damit löschen, was dieser Zugang löschen darf — auch die Sicherungen anderer Hosts. Dagegen
  hilft nur der Speicher: ein REST-Server mit `--append-only`, Object Lock bei S3, File Lock bei
  B2, ein WORM-Ordner oder Snapshots des NAS, oder je Host ein eigenes Ziel mit eigenem Zugang.
- **Alte Sicherungen entfernen** (unter „Erweitert“) sagt maxsedo, was der Speicher zulässt:
  - **maxsedo, nach der Aufbewahrung des Plans** (Vorgabe): die Aufbewahrung der Pläne vergisst
    alte Stände am Ziel.
  - **Nie — der Speicher lässt kein Löschen zu:** für einen Speicher, der nichts löschen lässt (REST-Server
    mit `--append-only`, ein WORM-Ordner des NAS, ein Zugang nur zum Schreiben). maxsedo vergisst
    dort nie etwas; die Aufbewahrung macht der Speicher oder sein Verwalter. **Vergessen**,
    **Festhalten** und **Schlüssel erneuern** sind aus.
  - **maxsedo, nach Ablauf einer Sperrfrist am Speicher** (1 bis 3650 Tage): der Speicher hält jede Datei
    n Tage und merkt ein Löschen darin nur vor (S3 Object Lock, B2 File Lock). maxsedo vergisst nur
    Stände, die älter sind als die Frist und ein Tag dazu (der Speicher sperrt ab dem Hochladen,
    nicht ab dem Beginn eines Stands); den Platz alter Versionen gibt eine Regel des Speichers frei.
    Ein Speicher, der das Löschen ablehnt, nimmt nur an — `restic prune` ersetzt auch frische
    Index-Dateien. **Schlüssel erneuern** ist aus: den alten Schlüssel ließe der Speicher nicht
    löschen.

### Pläne
Ein Plan sagt, was auf welchem Host wohin gesichert wird, wann, und wie lange die Stände bleiben.

Ein **Stand** ist das Ergebnis einer gelungenen Sicherung: die Daten, wie sie zu diesem Zeitpunkt
waren. Übertragen wird nur, was sich seit dem letzten Stand geändert hat; trotzdem lässt sich jeder
Stand vollständig wiederherstellen. Die Stände eines Hosts stehen im Reiter **Wiederherstellen**.

**Welcher Plan wofür** (ab 10.13 mit diesen Namen):

| Was nach einem Ausfall wieder da sein soll | Umfang des Plans | Nicht enthalten |
|---|---|---|
| Eine Anwendung in Docker mit ihren Daten und Datenbanken | **Docker-Anwendungen** | Betriebssystem, Dateien außerhalb der Container |
| Eine virtuelle Maschine | **Virtuelle Maschinen** (Plan am Host, auf dem sie läuft) | der Host selbst; VMs, die nicht gewählt sind |
| Einzelne Ordner, etwa eine Freigabe | **Ausgewählte Ordner** | alles andere |
| Irgendeine Datei des Hosts | **Alle Dateien des Hosts** | Partitionen und Startbereich: Mit diesen Dateien allein startet keine Maschine |
| Die startfähige Maschine auf leerer Hardware | **Ganze Maschine (Systemabbild)** | Platten von VMs; unter Windows Laufwerke, die Windows nicht zum Starten braucht (etwa `D:`); unter Linux Datenträger unter `/mnt` und `/media` |
| maxsedo mit Hosts, Plänen und Konten | **maxsedo selbst** | der Schlüssel aus dem Notfall-Kit |

Ein Plan sichert genau eine dieser Arten; für einen Host lassen sich mehrere Pläne anlegen. Für einen
physischen Docker-Host sind das zum Beispiel „Docker-Anwendungen“ jede Nacht und „Ganze Maschine
(Systemabbild)“ jede Woche.

**Plan anlegen** führt in sechs Schritten (ab 10.13):

1. **Umfang:** der Host und die Art der Sicherung. Vorgewählt ist nichts. maxsedo kennzeichnet eine
   Art als **Empfohlen** und nennt den Grund, etwa Container, die in keinem Zeitplan sind. Unter der
   Wahl steht, was enthalten ist, was nicht, und wie es zurückkommt.
2. **Auswahl:** die Projekte, VMs oder Ordner, dazu **Ausnahmen** und die Schätzung der Größe. Bei
   Docker-Anwendungen nennt maxsedo die Datenbanken, die es in Ihrer Auswahl erkennt.
3. **Ziel:** eines der Ziele, oder von hier aus ein neues anlegen; auf Wahl eine zweite Kopie an
   einem anderen Ziel.
4. **Zeitplan:** wann gesichert wird, und was währenddessen geschieht: Der Host läuft weiter;
   Container laufen weiter, werden kurz angehalten oder beendet und neu gestartet, wie Sie es
   wählen (unten, „Wie gelesen wird“).
5. **Aufbewahrung:** wie lange Stände bleiben — **Standard** (7 Tage, 4 Wochen, 12 Monate), **Kurz**
   (7 Tage, 4 Wochen), **Lang** (14 Tage, 8 Wochen, 24 Monate, 5 Jahre), **Alles behalten** oder
   **Eigene** Stufen. Unter **Erweitert**: Prüfung des Repositorys, Probe-Wiederherstellung,
   Wartungsfenster, Befehle vor und nach dem Lauf, Totmann-Ping.
6. **Prüfen:** der Name (ein Vorschlag aus Host und Umfang), die Zusammenfassung mit dem, was nicht
   enthalten ist, und was auf diesem Host danach weiterhin ohne Zeitplan ist; auf Wahl „Nach dem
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
  Update. Er liegt auf demselben Host wie die VM und geht mit ihm verloren. Er ersetzt keinen Plan.
- **WindowsImageBackup:** der Ordner, in dem Windows Server ein Systemabbild ablegt. maxsedo überträgt
  ihn bei jeder Sicherung an das Ziel und entfernt ihn vom Host. Im Notfall holt **Systemabbild
  holen** ihn zurück („Ein Windows-Host auf leere oder neue Hardware“).

Dazu im Schritt „Auswahl“:
- **Ordnerbaum:** Ordner und Ausschlüsse wählt man im Baum des Hosts (höchstens 2000 Einträge je
  Ordner); `/proc` und `/sys` zeigt er nicht.
- **Größe schätzen:** der Host zählt nach den Regeln, mit denen restic liest (Ausschlüsse,
  Cache-Ordner mit `CACHEDIR.TAG`, beim ganzen Host die Grenze des Dateisystems), höchstens 45 s
  und 5 000 000 Einträge, und nennt die zwölf größten Ordner. Gezählt wird vor Deduplizierung und
  Kompression; harte Links einmal. Den Plan „maxsedo selbst“ schätzt er nicht.

Der Umfang:
- **Alle Dateien des Hosts** (bis 10.12 „Der ganze Host“): die Systemwurzel und jeder Datenträger mit
  Daten. Nie dabei sind `/proc`, `/sys`, `/dev`, `/run` und das Ziel selbst; die Vorgabe der Ausschlüsse lässt weg, was sich neu
  erzeugen lässt (Wegwerf-Ordner, die Schichten von Docker, Platten virtueller Maschinen) und ist
  änderbar. Docker-Volumes bleiben in der Sicherung. Was ein Container außerhalb seiner Volumes
  geschrieben hat, liegt in den Schichten — das sichert ein Plan für Container.
- **Ausgewählte Ordner:** gewählte Ordner und Dateien, höchstens 50.
- **Docker-Anwendungen:** je Container sein Projektordner, seine Volumes und eingehängten Ordner, seine
  Beschreibung (`docker inspect`) und seine schreibbare Schicht. Nutzt Docker den Image-Store von
  containerd (die Vorgabe ab Docker 29), kennt der Agent diese Schicht nur bei einem laufenden
  Container; für einen gestoppten sagt es eine Zeile des Laufs. Sein Image kommt nach Wahl mit:
  nie, nur wenn es aus keinem Register stammt (selbst gebaut; die Vorgabe) oder immer. Ein Image
  wird dafür als Archiv abgelegt und braucht für die Dauer des Laufs seinen Platz auf dem Host.
  Ein Volume, das Docker erst mit dem Container einhängt — NFS, SMB (CIFS) oder ein Blockgerät,
  also der Treiber `local` mit Optionen —, hält der Agent ab 10.12.2 selbst fest, solange ein Lauf
  den Container stoppt: sein Inhalt steht im Stand. Steht der Container schon vor dem Lauf, hängt
  ein solches Volume nicht; der Lauf nennt es, lässt es aus und gilt als gescheitert, die
  Aufbewahrung ruht (bis 10.12.1 stand ein leerer Ordner im Stand, und der Lauf galt als gelungen).
  Hängt ein Container Systembäume des Hosts ein (`/`, `/etc`, `/var/log`, `/boot` und ähnliche, wie
  ein Monitor), sind sie nicht seine Daten und bleiben draußen; die Zeile des Laufs nennt sie. Den
  Host sichert ein Plan „Alle Dateien des Hosts“. Der Container von maxsedo selbst gehört nie dazu.
- **Ganze Maschine (Systemabbild):** der Host samt Aufbau seiner Platten, für die Rückkehr auf leere oder
  neue Hardware. Unter Linux mit Relax-and-Recover (ReaR): im Stand liegt ein Rettungsmedium, das
  die Platten wie im Original anlegt und den Stand über maxsedo zurückholt; dafür stellt der
  Administrator einen Rettungscode aus. Unter Windows über die Windows Server-Sicherung (zurück:
  „Ein Windows-Host auf leere oder neue Hardware“). Fehlt
  ReaR oder ist es zu alt, sagt es der Plan-Assistent und richtet es mit **Jetzt einrichten** ein
  (ab 10.15; auf einem Host mit UEFI samt `efibootmgr`); dasselbe bietet der Reiter **Software** des
  Hosts. Debian 13 führt die nötige Version 2.9 nur in seiner offiziellen Zusatzquelle
  `trixie-backports`. Fehlt sie am Host, trägt maxsedo sie dabei selbst ein: mit der Adresse, von der
  der Host Debian schon bezieht (auch über https oder von einem eigenen Spiegel), sonst mit
  `https://deb.debian.org`. Daraus kommt nur ReaR; alle anderen Pakete bleiben bei ihrer Quelle.
  Vorher prüft maxsedo das am Host: Kämen wegen eigener Prioritäten in apt oder von Hand eingespielter
  Pakete auch andere von dort, trägt es nichts ein und nennt den Grund. Die Quelle steht unter **Software → Quellen und Verlauf** und lässt sich dort wieder entfernen.
- **Virtuelle Maschinen** (ein Host mit libvirt, ab Agent 9.7): je VM ihre Platten und ihre
  Einstellungen (Definition, bei UEFI die NVRAM). Eine laufende VM läuft weiter, ihre Platten
  werden auf den Beginn der Sicherung fixiert. Antwortet im Gast der QEMU-Gast-Agent, stehen seine
  Dateisysteme dafür einen Augenblick still; ohne ihn und bei einer pausierten VM ist der Stand
  wie nach einem Stromausfall — das Dateisystem im Gast spielt beim ersten Start sein Journal ein.
  Eine ausgeschaltete VM wird nur lesend geöffnet; bis ihre Platten gelesen sind, lässt sie sich
  nicht starten. Welcher Fall galt, nennt eine Zeile des Laufs. Der Host braucht dafür `qemu-img`
  und `qemu-storage-daemon` (Reiter **Software**, „Voraussetzungen“).
- **maxsedo selbst** (Abschnitt 6).

Wie gelesen wird:
- **Während des Lesens** läuft ein Container weiter („Weiterlaufen lassen“), wird angehalten („Kurz
  anhalten“, die Vorgabe) oder gestoppt („Beenden und neu starten“) und danach fortgesetzt. Ein Befehl vor dem Lauf und einer danach laufen auf dem Host; der danach läuft nach
  jedem Ausgang, `$MAXSEDO_BACKUP_STATUS` nennt ihn (`fertig`, `gescheitert`, `abgebrochen`). Der
  Container von maxsedo selbst läuft immer weiter.
- **Datenbanken zusätzlich exportieren (Dump)** (Container-Pläne auf Linux, ab Agent 9.6): Postgres, MySQL/MariaDB,
  MongoDB und Redis sichert der Agent im laufenden Betrieb mit ihrem eigenen Werkzeug, bevor er
  Container anhält — je Datenbank ein eigener Stand, der sich einspielen lässt:

  | Erkannt am Image | Werkzeug im Container | Im Stand |
  |---|---|---|
  | `postgres`, `postgis`, `timescaledb` | `pg_dumpall --clean --if-exists`, Benutzer aus `POSTGRES_USER` (sonst `postgres`) | `<container>-postgres.sql` |
  | `mysql`, `mariadb`, `percona` | `mariadb-dump` bzw. `mysqldump --all-databases --single-transaction`, Passwort aus `MARIADB_ROOT_PASSWORD` bzw. `MYSQL_ROOT_PASSWORD` (auch `…_FILE`) | `<container>-mysql.sql` |
  | `mongo`, `mongodb-community-server` | `mongodump --archive --gzip`, Zugang aus `MONGO_INITDB_ROOT_USERNAME`/`…_PASSWORD` (auch `…_FILE`) | `<container>-mongo.archive.gz` |
  | `redis`, `redis-stack-server`, `valkey`, `keydb` | `redis-cli --rdb -` (bzw. `valkey-cli`, `keydb-cli`), Passwort aus `REDIS_PASSWORD` | `<container>-redis.rdb` |

  Die Zugangsdaten liest das Werkzeug aus der Umgebung des Containers; der Agent sieht sie nicht.
  Ein gestoppter oder pausierter Datenbank-Container bekommt keinen Dump, seine Dateien werden
  gesichert; ebenso ein Container mit dem Image einer Datenbank, in dem kein Server läuft (etwa
  ein Client, ab Agent 10.12). Scheitert ein Dump, sind die Dateien gesichert und der Lauf heißt
  „gescheitert".
  **SQLite:** läuft der Container während des Lesens weiter, sucht der Agent SQLite-Dateien in
  seinen Volumes und Ordnern und sichert je eine stimmige Kopie aus dem laufenden Betrieb.
- **Zeitplan:** stündlich, täglich, an Wochentagen, monatlich oder nur von Hand. War der Host aus,
  wird ein versäumter Lauf einmal nachgeholt; ein gescheiterter Lauf nach Plan nach 5, 10 und
  20 Minuten.
- **Aufbewahrung:** die letzten n Stände, dazu Tage, Wochen, Monate, Jahre. Vergessen werden nur
  Stände dieses Plans; ohne Angabe bleibt jeder Stand. Ein festgehaltener Stand bleibt immer
  (Zurückholen, unten). Ab Agent 10.12 ruht die Aufbewahrung in einem Lauf, dessen Stand nicht
  vollständig ist — Dateien, die es am Host gibt, ließen sich nicht lesen, ein Datenträger war
  nicht eingehängt, oder der Stand ist leer: so verdrängt ein lückenhafter Stand keinen älteren,
  der die Daten noch trägt. Der Lauf sagt es in einer Zeile; der nächste vollständige räumt auf.
- **Fehlende Datenträger** (Linux, ab Agent 10.12): nennt `/etc/fstab` einen Datenträger im
  Umfang des Plans, der beim Lauf nicht eingehängt ist, sichert der Lauf den Rest und heißt
  „gescheitert“ mit dem Pfad — sonst gälte ein leerer Einhängepunkt als gelungene Sicherung. Ein
  Eintrag mit `noauto` zählt nicht; darf ein Datenträger fehlen, schließen Sie seinen Pfad im
  Plan aus. Ebenso scheitert ein Lauf, dessen Stand keine Datei trägt, wenn der vorige welche
  trug.
- **Prüfung:** nie, wöchentlich die Struktur des Repositorys oder monatlich dazu ein Zehntel der
  Daten (Vorgabe); von Hand auch alles.
- **Probe-Wiederherstellung (Stichprobe**, ab Agent 9.6): nie (Vorgabe), wöchentlich oder
  monatlich. Der Agent holt aus dem jüngsten Stand des Plans zufällig gewählte Dateien —
  höchstens 2000 und 1 GiB, nie mehr als die Hälfte des freien Platzes — in einen Wegwerf-Ordner
  unter `/var/lib/maxsedo-agent/backup/`, liest sie gegen ihre Prüfsummen, vergleicht die Größen
  und räumt den Ordner wieder ab. Von Hand: **Stichprobe** am Plan.
- **Wartungsfenster** (auf Wahl, etwa 01:00 bis 05:00, auch über Mitternacht, in der Zeitzone des
  Hubs): Prüfung, Stichprobe und das Freigeben von Platz laufen nur darin. Eine Sicherung außerhalb
  vergisst alte Stände nur; den Platz gibt das nächste Fenster frei. Ohne Fenster läuft alles, wenn
  es fällig ist.
- **Danach kopieren nach (3-2-1**, ab Agent 9.6): nach jedem Stand kopiert der Agent ihn mit
  `restic copy` auf ein zweites Ziel und hält dort dieselbe Aufbewahrung. Scheitert die Kopie,
  bleibt der Stand am ersten Ziel und der Lauf heißt „gescheitert". Nicht jedes Paar geht: zwei
  Ziele, die dieselbe Variable mit verschiedenem Wert brauchen (etwa zwei S3-Konten), liest restic
  nicht in einem Aufruf. Zwischen zwei S3-Zielen geht es, wenn die Quelle nur
  `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` (dazu auf Wahl `AWS_SESSION_TOKEN`,
  `AWS_DEFAULT_REGION`) trägt. Das Speichern des Plans nennt den Grund, wenn nicht.
- **Totmann-Ping** (auf Wahl): der Hub meldet jeden Lauf einem Wächter, der Alarm schlägt, wenn die
  Meldung ausbleibt.
  - **healthchecks.io** (auch ein eigener Server): die Ping-Adresse des Checks; Start, Erfolg und
    jedes Scheitern samt Grund.
  - **Uptime Kuma:** die Adresse eines Push-Monitors (`…/api/push/<Token>`); „up" nach jeder
    gelungenen Sicherung, „down" mit dem Grund nach jeder anderen.
  - **Eigene Adresse:** ein Aufruf (GET) nach jeder gelungenen Sicherung.

  Ein Stand mit Lücken zählt als Fehler. Die Adresse (http oder https, ohne Benutzer und Passwort)
  speichert maxsedo verschlüsselt — ihr Pfad ist die Kennung beim Wächter — und zeigt danach nur
  noch Schema und Rechner und wann zuletzt gepingt wurde. Frist 10 s, einer Umleitung folgt der Hub
  nicht. Eine neue Adresse trägt der Administrator ein.

Läufe gleichzeitig (ab Agent 9.6): je Repository einer, je Host bis zu drei. Allein läuft ein Lauf,
der Container anhält (Container-Pläne), jede Sicherung unter Windows und jedes Zurückholen, das
nicht in einen Ordner geht. Ein älterer Agent nimmt je Host einen Lauf.

### Was die Zustände heißen
- **gelungen:** der letzte Lauf hat einen Stand angelegt und alles gelesen.
- **mit Lücken:** der Stand ist angelegt, aber einzelne Dateien oder Ordner waren nicht lesbar;
  welche, nennt das Protokoll des Laufs.
- **gescheitert**, **abgebrochen**, **überfällig:** es gibt keinen Stand vom letzten Termin; als
  überfällig zeigt die Oberfläche einen Plan 15 Minuten nach seinem Termin, der Wochenbericht nennt
  ihn nach einer Stunde, die Alarmregel „Backup überfällig“ nach ihren eingestellten Minuten.
- **Prüfung gescheitert:** die letzte Prüfung des Repositorys hat Fehler gefunden oder kam nicht
  durch — die Sicherung ist nicht verlässlich, bis eine Prüfung gelingt.
- **Stichprobe gescheitert:** die letzte Probe-Wiederherstellung kam nicht durch.

Alles außer „gelungen" steht auf der Übersicht unter den Hinweisen und am Reiter des Hosts.

Kann ein Lauf nach Zeitplan gar nicht beginnen (ab 10.12) — das Ziel ist gelöscht, seine
Zugangsdaten sind nicht lesbar, ein Riegel greift —, steht er als gescheiterter Lauf mit dem Grund
in der Liste und geht an die Benachrichtigungen; versucht wird er wieder zum nächsten Termin. Ein Lauf an einem Host, der sich nicht mehr
meldet, bleibt eine Stunde „läuft“ und gilt dann als abgebrochen; **Abbrechen** schließt ihn sofort.
Bis dahin hält er sein Repository belegt, auch für das Zurückholen über einen anderen Host.

**Übersicht** (der erste Reiter unter **Backup**, bis 10.13 „Lagebild“): je angebundenem Host eine
Zeile, auch für Hosts ohne Plan; wer Aufmerksamkeit braucht, steht oben — Zustand, letzter Stand, nächster Lauf, Ziele (mit „3-2-1", wenn ein Plan kopiert), letzte Prüfung
und letzte Stichprobe. „ungeschützt" heißt: kein aktiver Plan mit Zeitplan; „kein Backup möglich":
der Agent meldet kein Backup. Sonst zählt der schwerste Zustand der aktiven Pläne. Ein Host ohne Plan
hat hier „Plan anlegen“, einer mit Sicherungen „Wiederherstellen“; ein Klick auf die Zeile führt zum
Host.

**Wochenbericht:** montags ab 8 Uhr (Zeit des Hubs) fasst der Hub die letzten sieben Tage zusammen
— ein Plan ohne gelungenen Stand, gescheiterte oder überfällige Läufe, Prüfungen und Stichproben,
Stände mit Lücken, ein gescheiterter Ping — und schickt ihn über jeden Kanal, der „Wochenbericht des
Backups" abonniert hat (**Einstellungen → Benachrichtigungen**). Ohne Pläne geht keiner hinaus. Die
Vorschau zeigt **Wochenbericht** unter **Backup → Pläne**; **Jetzt senden** gehört dem
Administrator.

### Zurückholen
**Wiederherstellen** zeigt alle Sicherungen über alle Ziele: je Host und Ziel, wie viele Stände es
gibt und von wann der jüngste ist. In drei Schritten kommt etwas zurück:

1. **Die Sicherung wählen.** Ein Klick öffnet ihre Stände, der jüngste oben, jeder mit Zeit, Inhalt
   und Plan.
2. **Am Stand „Wiederherstellen“ drücken.** Der Assistent fragt, was zurück soll, und bietet nur an, was
   in diesem Stand liegt: eine Docker-Anwendung, eine Datenbank, eine virtuelle Maschine, die ganze
   Maschine, einzelne Dateien und Ordner oder alle Dateien. Danach folgen Auswahl und Ort.
3. **Prüfen und starten.** Der letzte Schritt sagt, was geschieht. Wird etwas überschrieben, verlangt
   er den eingetippten Namen von Host, Container oder VM.

maxsedo merkt sich die Listen und liest sie nach jeder Sicherung selbst neu; daneben steht, wann das
zuletzt war. **Aktualisieren** liest am Ziel nach, etwa wenn jemand dort außerhalb von maxsedo etwas
geändert hat. Die Listen stehen auch da, wenn Host oder Speicher gerade nicht antworten.

Ist der gesicherte Host ausgefallen oder entfernt, öffnen Sie seine Sicherung: maxsedo schlägt dort
einen anderen verbundenen Host vor, über den Sie lesen und zurückholen. Dieser Host bekommt dafür den
Zugang zum Ziel; von selbst geschieht das nie.

An den Ständen einer Sicherung:
- **Datei suchen:** ein Name oder ein Muster mit `*` und `?`, auf Wahl ohne Rücksicht
  auf Groß und Klein, über alle Stände; höchstens 500 Treffer, neueste Stände zuerst.
- **Vergleichen:** zwei Stände wählen; die Liste nennt neue, entfernte und geänderte Pfade
  (höchstens 2000, gezählt werden alle).
- **Herunterladen** (Administrator): eine Datei aus einem Stand roh, ein Ordner als zip, direkt im
  Browser. Einen ganzen Stand lädt maxsedo nicht herunter.
- **Festhalten** und **Vergessen** (am Stand unter „⋯“): ein festgehaltener Stand bleibt, was die Aufbewahrung auch sagt; „Vergessen"
  lehnt ihn ab, bis er losgelassen ist. restic schreibt ihn dafür mit einer Marke neu: Inhalt und
  Zeit bleiben, seine Kennung ändert sich.

Ein Stand kommt ganz oder in Teilen zurück:
- **in einen neuen Ordner** (Vorgabe: unter `/srv/maxsedo-wiederherstellung`), die Pfade darunter
  wie im Stand;
- **an den Ursprung** — dort werden bestehende Dateien überschrieben, darum erst nach dem Eintippen
  des Hostnamens;
- **genau auf den Stand** (an den Ursprung, ab Agent 9.6): dazu wird gelöscht, was an den gewählten
  Pfaden seit dem Stand dazukam. Nur für gewählte Ordner ab der zweiten Ebene (`/srv/app`, nicht
  `/` oder `/etc`; Windows `C:\Ordner\Unterordner`). Erst zeigt eine **Vorschau**, wie viel gelöscht
  und ersetzt würde (je bis zu 50 Beispiele); findet der Lauf mehr zu löschen, bricht er ab. Was
  beim Sichern ausgeschlossen war (Ausschlüsse des Plans, Cache-Ordner, andere Dateisysteme), bleibt
  stehen. Einen Socket sichert restic nicht: liegt einer im gewählten Ordner, nennt ihn die Vorschau
  unter „gelöscht“, und der Dienst, dem er gehört, legt ihn beim nächsten Start neu an. Haben sich
  die Ausschlüsse des Plans seit dem Stand geändert oder ist der Plan gelöscht,
  geht nur das Zurückholen ohne „genau"; ebenso (ab 10.12) aus einem Stand, dessen Lauf nicht
  gelang oder Lücken meldete — ihm fehlt, was es am Host gibt —, und in einen Ordner, der am Host
  inzwischen eine Verknüpfung ist;
- **ein Container mit einem Klick** (Linux, ab Agent 9.6): aus einem Stand eines Container-Plans,
  nach dem Eintippen seines Namens. Seine Daten kommen an den Ursprung; fehlt der Container am Host,
  legt der Agent ihn neu an — über sein Compose-Projekt, wenn dessen Dateien am Host liegen, sonst
  aus seiner Beschreibung im Stand. Das Image kommt aus dem Stand, sonst aus dem Register; fehlende
  lokale Volumes legt er an. Die Netze eines Compose-Projekts legt Compose dabei selbst an (ab
  Agent 10.12.2); ohne Compose-Projekt müssen die Netze des Containers am Host bestehen. Ein Volume
  mit einem anderen Treiber als `local` legt er nicht an. Gibt es den Container noch, kommen nur
  seine Daten zurück. In ein Volume, das Docker erst mit dem Container einhängt (NFS, SMB, ein
  Blockgerät), schreibt der Agent ab 10.12.2 nur, während es hängt: läuft der Container, hält er es
  über den Stopp fest; fehlt der Container, kommt sein Inhalt nach dem Anlegen; steht der Container,
  kommt alles andere zurück, das Volume bleibt aus, und der Lauf scheitert mit dem Grund — erst den
  Container starten, dann noch einmal zurückholen. Ab Agent 10.12 stehen seine Volumes und die Ordner, die er aus seinem Projektordner
  beschreibbar einbindet, danach **genau auf dem Stand**: was dort seither dazukam, wird gelöscht —
  eine Datenbank startet nicht mit einer Mischung aus alten Dateien und neueren Journalen. Was der
  Plan beim Sichern ausschloss, bleibt stehen. Gelöscht wird nur, wo der Stand die Daten belegt
  ganz trägt und sie dem Container allein gehören; überall sonst wird **nur überschrieben**, und
  der Lauf nennt je Pfad den Grund:
    - der Projektordner selbst und eingebundene Ordner außerhalb davon;
    - was nur lesend eingebunden ist, und worin auch ein anderer Container schreibt;
    - ein Ordner, in dem ein weiteres Dateisystem eingehängt ist, den der Stand leer trägt oder
      der am Host inzwischen eine Verknüpfung ist;
    - ein Stand, dessen Lauf nicht gelang oder Lücken meldete, den der Hub nicht mehr führt (ältere
      Läufe, die Kopie am zweiten Ziel, ein eingebundenes Repository) oder der von einem anderen
      Host stammt;
    - ein gelöschter Plan oder seit dem Stand geänderte Ausschlüsse.

  Wer einen solchen Ordner trotzdem genau auf den Stand bringen will, wählt ihn an den Ursprung
  mit „genau auf den Stand“ — dort zeigt die Vorschau, was gelöscht würde. Was andere Container
  in seinen Ordnern oder im Projektordner für sich einbinden, bleibt unberührt. Nach dem Start
  prüft der Lauf, ob der Container läuft; endet er gleich wieder, heißt der Lauf „gescheitert“;
- **eine Datenbank einspielen** (ab Agent 9.6): ein Dump in einen laufenden Container derselben Art,
  nach dem Eintippen seines Namens. Postgres und MySQL/MariaDB legen jede Datenbank im Dump neu an
  (was seit dem Stand geschrieben wurde, ist weg; Datenbanken, die nur im Container liegen,
  bleiben); MongoDB löscht jede Sammlung aus dem Dump vorher (`--drop`). Ein Redis-Dump kommt als
  Datei zurück, nicht eingespielt;
- **eine VM** (aus einem Stand des Umfangs „Virtuelle Maschinen“, ab Agent 9.7):
  - **als neue VM** unter einem neuen Namen: definiert und ausgeschaltet, ihre Platten als
    eigenständige Dateien im Pool von maxsedo. Hostname, Maschinenkennung und SSH-Schlüssel im
    Gast sind die des Originals. Ab Agent 10.12 behält sie die MAC-Adressen des Originals, wenn
    auf dem Host keine andere VM sie trägt — der Gast findet sein Netz wie vorher; sonst bekommt
    sie neue, und der Lauf sagt es (ein Gast, der sein Netz an die MAC bindet, braucht dann die
    neue Adresse in seiner Netzkonfiguration). Läuft das Original anderswo im selben Netz weiter,
    ändern Sie vor dem Start eine der beiden;
  - **an den Ursprung:** nur bei ausgeschalteter VM und nach dem Eintippen ihres Namens; ihre
    Platten werden überschrieben;
  - **Dateien aus dem Gast:** der Host hängt die Dateisysteme aus dem Stand nur lesend unter
    `/srv/maxsedo-wiederherstellung` ein, bis Sie die Sitzung schließen (braucht libguestfs,
    Reiter **Software**).

Was nicht heil zurückkommt, sagt der Lauf: lassen sich einzelne Dateien nicht zurückholen, nennt
er jede und heißt „gescheitert“ — alles andere ist zurück. Dünn besetzte Dateien (etwa Abbilder
von Platten) kommen ab Agent 10.12 dünn zurück und belegen nicht ihre volle Länge.

An den Ursprung kommt nicht zurück (ab Agent 9.1; ein älterer Agent bekommt den Auftrag nicht):
- nie: der Agent von maxsedo, die Daten des Hubs, wenn er auf diesem Host läuft (er schreibt
  weiter hinein — dafür das Zurückholen in einen Ordner, Abschnitt 6), und `/proc`, `/sys`,
  `/dev`, `/run`;
- nur, wenn Sie es selbst oder etwas darin wählen: Name, Kennung und Schlüssel des Hosts
  (`/etc/hostname`, `/etc/hosts`, `/etc/machine-id`, die SSH-Schlüssel des Rechners), sein Netz
  (netplan, `/etc/network/interfaces`, NetworkManager, systemd-networkd, `/etc/resolv.conf`), seine
  Datenträger (`/etc/fstab`, `/etc/crypttab`), die Verwaltung von Docker und containerd (nicht die
  Volumes) und `/var/lib/libvirt`.

So bringt ein ganzer Stand die Daten zurück, ohne dem Host Namen, Schlüssel oder Netz zu nehmen;
was ausgelassen wurde, nennt der Lauf. Laufende Container, deren Volumes, Ordner oder Schicht
zurückkommen, stoppt der Lauf vorher und startet sie danach wieder. Unter Windows bleibt der Agent
draußen (`C:\Program Files\maxsedo-agent`, `C:\ProgramData\maxsedo-agent`).

Läuft der gesicherte Host nicht mehr, liest und holt ein anderer Host die Stände: maxsedo sagt es über
der Liste und lässt dort wählen, über welchen. Solange der Host läuft, steht dieselbe Wahl unter „⋯“ →
**Über einen anderen Host zurückholen**. Am Reiter **Backup** eines Hosts stehen die Sicherungen der
anderen Hosts unter „Von anderen Hosts hierher zurückholen“.

Von Hand: ein mitgesichertes Image liegt im Stand als `<image-id>.tar` und wird mit
`docker load -i <datei>` geladen.

### Ein Host auf leere oder neue Hardware (Linux)
Aus einem Stand des Umfangs **Systemabbild** kommt ein ganzer Host zurück — auf dieselbe Maschine
mit leeren Platten oder auf eine andere:

1. **Das Rettungsmedium holen:** unter **Wiederherstellen** am Stand **Wiederherstellen** → **Die ganze
   Maschine (Systemabbild)**, über einen Host, der läuft. Im Ordner liegt `maxsedo-rettung.iso`;
   auf einen Stick schreiben oder als CD einlegen.
2. **Den Rettungscode ausstellen** (Administrator, **Rettung** am Lauf des Systemabbilds): 16
   Zeichen, zwei Stunden gültig bis zur ersten Verbindung, widerrufbar.
3. **Die Maschine vom Medium starten,** als `root` anmelden und `rear recover` aufrufen. Das Medium
   fragt nach dem Rettungscode, prüft Hub, Zugang und Stand, bevor es etwas anlegt, legt dann die
   Platten wie im Original an (Partitionen mit denselben Kennungen), holt den Stand über den Hub
   zurück und richtet den Start ein (auch UEFI mit Secure Boot). Der Hub muss von dort erreichbar
   sein.
4. **Neu starten.** Der Agent meldet sich mit einem neuen Token; erst damit verliert das alte
   seine Gültigkeit. Der Host läuft mit seinen Diensten und Containern weiter und sichert in
   dasselbe Repository.

Auf **anderer Hardware** trägt die Netzwerkkarte eine andere MAC-Adresse. Bindet die
Netzkonfiguration des Hosts sein Netz an die alte (netplan mit `match: macaddress`, wie
cloud-init es anlegt, systemd-networkd, NetworkManager), stand der Host nach der Rettung ohne
Netz da. Ab Agent 10.12 ersetzt die Rettung die Adresse in diesen Dateien, wenn es eindeutig ist —
genau eine genannte Karte fehlt, genau eine vorhandene ist ungenannt — und sagt es; sonst nennt
sie die Datei, die von Hand anzupassen ist. Adressen, die das System selbst vergibt (eine Brücke,
ein Bond, eine geklonte Adresse), bleiben dabei, wie sie sind. Eine **Swap-Datei** schreibt die
Rettung aus: die Dateien kommen dünn besetzt zurück, und eine Swap-Datei mit Löchern nähme der
Kernel nicht an. Ein Rettungsmedium trägt den Agenten seines Stands: beides gilt für
Systemabbilder, die mit Agent 10.12 oder neuer gesichert sind.

Solange das Original noch läuft, starten Sie die zurückgeholte Maschine nicht im selben Netz:
beide tragen denselben Namen und dieselbe Adresse.

### Ein Windows-Host auf leere oder neue Hardware
Das Systemabbild eines Windows Servers ist ein Abbild der Windows Server-Sicherung: EFI-Partition,
Systemlaufwerk und Wiederherstellungspartition. Zurück kommt es mit der Wiederherstellung von
Windows; maxsedo stellt dafür den Ordner bereit (gemessen an Windows Server 2025, in eine leere
Maschine):

1. **Das Abbild holen:** unter **Wiederherstellen** am Stand **Wiederherstellen** → **Die ganze
   Maschine (Systemabbild)**, über einen Host, der läuft — auch ein Linux-Host —, in einen neuen Ordner.
   Darin liegt `WindowsImageBackup`; der Lauf nennt den Befehl für Schritt 4 mit Version und
   Rechnername.
2. **Den Ordner erreichbar machen:** `WindowsImageBackup` an die Wurzel eines Datenträgers kopieren
   (etwa eine USB-Platte mit NTFS) oder den Ordner im Netz freigeben (SMB, unter Linux mit Samba).
   `WindowsImageBackup` muss an der Wurzel des Laufwerks oder der Freigabe liegen.
3. **Die Maschine vom Installationsmedium von Windows Server starten** und mit Umschalt+F10 die
   Eingabeaufforderung öffnen. Für eine Freigabe startet `wpeinit` das Netz, und
   `net use \\rechner\freigabe /user:benutzer *` meldet an.
4. **Zurückholen:** `wbadmin start sysrecovery -version:<Version> -backupTarget:<Laufwerk oder
   \\rechner\freigabe> -machine:<Rechner> -restoreAllVolumes -recreateDisks`. Der Befehl legt die
   Platten neu an — was darauf liegt, geht verloren — und holt die Volumes zurück. Welche Versionen
   am Ort liegen, zeigt `wbadmin get versions -backupTarget:<…> -machine:<Rechner>`.
5. **Neu starten** (`wpeutil reboot`) und dabei nicht wieder vom Medium starten.

Die Platte der Maschine muss mindestens so groß sein wie die des Originals.

**Kehrt die Firmware nach dem Neustart sofort in ihr Menü zurück,** weist Secure Boot den
Startlader ab: ein aktuelles Windows startet mit einem Lader, der mit dem Zertifikat „Windows UEFI
CA 2023“ signiert ist, und eine Firmware, die nur die Zertifikate von 2011 kennt, lädt ihn nicht.
Dieselbe Maschine mit neuer Platte kennt das Zertifikat schon, es liegt im Speicher der Firmware —
dort startet das zurückgeholte System mit Secure Boot. Auf einer Maschine, deren Firmware es nicht
kennt, startet es mit ausgeschaltetem Secure Boot.

Auch hier gilt: solange das Original noch läuft, starten Sie die zurückgeholte Maschine nicht im
selben Netz. Beide tragen denselben Namen und dieselbe Adresse, und ihr Agent meldet sich mit
demselben Token.

### Ein beschädigtes Repository
**Prüfen** mit Daten liest jede Datei des Repositorys gegen ihre Prüfsumme und nennt, was am
Speicher beschädigt ist (die Prüfung nur der Struktur findet verfälschte Daten nicht). Die
übrigen Stände bleiben lesbar: beim Zurückholen nennt der Lauf jede Datei, die nicht heil
ankommt, und holt alle anderen — falsche Daten kommen nie still zurück.

Repariert wird von Hand mit restic, mit den Angaben aus dem Notfall-Kit; maxsedo löscht nichts aus
einem Repository, das es nicht selbst vergessen hat:

```sh
restic check --read-data                 # nennt die beschädigten Dateien („pack …“) und die Befehle
restic repair packs <kennung>            # rettet daraus, was lesbar ist, und entfernt die Datei
restic repair snapshots --forget         # schreibt die betroffenen Stände ohne die verlorenen Inhalte neu
restic check --read-data                 # danach ohne Fehler
```

Die reparierten Stände bekommen neue Kennungen; Dateien, deren Inhalt verloren ist, fehlen darin
ganz oder teilweise — restic nennt jede. Liegen sie am Host noch, bringt sie die nächste Sicherung
wieder ins Repository. Liegt die beschädigte Datei in einer zweiten Kopie (3-2-1) heil vor, kopieren
Sie sie stattdessen von dort an ihren Ort zurück.

### Schlüssel und Notfall
- **Notfall-Kit** (Administrator, unter **Backup → Ziele**, mit dem Passwort des Kontos bestätigt):
  eine Textdatei `maxsedo-notfall-kit-<JJJJ-MM-TT>.txt`.
  - Teil 1: je Ziel Art, Ort, Passwort des Ziels und die Zugangsvariablen, bei SFTP Port,
    privater Schlüssel und (ab 10.12) der bestätigte Schlüssel des Servers als Zeile für
    `known_hosts`, bei SFTP mit Benutzer und Passwort, SMB, Google Drive und OneDrive
    die Konfiguration für rclone; je
    Repository seine Adresse und sein Passwort; dazu die Befehle für restic.
  - Teil 2, getrennt aufzubewahren: der Schlüssel der Zugangsdaten des Hubs (Abschnitt 6).

  Wer das Kit hat, liest jede Sicherung: ausdrucken oder offline ablegen, nie neben die
  Sicherungen. Es gilt bis zur nächsten Schlüsselrotation oder einem neuen Ziel — dann neu holen.
- **Schlüssel erneuern** (Administrator, an den Ständen einer Sicherung unter „⋯“, ab Agent 9.6): das Repository eines
  Hosts bekommt ein neues, zufälliges Passwort. Der Agent fügt es hinzu und liest damit nach; erst
  dann gilt es, und erst danach entfernt er das alte. Danach öffnet weder das alte noch das aus dem
  Passwort des Ziels abgeleitete Passwort das Repository — das neue steht im Notfall-Kit. Lässt
  sich ein alter Schlüssel nicht entfernen, bleibt er gültig, und die nächste Erneuerung entfernt
  ihn mit. Nur bei „Alte Sicherungen entfernen“ = maxsedo und ohne laufenden Lauf.
- **Repository einbinden** (Administrator, ab Agent 9.6): ein Repository, das unter einem Ziel
  liegt, dem Hub aber unbekannt ist — etwa die Stände eines Hosts aus einer früheren Installation
  von maxsedo. Anzugeben sind der Name des Ordners am Ziel (die Kennung des alten Hosts) und, wenn
  es nicht aus dem Passwort dieses Ziels abgeleitet ist, sein Passwort (aus dem Notfall-Kit). Ein
  Host öffnet es nur lesend und legt kein fehlendes an. Danach steht es unter **Wiederherstellen** und lässt
  sich auf jeden Host zurückholen.

### Ohne maxsedo zurückholen
Eine Sicherung ist ein gewöhnliches restic-Repository. Nötig sind ein aktuelles restic, der Zugang
zum Speicher und das Passwort des Repositorys. Am einfachsten steht alles im Notfall-Kit.

Ohne Kit: die Kennung des Hosts ist der Name des Ordners am Speicher; maxsedo nennt sie unter
**Backup → Wiederherstellen** unter den Ständen als „Ordner am Ziel". Das Passwort des Repositorys ist aus dem Passwort des
Ziels abgeleitet — außer nach **Schlüssel erneuern** und bei einem eingebundenen Repository mit
eigenem Passwort: dann steht es nur im Notfall-Kit. Abgeleitet wird mit scrypt (N 32768, r 8, p 1,
32 Bytes) und dem Salz `maxsedo-repo:<host-id>`, als Base64 mit `-` und `_` ohne `=` am Ende. Mit
Python:

```sh
umask 077
python3 -c 'import base64,getpass,hashlib,sys; p=getpass.getpass("Passwort des Ziels: "); print(base64.urlsafe_b64encode(hashlib.scrypt(p.encode(), salt=("maxsedo-repo:"+sys.argv[1]).encode(), n=32768, r=8, p=1, dklen=32, maxmem=2**26)).decode().rstrip("="))' <host-id> > repo-passwort
restic -r sftp:backup@192.0.2.10:/volume1/backup/<host-id> --password-file repo-passwort snapshots
restic -r sftp:backup@192.0.2.10:/volume1/backup/<host-id> --password-file repo-passwort restore <stand> --target /srv/zurueck
rm repo-passwort
```

Der Aufruf von Python fragt nach dem Passwort des Ziels und legt das abgeleitete in die Datei
`repo-passwort`, die nur Sie lesen können. Hat das Ziel kein Passwort, bestätigen Sie die Frage
leer mit der Eingabetaste.

Die Adresse hinter `-r` ist die des Ziels mit der Kennung des Hosts am Ende: bei einem Datenträger
`<pfad>/<host-id>`, bei einem REST-Server `rest:https://<rechner>/<host-id>/`, bei Amazon S3
`s3:https://<endpunkt>/<bucket>/<pfad>/<host-id>`, bei Backblaze B2 `b2:<bucket>:<pfad>/<host-id>`.
Bei SMB und Google Drive geht
restic über rclone: die Konfiguration aus dem Notfall-Kit in eine Datei, `RCLONE_CONFIG=<datei>`,
Adresse `rclone:maxsedo:<freigabe>/<ordner>/<host-id>` (SMB),
`rclone:maxsedo:<ordner>/<host-id>` (Google Drive, SFTP mit Benutzer und Passwort — dort
steht in der Konfiguration statt `<known_hosts>` der Pfad einer Datei mit dem Schlüssel des Servers,
etwa der Ausgabe von `ssh-keyscan -p <port> <server>`, nachdem Sie den Fingerabdruck verglichen haben).

### Windows-Hosts
Auf einem Windows Server sichert maxsedo Ordner und ganze Laufwerke (`C:\Daten`, `D:\`) mit einer
Schattenkopie (VSS): auch geöffnete Dateien kommen in einem gleichen Stand an. Ein Datenträger
als Ziel ist ein Ordner, ein ganzes Laufwerk (`F:\`, etwa eine eigene USB-Platte) oder eine
Freigabe (`\\nas\backup`) — nie auf der Platte des Systems, nie auf derselben Platte wie eine
gesicherte Quelle (das prüft jeder Lauf) und nie über eine Verknüpfung (Junction, symbolischer
Link). SMB mit eigenem Benutzer und Google Drive gehen wie unter Linux. Zurückgeholt
wird in einen neuen Ordner unter `C:\maxsedo-wiederherstellung`, den nur Administratoren lesen, an
den Ursprung, auch „genau auf den Stand". Befehle davor und danach laufen in PowerShell. Container,
Datenbank-Dumps und den Plan „maxsedo selbst“ gibt es auf Windows nicht.

Nie Teil einer Sicherung ist, was Windows selbst führt und was sich nicht zurückholen ließe: an der
Wurzel jedes Laufwerks Schattenkopien, Auslagerungsdatei, Ruhezustand und Papierkorb, und in jedem
Benutzerprofil der Ordner `AppData\Local\Microsoft\WindowsApps`. Dort liegen die
App-Ausführungsaliase (`winget.exe`, `wt.exe`, `python.exe`): Verknüpfungen ohne Inhalt, die Windows
je installierter App selbst anlegt. „Genau auf den Stand“ lässt sie am Host stehen.

Legt Windows keine Schattenkopie an (der Dienst „Volumeschattenkopie“ ist abgeschaltet oder
gestört), sichert maxsedo trotzdem: es liest die Dateien, wie sie gerade sind. Der Lauf nennt
„Ohne Schattenkopie gelesen: C:“, der Stand zählt als lückenhaft (was geöffnet war, kann darin
uneinheitlich sein), die Aufbewahrung ruht, und Benachrichtigung und Ping melden es — bis ein
Stand mit Schattenkopie gelingt. Prüfen Sie dann am Host den Dienst und `vssadmin list writers`.

Was unter Windows nicht zurückkommt, wie es war (gemessen an Windows Server 2025): alternative
Datenströme einer Datei (ADS) fehlen nach dem Zurückholen; ein harter Link kommt als zwei eigene Dateien
zurück, eine Junction als symbolischer Link auf ihr Ziel; das Attribut „Komprimiert“ geht
verloren. Inhalt, Zeiten und die eigenen Berechtigungen einer Datei kommen zurück; geerbte
Berechtigungen ergeben sich am Ziel aus dem Ordner darüber.

### Was der Agent dafür auf dem Host ablegt
`/var/lib/maxsedo-agent/backup/` (Windows: `C:\ProgramData\maxsedo-agent\backup\`): der Cache von
restic, die Beschreibungen der Container des letzten Laufs, für die Dauer eines Laufs die Archive
der Images, die Kopien von SQLite-Dateien und den Wegwerf-Ordner einer Stichprobe, und zwei kleine
Dateien, mit denen der Agent nach einem Absturz angehaltene Container fortsetzt und den Befehl nach
dem Lauf nachholt. Zugangsdaten — auch die Konfiguration von rclone, mit Rechten 600 — liegen dort
nur für die Dauer eines Aufrufs von restic; ein Token, das rclone dabei erneuert, geht an den Hub
zurück.


## 4. Aktualisieren

Hub und Agenten gehören zusammen: erst den Hub, dann die Agenten. Seit 10.6 trägt der Agent dieselbe
Versionsnummer wie der Hub; davor nennt der [Changelog](changelog.md) je Version, welcher Agent
dazugehört (8.10.0: Agent 8.8.0). Hat ein Host einen älteren, bietet das Menü seiner Seite
**Agent-Update auf <Version>** an. Ein Agent mit älterer Version läuft weiter; was er noch nicht
kann, bietet der Hub für diesen Host nicht an.

### Über die Oberfläche
Voraussetzung: der Rechner des Hubs ist selbst als Host angebunden (das Installskript tut das;
sonst Abschnitt 2).
1. Unter **Container** zeigt `maxsedo-hub` „Update verfügbar", sobald es eine neue Version gibt
   (mit dem Tag `latest` jede, mit einem festgelegten Tag `10` nur 10.x).
2. **Deploy** an diesem Container: der Agent des Rechners lädt das neue Image und startet den Hub
   neu. Die Oberfläche verbindet sich danach von selbst wieder; ab 10.13 weist ein Band darauf hin,
   dass die offene Seite noch von der vorigen Version stammt. **Neu laden** holt die neue.
3. Je Host **Agent-Update**. Der Agent lädt sein Bundle vom Hub, prüft dessen Signatur mit dem
   Schlüssel des Hosts und schaltet erst um, wenn der Hub den neuen Stand bestätigt; sonst läuft
   der vorige weiter.

### Von Hand
Im Ordner der Compose-Datei:

```bash
sudo docker compose pull && sudo docker compose up -d
```

Danach je Host **Agent-Update**. Was eine Version verlangt, steht in [changelog.md](changelog.md)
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
- **Der Hub steuert jeden angebundenen Host als root.** Wer den Hub bedienen kann, kann jeden Host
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
  je Host. Bundles nehmen sie nur mit gültiger Signatur von maxsedo an.
- **Nach außen** sprechen Hub und Agenten nur, was „Verbindungen des Hubs nach außen" nennt;
  nichts davon geht an maxsedo.


## 6. Sicherung des Hubs
Der Hub sichert sich selbst über einen Plan mit dem Umfang **maxsedo selbst** (ab 9.6). Den legt
der Administrator auf dem Host an, auf dem der Container des Hubs läuft; dieser Host braucht einen
Agenten ab 9.6 und Linux. Zeitplan, Aufbewahrung, Prüfung, Kopie und Ping wie bei jedem Plan
(Abschnitt 3).

Was in einem Stand des Hubs liegt:
- eine stimmige Kopie seiner Datenbank aus dem laufenden Betrieb (`hub.db`, Online-Sicherung von
  SQLite) und `hub-info.json` mit Version, Zeit und Container. Der Hub legt beide zu Beginn jedes
  Laufs im Ordner `sicherung` neben seiner Datenbank an und räumt sie danach ab; dafür braucht er
  dort freien Platz von rund 1,2-mal der Datenbank;
- der Ordner seiner Einrichtung (`/app/env`): die CA und das Zertifikat (`tls/`) — **ohne**
  `secret.key` und `.env`.

Der Schlüssel der Zugangsdaten (`secret.key`) liegt mit Absicht in keinem Stand: wer die Sicherung
liest, liest damit noch keinen Zugang. Er steht in Teil 2 des **Notfall-Kits** (Abschnitt 3); ohne
ihn liest kein Hub die gesicherte Datenbank.

Voraussetzungen: die Datenbank liegt auf einem Volume (in der Compose-Datei der Anleitung
`maxsedo-data`), und der Hub kennt seinen Container (im Log beim Start
`[hub] eigener Container: <Kurz-ID>`). Der Container des Hubs läuft während des Laufs weiter; es
läuft höchstens eine Sicherung des Hubs zur Zeit. Die erste Zeile des Laufs nennt die Ordner auf dem
Host: `Umfang: der Hub — Kopie seiner Datenbank (<ordner>) und Einrichtung (<ordner>) ohne secret.key
und .env`.

Auf den Hub-Host an den Ursprung kommt ein Stand des Hubs nie zurück, solange der Hub dort läuft
(Abschnitt 3): er schriebe weiter in seine Datenbank.

### Den Hub zurückholen
Gebraucht werden: ein Stand des Hubs am Ziel, das Notfall-Kit (Teil 1 für den Zugang zum Ziel,
Teil 2 für den Schlüssel) und ein Rechner, der unter **derselben Adresse** erreichbar ist wie der
alte Hub (`HUB_HOST`) — die Agenten verbinden sich zu der Adresse, mit der sie angebunden wurden.

1. **maxsedo installieren** wie in Abschnitt 1. Der erste Start legt eine neue Datenbank, einen
   neuen Schlüssel und eine neue CA an; alle drei werden gleich ersetzt.
2. **Den Stand in einen Ordner holen** mit restic (Abschnitt 3, „Ohne maxsedo zurückholen"),
   Zugang und Passwort aus Teil 1 des Kits:
   `sudo restic … restore <stand> --target /srv/zurueck` (als root, damit Besitzer und Rechte aus
   dem Stand bleiben). Den neuen Hub dafür nicht an Hosts anbinden: seine Datenbank wird gleich
   ersetzt.

   Unter dem Ordner liegen die Pfade wie im Stand, also die Ordner der Volumes des alten Hubs —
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
   - den Wert hinter `MAXSEDO_SECRET_KEY=` aus Teil 2 des Kits als einzige Zeile in
     `<maxsedo-env>/secret.key` (64 Zeichen 0–9 und a–f):
     `sudo install -o 1000 -g 1000 -m 600 /dev/stdin <maxsedo-env>/secret.key`, den Wert einfügen,
     Enter, dann Strg+D — so steht er in keiner Befehlszeile.

   Der Hub läuft im Container als Benutzer `node` (Kennung 1000): jede Datei braucht diesen
   Besitzer. `sudo cp -a` behält ihn aus dem Stand; einen Schlüssel, den root besitzt, liest der Hub
   nicht und startet nicht.
5. **Den Hub starten:** `sudo docker compose start`, dann
   `sudo docker compose ps` bis `(healthy)`. Er liest die alte Datenbank mit dem alten Schlüssel;
   Konten, Hosts, Ziele und Pläne sind wieder da, die Agenten verbinden sich mit ihren Tokens.
   Stammt die Datenbank von einer älteren Version als das Image, hebt der Start sie an.

Ohne Teil 2 des Kits ist die gesicherte Datenbank nicht lesbar: dann den Hub neu einrichten und
jeden Host neu anbinden; die alten Stände holt **Repository einbinden** zurück. Ohne die alte CA
(`tls/`) müssen alle Hosts über **Reparieren** neu angebunden werden.

Wer den Hub zusätzlich selbst sichert: beide Volumes, getrennt voneinander — `maxsedo-data` mit der
Datenbank und `maxsedo-env` mit `secret.key` und der CA —, bei gestopptem Hub
(`sudo docker compose stop`, danach `start`).

### Den Hub auf eine neue Maschine umziehen
Ab 10.1, ohne einen Host neu anzubinden; die Agenten brauchen dafür die Version 10.1.
1. Am bisherigen Hub: **Einstellungen → Hub → Umzug des Hubs → „1. Umzugspaket erstellen“**: eine
   Passphrase (mindestens 12 Zeichen) zweimal eingeben, „Paket herunterladen“. Das Paket enthält
   Datenbank, Schlüssel der Zugangsdaten, CA und Zertifikat, verschlüsselt; ohne Passphrase ist es
   unlesbar.
2. Auf der neuen Maschine den Hub mit dem Installskript einrichten, **kein Konto anlegen**. Auf der
   Einrichtungsseite „Stattdessen einen bisherigen Hub übernehmen (Umzug)“: Einmal-Code aus
   `sudo docker logs maxsedo-hub`, Paket, Passphrase. Ohne Browser:
   `sudo docker exec -i maxsedo-hub node dist/admin/umzug.js ablegen < maxsedo-umzug.paket`, dann
   `sudo docker exec -i maxsedo-hub node dist/admin/umzug.js uebernehmen` und die Passphrase
   eingeben. Der neue Hub startet neu und kennt dieselben Konten, Hosts und Zugänge.
3. Am bisherigen Hub: **„3. Agenten schicken“** mit der Adresse des neuen Hubs (Name oder IP, auf
   Wunsch `:Port`), einer Frist (1 bis 60 Minuten) und, nur wenn der neue Hub eine eigene CA hat,
   deren PEM. Der bisherige Hub prüft vorher, dass der neue mit seiner Datenbank läuft. Jeder Agent
   probiert den neuen Hub und bleibt dort; gelingt es in der Frist nicht, kehrt er zurück und nennt
   den Grund. Agenten vor 10.1 ziehen nicht um: vorher **Agent-Update**.
4. Wenn alle Hosts beim neuen Hub stehen: **„Abschließen“**. Danach weist der bisherige Hub
   umgezogene Agenten ab; er kann abgeschaltet werden. Bis dahin ist er der Weg zurück.


## 7. Lizenz
maxsedo ist kostenlos nutzbar, ohne Gewähr; der Quelltext ist nicht offen: [LIZENZ.md](LIZENZ.md).
Die Lizenzen der enthaltenen Software Dritter stehen in [FREMDLIZENZEN.md](FREMDLIZENZEN.md); beide
Dateien liegen auch im Image unter `/app/`.


## 8. Den Hub entfernen
1. Zuerst jeden Host über **Host entfernen** abmelden: das nimmt den Agenten und den Schlüssel des
   Hubs von den Hosts. Ein Host, der übrig bleibt, versucht weiter, seinen Hub zu erreichen.
2. Dann im Ordner der Compose-Datei `sudo docker compose down`.
3. Die Volumes löschen, wenn nichts davon gebraucht wird: `sudo docker volume ls` zeigt sie
   (`maxsedo_maxsedo-data`, `maxsedo_maxsedo-env`); gelöscht wird jedes mit
   `sudo docker volume rm <name>`. Mit ihnen sind Datenbank, Zugänge und CA weg.
