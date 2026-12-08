# maxsedo installieren und Hosts anbinden

maxsedo ist ein Panel für die eigenen Server: ein **Hub** (ein Container mit Oberfläche, API und
Datenbank) und ein **Agent** je angebundenem Host (ein systemd-Dienst). Über den Agenten sieht und
steuert der Hub Container, Images, Netze, Pakete, virtuelle Maschinen und Hardware des Hosts.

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

Der Rechner selbst wird danach in der Oberfläche über **Hosts → Host hinzufügen** angebunden
(Abschnitt 2).

### Der Ordner
Der Ort `/srv/docker/maxsedo` ist fest: **Deploy** und der Reiter **Dateien** arbeiten nur mit
Projekten unter `/srv/docker` (Abschnitt 3). Der Hub erscheint dort wie jedes Projekt; seinen
Ordner löscht maxsedo nicht, solange der Container ihn benutzt.

Eigene Ergänzungen — etwa eine feste Adresse und MAC im Docker-Netz — gehören in eine
`compose.override.yml` daneben, nicht in `compose.yml`. Compose liest sie beim Start mit, und der
**Deploy** aus der Oberfläche auch: er nimmt die Dateien, mit denen der Container gestartet wurde.
So bleibt `compose.yml` unverändert und lässt sich mit einer neuen Hauptversion ersetzen; auch eine
bestimmte Version wird dort festgelegt (Abschnitt 3, „Zurück zu einer früheren Version").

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
feste Adresse und MAC im Docker-Netz gehen über `compose.override.yml` (oben). Eine eigene Adresse
im LAN über macvlan unterstützt die Einrichtung nicht: ein Rechner erreicht seine eigenen
macvlan-Container nicht, der Hub also weder den Agenten noch per SSH den eigenen Rechner, und das
Zertifikat nennt nur `HUB_HOST`. Soll der Hub eine eigene Adresse haben, bekommt er eine eigene VM.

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
- SSH mit einem Benutzer, der root ist oder sudo hat (mit oder ohne Passwort).
- Der Hub erreicht den Host per SSH, der Host den Hub unter `https://<HUB_HOST>` (Port 443).

### Anbinden
In der Oberfläche **Hosts → Host hinzufügen**: Adresse, Benutzer und Passwort oder Schlüssel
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

### Was maxsedo auf dem Host installiert und ändert
- **Voraussetzungen**, über den Paketmanager des Hosts, nur was fehlt: systemd und glibc werden
  geprüft, nicht installiert; dazu libatomic, bash, curl, GNU tar, gzip, GNU coreutils und
  util-linux; für die Hardware-Anzeige lm-sensors, smartmontools, pciutils, usbutils, dmidecode.
- **Docker** (wenn gewählt): bei apt und dnf aus der Paketquelle von Docker
  (`download.docker.com`, mit ihrem Signaturschlüssel), bei zypper und pacman aus der
  Distribution; der Dienst `docker` wird eingeschaltet.
- **libvirt** (wenn gewählt): QEMU/KVM mit libvirt aus der Distribution, dazu xorriso für den
  Seed von cloud-init; der Dienst wird eingeschaltet.
- **Der Agent** als systemd-Dienst `maxsedo-agent`, als root:
  - `/opt/maxsedo-agent` (der laufende Stand, ein Link) und `/opt/maxsedo-agent.d/` (die Stände;
    jeder bringt sein eigenes Node mit),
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
- VMs, die maxsedo nicht angelegt hat: es löscht sie nie und ändert ihre Definition nicht; starten,
  herunterfahren, neu starten oder ausschalten nur auf Knopfdruck, mit Bestätigung.
- Einen zweiten Paketmanager installiert maxsedo nie.

### Der gespeicherte Zugang
Damit **Reparieren** und **Entfernen** auch ohne laufenden Agenten gehen, speichert der Hub einen
Zugang zum Host: nicht das eingegebene Passwort, sondern einen eigenen Schlüssel, den er beim
Anbinden erzeugt und einträgt (siehe oben), verschlüsselt mit `secret.key`. Ein sudo-Passwort wird
nur gespeichert, wenn sudo eines verlangt. Gespeichert wird erst, wenn der Agent sich gemeldet hat
und ein Login mit dem neuen Schlüssel gelungen ist.

### Nach dem Anbinden
Alles Weitere läuft über den Agenten, nicht mehr über SSH. Jeder Host hat dieselben Reiter:
Übersicht, Hardware, Container, Images, Netzwerke, VMs, **Software**, Logs und Terminal.
**Software** zeigt in einer Liste alle installierten Pakete mit verfügbarem Update und Quelle,
dazu die Voraussetzungen und Rollen; darüber die Aktionen und das Node des Agenten und des Hosts.
Ein Container zeigt unter **Dateien** seinen Projektordner zum Bearbeiten und Deployen. Fehlt Docker, bieten Container, Images und Netzwerke die Installation an; fehlt libvirt auf
einem Host, der virtualisieren kann, der Reiter **VMs** — kann er es nicht, sagt der Reiter das.

### VMs und Projekte anlegen
- **VM anlegen** (Reiter **VMs**, Host mit libvirt auf x86_64): aus einem Cloud-Image (Debian 13,
  Ubuntu 24.04) oder einer ISO aus einem Pool des Hosts; vCPU, Arbeitsspeicher, Platte, Netz. Aus
  einem Cloud-Image richtet cloud-init einen Benutzer mit sudo und deinen öffentlichen
  SSH-Schlüsseln ein — ohne Passwort. Alles liegt im Pool `maxsedo` unter
  `/var/lib/libvirt/maxsedo`; die VM startet mit UEFI. Aus einer ISO ist der Installer per VNC
  am Host auf `127.0.0.1` erreichbar (SSH-Tunnel), sonst über die serielle **Konsole**.
- Kennt der Host die Adresse der VM, bindet **Als Host anbinden** sie an wie jeden Host, mit
  Adresse und Benutzer vorbelegt; angemeldet wird mit deinem privaten Schlüssel.
- Die VM, in der der Hub selbst läuft, lässt sich in maxsedo nur starten.
- **Löschen** gibt es nur für eine VM, die maxsedo angelegt hat, nur ausgeschaltet und nur, wenn
  keine andere VM ihre Platte benutzt: es
  entfernt ihre Definition, Platte, Seed, NVRAM und ihr AppArmor-Profil, sonst nichts. maxsedo sichert vorher nichts.
- **Projekt anlegen** (Container): ein Ordner `/srv/docker/<name>` mit einer `compose.yaml`,
  angelegt als Besitzer von `/srv/docker`, nach einer Prüfung durch `docker compose config`; ein
  bestehender Ordner wird nie überschrieben — gibt es ihn schon und benutzt ihn kein Container,
bietet der Dialog an, ihn zu ersetzen. Danach auf Wunsch der Deploy. Eine `env_file` braucht
beim Anlegen `required: false`. Weitere Dateien kommen
  im Reiter **Dateien** des Containers dazu; entfernt wird ein Projekt über seine Container und
  „Ordner löschen".

### Host bearbeiten
**Bearbeiten** auf der Seite des Hosts: Name; SSH-Zugang neu hinterlegen (gespeichert erst nach
gelungener Verbindung zu genau diesem Host) oder löschen; den Hostkey ansehen und vergessen (nach
dem Neuaufsetzen des Hosts); ein neues Agent-Token ausstellen.

### Reparieren und Entfernen
- **Reparieren** installiert den Agenten über SSH neu, mit dem gespeicherten Zugang oder einem
  eingegebenen. Für einen Host, dessen Agent nicht mehr läuft.
- **Host entfernen** startet auf dem Host die Deinstallation des Agenten; der Host meldet sich danach
  selbst ab, und der Hub nimmt den Schlüssel des Hubs aus `authorized_keys`.
- Was nach dem Entfernen bleibt: Voraussetzungen, Docker und libvirt samt Containern und VMs, die
  Paketquelle von Docker. maxsedo deinstalliert keine Rollen: der Weg zurück ginge über die
  Container und VMs des Hosts.


## 3. Aktualisieren

Hub und Agenten gehören zusammen: erst den Hub, dann die Agenten. Der Agent hat eine eigene
Versionsnummer und steigt nur, wenn sich an ihm etwas ändert; welcher Agent zu einem Hub gehört,
nennt der [Changelog](changelog.md) je Version (8.10.0: Agent 8.8.0). Hat ein Host einen älteren,
bietet das Menü seiner Seite **Agent-Update auf <Version>** an. Ein Agent mit älterer Version läuft
weiter; was er noch nicht kann, bietet der Hub für diesen Host nicht an.

### Über die Oberfläche
Voraussetzung: der Rechner des Hubs ist selbst als Host angebunden (das Installskript tut das;
sonst Abschnitt 2).
1. Unter **Container** zeigt `maxsedo-hub` „Update verfügbar", sobald es eine neue Version 8.x gibt.
2. **Deploy** an diesem Container: der Agent des Rechners lädt das neue Image und startet den Hub
   neu. Die Oberfläche verbindet sich danach von selbst wieder.
3. Je Host **Agent-Update**. Der Agent lädt sein Bundle vom Hub, prüft dessen Signatur mit dem
   Schlüssel des Hosts und schaltet erst um, wenn der Hub den neuen Stand bestätigt; sonst läuft
   der vorige weiter.

### Von Hand
Im Ordner der Compose-Datei:

```bash
sudo docker compose pull && sudo docker compose up -d
```

Danach je Host **Agent-Update**. Was eine Version verlangt, steht in [changelog.md](changelog.md)
unter „Aktualisieren". Eine neue Hauptversion (9) kommt nicht über den Tag `8`: dafür wird der Tag
in der Compose-Datei bewusst geändert.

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
die Datenbank aus der eigenen Sicherung zurück (Abschnitt 5). Der Changelog nennt das je Version.
Für arm64 gibt es das Image ab 8.10.0, eine frühere Version nur für x86_64. Wieder nach vorn: die
Zeile `image` aus der `compose.override.yml` nehmen und `sudo docker compose up -d`.


## 4. Sicherheit
- **Der Hub steuert jeden angebundenen Host als root.** Wer den Hub bedienen kann, kann jeden Host
  bedienen. Den Hub nie ins Internet stellen (keine Portweiterleitung); von außen nur über ein VPN.
- **Die Oberfläche über http** (Port 8091) überträgt das Passwort im LAN unverschlüsselt. Über
  https mit der CA des Hubs (Abschnitt 1, „Die CA auf den eigenen Geräten") ist sie verschlüsselt.
- **Ein Konto:** das Admin-Konto des ersten Starts. Fehlversuche bremsen die Anmeldung.
- **Agenten** verbinden sich nur zu ihrem Hub, über TLS mit der CA des Hubs und einem eigenen Token
  je Host. Bundles nehmen sie nur mit gültiger Signatur von maxsedo an.
- **Nach außen** sprechen Hub und Agenten nur, was „Verbindungen des Hubs nach außen" nennt;
  nichts davon geht an maxsedo.


## 5. Sicherung
maxsedo sichert sich nicht selbst. In die eigene Sicherung gehören beide Volumes, getrennt
voneinander: `maxsedo-data` mit der Datenbank (Hosts, verschlüsselte Zugänge, Konto) und
`maxsedo-env` mit `secret.key` (der Schlüssel zu den Zugängen) und der CA. Gesichert wird bei
gestopptem Hub (`sudo docker compose stop`, danach `start`). Ohne die CA müssen alle Hosts über
**Reparieren** neu angebunden werden.


## 6. Lizenz
maxsedo ist kostenlos nutzbar, ohne Gewähr; der Quelltext ist nicht offen: [LIZENZ.md](LIZENZ.md).
Die Lizenzen der enthaltenen Software Dritter stehen in [FREMDLIZENZEN.md](FREMDLIZENZEN.md); beide
Dateien liegen auch im Image unter `/app/`.


## 7. Den Hub entfernen
1. Zuerst jeden Host über **Host entfernen** abmelden: das nimmt den Agenten und den Schlüssel des
   Hubs von den Hosts. Ein Host, der übrig bleibt, versucht weiter, seinen Hub zu erreichen.
2. Dann im Ordner der Compose-Datei `sudo docker compose down`.
3. Die Volumes löschen, wenn nichts davon gebraucht wird: `sudo docker volume ls` zeigt sie
   (`maxsedo_maxsedo-data`, `maxsedo_maxsedo-env`); gelöscht wird jedes mit
   `sudo docker volume rm <name>`. Mit ihnen sind Datenbank, Zugänge und CA weg.
