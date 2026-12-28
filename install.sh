#!/bin/bash
# maxsedo installieren: der Hub als Container, dieser Rechner als erste Maschine.
#
#   curl -fsSL https://raw.githubusercontent.com/maxvelop/maxSedo/main/install.sh | sudo bash
#
# Was das Skript auf diesem Rechner tut, in dieser Reihenfolge:
#   1. Prüfen, bevor etwas geändert wird: Adresse, Ordner, Ports, Hypervisor, die Quellen im Netz
#      (ghcr.io für das Image, download.docker.com für Docker).
#   2. Docker installieren, wenn es fehlt: unter Debian, Ubuntu, Fedora und RHEL-artigen aus der
#      Paketquelle von Docker, unter openSUSE und Arch aus der Distribution. Ein vorhandenes
#      Docker bleibt, wie es ist. Auf einem Hypervisor (Proxmox VE, libvirt) installiert es
#      Docker nicht: Docker kann dort VMs vom Netz trennen.
#   3. /srv/docker/maxsedo anlegen, mit compose.yml und .env (HUB_HOST, TZ, HUB_TLS_PORT). Was dort
#      schon steht, bleibt unverändert; fehlt in einer vorhandenen .env HUB_HOST oder ein nötiges
#      HUB_TLS_PORT, kommt die Zeile dazu.
#   4. Den Hub starten: Container maxsedo-hub, Volumes maxsedo-data und maxsedo-env.
#   5. Diesen Rechner als erste Maschine anbinden: der Agent als systemd-Dienst maxsedo-agent (root).
#   6. Adresse, Einmal-Code für das erste Konto und Fingerabdruck der CA nennen.
#
# Parameter, als Umgebung vor "bash":
#   HUB_HOST=<adresse>                 die Adresse dieses Rechners im LAN; ohne Angabe die der
#                                      Standardroute, wenn sie eine private Adresse ist
#   HUB_TLS_PORT=<port>                der Port für Agenten und https (Vorgabe 443; ist 443 belegt
#                                      und kein Port genannt, 8443, wenn er frei ist)
#   https_proxy=http://<proxy>:<port>  der Proxy, wenn dieser Rechner nur über ihn nach außen kommt, dazu auf
#                                      Wunsch no_proxy=<ausnahmen>. Er gilt für diesen Lauf, für ein hier
#                                      installiertes Docker (/etc/docker/daemon.json) und für den Hub
#                                      (Einstellungen - Hub - Proxy und eigene CA). sudo reicht ihn nur weiter,
#                                      wenn er wie die anderen Parameter vor "bash" steht - oder, aus der
#                                      Umgebung des Terminals: sudo --preserve-env=https_proxy,no_proxy bash.
#                                      Ein Proxy mit Anmeldung (<benutzer>:<passwort>@ vor <proxy>) kommt
#                                      nur auf diesem zweiten Weg: vor "bash" stünde das Passwort in der
#                                      Prozessliste und im Protokoll von sudo.
#   MAXSEDO_OHNE_AGENT=1               Schritt 5 auslassen
#   MAXSEDO_DOCKER_AUF_HYPERVISOR=1    Docker auch auf einem Hypervisor installieren
#
# Ein zweiter Lauf ändert nichts, was schon steht. Jeder Schritt von Hand: installation.md.
# Exit: 0 fertig · 1 abgebrochen, mit dem Grund · 3 der Hub läuft, dieser Rechner ist nicht angebunden.
set -eu

main() {
  export LC_ALL=C
  ORDNER=/srv/docker/maxsedo
  CONTAINER=maxsedo-hub
  sag() { printf '[maxsedo] %s\n' "$*"; }
  ende() { printf '[maxsedo] FEHLER: %s\n' "$*" >&2; exit 1; }
  hub_da() { command -v docker >/dev/null 2>&1 && docker container inspect "$CONTAINER" >/dev/null 2>&1; }

  [ "$(id -u)" -eq 0 ] || ende "als root ausführen: ... | sudo bash"
  [ "$(uname -s)" = Linux ] || ende "maxsedo läuft nur unter Linux"
  case "$(uname -m)" in
    x86_64|aarch64) ;;
    *) ende "die Architektur $(uname -m) wird nicht unterstützt (x86_64, aarch64)" ;;
  esac

  # ── 1. Prüfen, bevor etwas geändert wird ──
  for name in compose.yaml docker-compose.yml docker-compose.yaml; do
    [ ! -e "$ORDNER/$name" ] || ende "in $ORDNER liegt schon $name: dort steht eine eigene Installation, und dieses Skript ändert sie nicht."
  done

  VORGABE=${HUB_HOST:-}
  BESTAND=""
  if [ -f "$ORDNER/.env" ]; then
    # Die letzte Zeile gilt, wie bei Compose. Keine Zeile ist kein Fehler: dann kommt sie unten dazu.
    ZEILE=$(tr -d '\r' < "$ORDNER/.env" | grep -E '^[[:space:]]*(export[[:space:]]+)?HUB_HOST[[:space:]]*=' | tail -n 1 || true)
    if [ -n "$ZEILE" ]; then
      case "$ZEILE" in HUB_HOST=*) BESTAND=${ZEILE#HUB_HOST=} ;; esac
      case "$BESTAND" in
        ""|*[!A-Za-z0-9.:-]*) ende "in $ORDNER/.env steht HUB_HOST in einer Form, die dieses Skript nicht liest (Anführungszeichen, Kommentar, export, Leerzeichen). Dort schlicht HUB_HOST=<adresse> eintragen und erneut starten." ;;
      esac
    fi
  fi
  if [ -n "$BESTAND" ]; then
    [ -z "$VORGABE" ] || [ "$VORGABE" = "$BESTAND" ] \
      || ende "in $ORDNER/.env steht HUB_HOST=$BESTAND, verlangt ist $VORGABE. Die Adresse dort ändern und erneut starten."
    ADRESSE=$BESTAND
  elif [ -n "$VORGABE" ]; then
    ADRESSE=$VORGABE
  else
    # Die Quelladresse der Standardroute; 192.0.2.1 ist eine Dokumentationsadresse, gesendet wird nichts.
    ADRESSE=$(ip -4 -o route get 192.0.2.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -n 1)
    [ -n "$ADRESSE" ] || ende "die Adresse dieses Rechners ließ sich nicht bestimmen (keine Standardroute über IPv4). Mit Angabe starten: ... | sudo HUB_HOST=<adresse> bash"
    case "$ADRESSE" in
      10.*|192.168.*|172.1[6-9].*|172.2[0-9].*|172.3[01].*) ;;
      *) ende "die Adresse der Standardroute ($ADRESSE) ist keine private Adresse (10.x, 172.16-31.x, 192.168.x). maxsedo gehört ins eigene Netz, nie ins Internet. Soll es diese Adresse sein, ausdrücklich angeben: ... | sudo HUB_HOST=$ADRESSE bash" ;;
    esac
  fi
  case "$ADRESSE" in
    ""|*[!A-Za-z0-9.:-]*) ende "HUB_HOST hat keine gültige Form (ein Name oder eine IPv4-Adresse, ohne Schema, Port und Pfad)" ;;
    *:*:*) ende "HUB_HOST ist eine IPv6-Adresse; maxsedo verlangt einen Namen oder eine IPv4-Adresse. Für IPv6 dem Rechner einen Namen mit AAAA-Eintrag geben und ihn nennen: ... | sudo HUB_HOST=<name> bash" ;;
    *:*) ende "HUB_HOST nennt einen Port; verlangt ist nur die Adresse (den Port für Agenten nennt HUB_TLS_PORT)" ;;
  esac

  # Der Port für Agenten und https: angegeben, aus der .env, sonst 443 — oder 8443, wenn 443 belegt ist.
  TLS_VORGABE=${HUB_TLS_PORT:-}
  TLS_BESTAND=""
  if [ -f "$ORDNER/.env" ]; then
    ZEILE=$(tr -d '\r' < "$ORDNER/.env" | grep -E '^[[:space:]]*(export[[:space:]]+)?HUB_TLS_PORT[[:space:]]*=' | tail -n 1 || true)
    if [ -n "$ZEILE" ]; then
      case "$ZEILE" in HUB_TLS_PORT=*) TLS_BESTAND=${ZEILE#HUB_TLS_PORT=} ;; esac
      case "$TLS_BESTAND" in
        ""|*[!0-9]*) ende "in $ORDNER/.env steht HUB_TLS_PORT in einer Form, die dieses Skript nicht liest. Dort schlicht HUB_TLS_PORT=<port> eintragen und erneut starten." ;;
      esac
    fi
  fi
  if [ -n "$TLS_BESTAND" ]; then
    [ -z "$TLS_VORGABE" ] || [ "$TLS_VORGABE" = "$TLS_BESTAND" ] \
      || ende "in $ORDNER/.env steht HUB_TLS_PORT=$TLS_BESTAND, verlangt ist $TLS_VORGABE. Den Port dort ändern und erneut starten."
    TLS=$TLS_BESTAND
  else
    TLS=${TLS_VORGABE:-443}
  fi
  case "$TLS" in
    ""|*[!0-9]*|0*) ende "HUB_TLS_PORT ist keine Portnummer (1 bis 65535)" ;;
  esac
  [ "$TLS" -le 65535 ] || ende "HUB_TLS_PORT ist keine Portnummer (1 bis 65535)"
  [ "$TLS" != 8091 ] || ende "HUB_TLS_PORT darf nicht 8091 sein: dort lauscht die Oberfläche"

  belegt() { [ -n "$(ss -Hltn "sport = :$1" 2>/dev/null)" ]; }
  if ! hub_da && command -v ss >/dev/null 2>&1; then
    ! belegt 8091 || ende "Port 8091 ist auf diesem Rechner belegt; dort lauscht die Oberfläche von maxsedo. Wer ihn hält: ss -ltnp 'sport = :8091'"
    if belegt "$TLS"; then
      if [ "$TLS" = 443 ] && [ -z "$TLS_VORGABE" ] && [ -z "$TLS_BESTAND" ] && ! belegt 8443; then
        TLS=8443
        sag "Port 443 ist belegt (etwa von einem Reverse-Proxy); Agenten und https nehmen 8443. Eine Firewall zwischen den Maschinen und diesem Rechner muss 8443/tcp durchlassen."
      else
        ende "Port $TLS ist auf diesem Rechner belegt; maxsedo braucht ihn für Agenten und https. Wer ihn hält: ss -ltnp 'sport = :$TLS'. Einen anderen wählen: ... | sudo HUB_TLS_PORT=<port> bash"
      fi
    fi
  fi
  # So erreichen die Agenten den Hub: die Adresse, mit Port, wenn er nicht 443 ist.
  if [ "$TLS" = 443 ]; then AGENT_ADRESSE=$ADRESSE; else AGENT_ADRESSE="$ADRESSE:$TLS"; fi

  if ! command -v docker >/dev/null 2>&1; then
    [ ! -x /usr/bin/midclt ] || ende "TrueNAS lässt keine Pakete installieren: der Hub gehört dort in eine VM."
    if [ "${MAXSEDO_DOCKER_AUF_HYPERVISOR:-0}" != 1 ] && { command -v pveversion >/dev/null 2>&1 || command -v virsh >/dev/null 2>&1; }; then
      ende "dieser Rechner ist ein Hypervisor (Proxmox VE oder libvirt), und Docker fehlt. Docker setzt die Weiterleitung der Firewall auf DROP und kann VMs an einer Bridge vom Netz trennen: der Hub gehört hier in eine VM. Trotzdem auf diesem Rechner: ... | sudo MAXSEDO_DOCKER_AUF_HYPERVISOR=1 bash"
    fi
  fi

  # Die Quellen im Netz. Der Proxy dieses Laufs steht in der Umgebung; in einer Meldung steht er nie
  # mit seiner Anmeldung (PROXY_ORT).
  PROXY=${https_proxy:-${HTTPS_PROXY:-}}
  AUSNAHMEN=${no_proxy:-${NO_PROXY:-}}
  case "$PROXY" in
    "") ;;
    *[!A-Za-z0-9._~:/@%+=-]*) ende "https_proxy hat keine gültige Form: http://name:port, mit Anmeldung benutzer:passwort@ vor dem Namen (Sonderzeichen in Benutzer und Passwort als %XX)" ;;
    *@*@*|*://*/*@*) ende "https_proxy hat keine gültige Form: in Benutzer und Passwort stehen @ und / als %40 und %2F" ;;
    http://?*|https://?*) ;;
    *) ende "https_proxy hat keine gültige Form: http://name:port, mit Anmeldung benutzer:passwort@ vor dem Namen" ;;
  esac
  case "$AUSNAHMEN" in
    *[!A-Za-z0-9.*:,/_\ -]*) ende "no_proxy hat keine gültige Form (Namen und Adressen, mit Komma getrennt)" ;;
  esac
  # Alles bis zum letzten @ ist Anmeldung: so steht auch von einem Passwort mit Sonderzeichen nichts in einer Meldung.
  PROXY_ORT=$(printf %s "$PROXY" | sed 's|^\([a-z]*://\).*@|\1|')
  # Der Exit-Code von curl als Satz (5, 6, 7, 35 und 56 an curl 8.14 gemessen, 28 und 60 nach seinem Handbuch).
  netz_grund() {
    case "$1" in
      5) echo "der Name des Proxys lässt sich nicht auflösen" ;;
      6) echo "der Name lässt sich nicht auflösen (DNS)" ;;
      7) if [ -n "$PROXY" ]; then echo "der Proxy $PROXY_ORT nimmt keine Verbindung an"
         else echo "keine Verbindung (eine Firewall sperrt den Weg, oder dieser Rechner kommt nur über einen Proxy nach außen)"; fi ;;
      28) echo "keine Antwort in 15 s (eine Firewall verwirft die Anfrage, oder dieser Rechner kommt nur über einen Proxy nach außen)" ;;
      35) echo "die verschlüsselte Verbindung bricht ab (eine Firewall sperrt oder untersucht sie)" ;;
      56) if [ -z "$PROXY" ]; then echo "die Verbindung bricht ab"
          elif [ "$2" = 407 ]; then echo "der Proxy $PROXY_ORT verlangt eine Anmeldung (in https_proxy steht sie als <benutzer>:<passwort>@ vor dem Namen des Proxys)"
          else echo "der Proxy $PROXY_ORT lehnt das Ziel ab (Antwort ${2:-unbekannt})"; fi ;;
      60) echo "das Zertifikat ist diesem Rechner nicht vertraut (untersucht eine Firewall die Verbindung, gehört ihre CA in den Zertifikatsspeicher dieses Rechners)" ;;
      *) echo "curl endete mit $1" ;;
    esac
  }
  # $1 die Adresse, $2 was von dort kommt. Jede Antwort des Servers zählt als erreichbar. Ohne curl
  # (das Skript kam auf anderem Weg) zeigt sich dasselbe erst am Schritt selbst.
  quelle_pruefen() {
    command -v curl >/dev/null 2>&1 || return 0
    AUSGANG=0
    ANTWORT=$(curl -sS -o /dev/null -w '%{http_connect}' --connect-timeout 10 --max-time 15 "$1" 2>/dev/null) || AUSGANG=$?
    [ "$AUSGANG" -ne 0 ] || return 0
    QUELLE=${1#https://}
    QUELLE=${QUELLE%%/*}
    if [ -n "$PROXY" ]; then WEG="Der Proxy dieses Laufs ist $PROXY_ORT."
    else WEG="Kommt dieser Rechner nur über einen Proxy nach außen, ihn nennen: ... | sudo https_proxy=http://<proxy>:<port> bash"; fi
    ende "$QUELLE ist von diesem Rechner nicht erreichbar: $(netz_grund "$AUSGANG" "$ANTWORT"). Von dort kommt $2; geändert wurde nichts. $WEG"
  }
  # Nur vor der ersten Installation: steht die Compose-Datei schon, nennt sie das Image, und Schritt 4 meldet.
  if ! hub_da && [ ! -e "$ORDNER/compose.yml" ]; then
    if ! command -v docker >/dev/null 2>&1; then
      quelle_pruefen https://ghcr.io/v2/ "das Image des Hubs"
      if command -v apt-get >/dev/null 2>&1 || command -v dnf >/dev/null 2>&1; then quelle_pruefen https://download.docker.com/ "Docker"; fi
    elif ! docker image inspect "ghcr.io/maxvelop/maxsedo-hub:latest" >/dev/null 2>&1; then
      quelle_pruefen https://ghcr.io/v2/ "das Image des Hubs"
    fi
  fi

  ARBEIT=$(mktemp -d)
  [ -n "$ARBEIT" ] || ende "kein Arbeitsordner (mktemp)"
  trap '[ -n "$ARBEIT" ] && rm -rf -- "$ARBEIT"' EXIT

  # ── 2. Docker ──
  DOCKER_NEU=0
  if ! command -v docker >/dev/null 2>&1; then
    DOCKER_NEU=1
    sag "Docker fehlt und wird installiert ..."
    cat > "$ARBEIT/rolle-docker.sh" <<'MAXSEDO_ROLLE_DOCKER'
set -eu
export LC_ALL=C DEBIAN_FRONTEND=noninteractive
osr() { sed -n "s/^$1=//p" /etc/os-release 2>/dev/null | head -n 1 | tr -d '"'; }
ID=$(osr ID); ID_LIKE=$(osr ID_LIKE); CODENAME=$(osr VERSION_CODENAME); UBUNTU_CODENAME=$(osr UBUNTU_CODENAME)
case "$ID$ID_LIKE" in *[!A-Za-z0-9._\ -]*) echo "FEHLER os-release hat eine unbekannte Form"; exit 2 ;; esac
case "$CODENAME$UBUNTU_CODENAME" in *[!a-z0-9]*) echo "FEHLER os-release hat eine unbekannte Form"; exit 2 ;; esac
PM=""
for p in apt-get dnf zypper pacman; do command -v "$p" >/dev/null 2>&1 && { PM=$p; break; }; done
[ -n "$PM" ] || { echo "FEHLER kein Paketmanager erkannt"; exit 2; }
ist() { case " $ID $ID_LIKE " in *" $1 "*) return 0 ;; esac; return 1; }
# Der Index von apt. Laesst er sich nicht ganz erneuern (eine fremde Paketquelle antwortet nicht oder ihr
# Schluessel ist abgelaufen), haelt das die Rolle nicht auf: installiert wird aus dem Index, der da ist.
index_neu() { apt-get update -q || echo "WARNUNG apt-get update gescheitert - weiter mit dem vorhandenen Index"; }
dienst_an() {
  # Ein Dienst, der beim Einschalten scheitert, ist kein Abbruch der Installation: der Agent
  # erkennt die Rolle am erreichbaren Dienst, nicht an diesem Lauf.
  systemctl enable --now "$@" || echo "WARNUNG $* nicht gestartet - systemctl status $1"
}

if command -v docker >/dev/null 2>&1; then echo "OK Docker ist schon installiert: $(docker --version)"; exit 0; fi
case "$PM" in
  apt-get)
    if ist ubuntu; then REPO=ubuntu; SUITE=$UBUNTU_CODENAME; [ -n "$SUITE" ] || SUITE=$CODENAME
    elif ist debian || ist raspbian; then REPO=debian; SUITE=$CODENAME
    else echo "FEHLER Docker: $ID ist weder Debian noch Ubuntu"; exit 2; fi
    [ -n "$SUITE" ] || { echo "FEHLER Docker: kein Codename in os-release"; exit 2; }
    index_neu
    apt-get install -y -q --no-install-recommends ca-certificates curl
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL --max-time 60 "https://download.docker.com/linux/$REPO/gpg" -o /etc/apt/keyrings/docker.asc
    chmod a+r /etc/apt/keyrings/docker.asc
    printf 'Types: deb\nURIs: https://download.docker.com/linux/%s\nSuites: %s\nComponents: stable\nArchitectures: %s\nSigned-By: /etc/apt/keyrings/docker.asc\n' \
      "$REPO" "$SUITE" "$(dpkg --print-architecture)" > /etc/apt/sources.list.d/docker.sources
    index_neu
    apt-get install -y -q docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    ;;
  dnf)
    # RHEL-artige zuerst: Rocky und Alma tragen in ID_LIKE auch „fedora" (gemessen an Rocky 9),
    # die Quelle für Fedora hat für sie aber keine Pakete (404).
    if [ "$ID" = rhel ]; then REPO=rhel
    elif ist rhel || ist centos; then REPO=centos
    elif ist fedora; then REPO=fedora
    else echo "FEHLER Docker: $ID ist weder Fedora noch RHEL-artig"; exit 2; fi
    curl -fsSL --max-time 60 "https://download.docker.com/linux/$REPO/docker-ce.repo" -o /etc/yum.repos.d/docker-ce.repo
    dnf -y install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    ;;
  zypper) zypper -n install -l docker docker-compose docker-buildx ;;
  pacman) pacman -S --needed --noconfirm docker docker-compose docker-buildx ;;
  *) echo "FEHLER Docker: mit $PM nicht angeboten"; exit 2 ;;
esac
dienst_an docker
echo "OK Docker installiert: $(docker --version)"
MAXSEDO_ROLLE_DOCKER
    bash "$ARBEIT/rolle-docker.sh" </dev/null \
      || ende "Docker ließ sich nicht installieren (Meldung oben). Von Hand nach https://docs.docker.com/engine/install/ - danach dieses Skript erneut starten."
  fi
  docker info >/dev/null 2>&1 || ende "Docker ist installiert, aber der Dienst antwortet nicht (systemctl status docker)"
  docker compose version >/dev/null 2>&1 \
    || ende "das Compose-Plugin fehlt (docker compose). Paket: docker-compose-plugin aus der Paketquelle von Docker; bei Docker aus der Distribution deren Paket (docker-compose-v2 oder docker-compose)."

  # Das Image lädt der Docker-Dienst, nicht dieses Skript: er braucht den Proxy selbst. Einem Docker,
  # das dieser Lauf installiert hat, trägt er ihn ein; ein vorhandenes bleibt, wie es ist.
  DIENST_PROXY=""
  if [ -n "$PROXY" ]; then
    # Leer heißt: keiner eingestellt, oder ein Docker, das das Feld nicht nennt.
    DIENST_PROXY=$(docker info --format '{{.HTTPSProxy}}' 2>/dev/null || true)
    if [ -z "$DIENST_PROXY" ] && [ "$DOCKER_NEU" = 1 ] && [ ! -e /etc/docker/daemon.json ]; then
      mkdir -p /etc/docker || ende "/etc/docker ließ sich nicht anlegen"
      NEU=$(mktemp /etc/docker/daemon.json.XXXXXX) || ende "/etc/docker/daemon.json ließ sich nicht anlegen"
      # Die Datei kann die Anmeldung am Proxy tragen: mktemp legt sie mit 600 an, und so bleibt sie.
      {
        printf '{\n  "proxies": {\n    "http-proxy": "%s",\n    "https-proxy": "%s"' "$PROXY" "$PROXY"
        [ -z "$AUSNAHMEN" ] || printf ',\n    "no-proxy": "%s"' "$AUSNAHMEN"
        printf '\n  }\n}\n'
      } > "$NEU" && mv "$NEU" /etc/docker/daemon.json || ende "/etc/docker/daemon.json ließ sich nicht schreiben"
      if ! systemctl restart docker || ! docker info >/dev/null 2>&1; then
        # Die Datei dieses Laufs wieder weg (vorher gab es keine): sonst bliebe Docker unten, und ein zweiter
        # Lauf fasste sie nicht mehr an.
        rm -f /etc/docker/daemon.json
        systemctl restart docker >/dev/null 2>&1 || sag "Docker startet auch ohne die Einstellung nicht (systemctl status docker)."
        ende "Docker startet mit dem Proxy nicht. Die Einstellung in /etc/docker/daemon.json ist wieder entfernt; den Proxy prüfen und erneut starten (journalctl -u docker)."
      fi
      DIENST_PROXY=$PROXY_ORT
      sag "Docker lädt Images über den Proxy $PROXY_ORT (/etc/docker/daemon.json)."
    fi
  fi

  # ── 3. Ordner ──
  mkdir -p "$ORDNER" || ende "$ORDNER ließ sich nicht anlegen"
  cat > "$ARBEIT/compose.yml" <<'MAXSEDO_COMPOSE'
# maxsedo — Compose-Datei für den Hub. Anleitung: installation.md.
#
# Das Installskript (install.sh) legt diese Datei nach /srv/docker/maxsedo; von Hand geht es ebenso.
# Das Image ist öffentlich, für x86_64 und arm64; es braucht kein Konto und kein Token.
# Der Tag `latest` folgt jeder freigegebenen Version, auch einer neuen Hauptversion (changelog.md nennt,
# was sie verlangt). Wer festlegen will: `:10` bleibt in der Hauptversion 10, `:10.4.0` bei genau dieser.
# Diese Datei bleibt, wie sie ist: Eigenes und ein festgelegter Tag stehen in einer
# compose.override.yml daneben (installation.md, „Bei einer Version bleiben").
# Die Adresse, unter der die Agenten den Hub erreichen, steht in .env neben dieser Datei:
#   HUB_HOST=192.0.2.50
#   TZ=Europe/Berlin        (Zeitzone; ohne Zeile Europe/Berlin)
#   HUB_TLS_PORT=8443       (Port für Agenten und https, wenn 443 belegt ist; ohne Zeile 443)
# Der erste Start legt im Volume maxsedo-env den Schlüssel der Zugangsdaten, die CA und das
# Zertifikat des Hubs an und nennt im Log einen Einmal-Code für das erste Konto.
name: maxsedo
services:
  hub:
    image: "ghcr.io/maxvelop/maxsedo-hub:latest"
    container_name: maxsedo-hub
    restart: always
    environment:
      HUB_HOST: ${HUB_HOST:?HUB_HOST in .env setzen - die Adresse dieses Rechners im LAN}
      EINRICHTUNG_DIR: /app/env
      DB_PATH: /app/data/hub.db
      KLARTEXT_ADRESSE: 0.0.0.0
      PORT: 8091
      TLS_PORT: 443
      HUB_TLS_PORT: ${HUB_TLS_PORT:-443}
      TZ: ${TZ:-Europe/Berlin}
    ports:
      - "8091:8091"   # Oberfläche (http)
      - "${HUB_TLS_PORT:-443}:443"   # Agenten und Oberfläche über https mit der CA des Hubs
    volumes:
      - maxsedo-data:/app/data
      - maxsedo-env:/app/env
    mem_limit: 512m
    memswap_limit: 512m
    pids_limit: 128
    stop_grace_period: 30s
    init: true
    logging:
      driver: json-file
      options: { max-size: "10m", max-file: "5" }
    healthcheck:
      test: ["CMD", "wget", "-q", "-T", "4", "-O", "/dev/null", "http://127.0.0.1:8091/api/health"]
      interval: 30s
      timeout: 5s
      retries: 5
      start_period: 20s

volumes:
  maxsedo-data:
  maxsedo-env:
MAXSEDO_COMPOSE
  if [ ! -e "$ORDNER/compose.yml" ]; then
    NEU=$(mktemp "$ORDNER/.compose.XXXXXX") || ende "in $ORDNER lässt sich nicht schreiben"
    if cat "$ARBEIT/compose.yml" > "$NEU" && chmod 644 "$NEU" && mv -f "$NEU" "$ORDNER/compose.yml"; then
      sag "$ORDNER/compose.yml angelegt"
    else
      rm -f -- "$NEU"
      ende "$ORDNER/compose.yml ließ sich nicht schreiben"
    fi
  elif [ "$(sha256sum < "$ARBEIT/compose.yml")" != "$(sha256sum < "$ORDNER/compose.yml")" ]; then
    sag "HINWEIS: $ORDNER/compose.yml weicht von der Fassung dieses Skripts ab und bleibt, wie sie ist."
  fi
  if [ ! -e "$ORDNER/.env" ]; then
    # Ohne timedatectl oder ohne Antwort ist die Zone unbekannt: dann steht keine in der Datei,
    # und es gilt die Vorgabe der Compose-Datei.
    ZONE=$(timedatectl show -p Timezone --value 2>/dev/null || true)
    case "$ZONE" in *[!A-Za-z0-9_/+-]*) ZONE="" ;; esac
    NEU=$(mktemp "$ORDNER/.env.XXXXXX") || ende "in $ORDNER lässt sich nicht schreiben"
    if { printf 'HUB_HOST=%s\n' "$ADRESSE"; [ -z "$ZONE" ] || printf 'TZ=%s\n' "$ZONE"; [ "$TLS" = 443 ] || printf 'HUB_TLS_PORT=%s\n' "$TLS"; } > "$NEU" && chmod 644 "$NEU" && mv -f "$NEU" "$ORDNER/.env"; then
      sag "$ORDNER/.env angelegt (HUB_HOST=$ADRESSE${ZONE:+, TZ=$ZONE}$( [ "$TLS" = 443 ] || printf ', HUB_TLS_PORT=%s' "$TLS"))"
    else
      rm -f -- "$NEU"
      ende "$ORDNER/.env ließ sich nicht schreiben"
    fi
  elif [ -z "$BESTAND" ]; then
    # Nur anhängen, nach einem Zeilenende: Rechte und Inhalt der Datei bleiben.
    { [ -z "$(tail -c 1 "$ORDNER/.env")" ] || echo; printf 'HUB_HOST=%s\n' "$ADRESSE"; } >> "$ORDNER/.env" \
      || ende "$ORDNER/.env ließ sich nicht ergänzen"
    sag "$ORDNER/.env um HUB_HOST=$ADRESSE ergänzt"
  fi
  if [ "$TLS" != 443 ] && [ -z "$TLS_BESTAND" ] && [ -e "$ORDNER/.env" ] && ! grep -q '^HUB_TLS_PORT=' "$ORDNER/.env"; then
    { [ -z "$(tail -c 1 "$ORDNER/.env")" ] || echo; printf 'HUB_TLS_PORT=%s\n' "$TLS"; } >> "$ORDNER/.env" \
      || ende "$ORDNER/.env ließ sich nicht ergänzen"
    sag "$ORDNER/.env um HUB_TLS_PORT=$TLS ergänzt"
  fi

  # ── 4. Der Hub ──
  sag "Starte den Hub (beim ersten Mal wird das Image geladen) ..."
  if ! ( cd "$ORDNER" && docker compose up -d </dev/null ); then
    if [ -n "$PROXY" ] && [ -z "$DIENST_PROXY" ]; then
      ende "der Hub ließ sich nicht starten (Meldung oben). Dieser Lauf hat einen Proxy, der Docker-Dienst kennt keinen und lädt das Image ohne ihn. In /etc/docker/daemon.json eintragen: \"proxies\": { \"http-proxy\": \"http://<proxy>:<port>\", \"https-proxy\": \"http://<proxy>:<port>\" } - dann systemctl restart docker und dieses Skript erneut starten (https://docs.docker.com/engine/daemon/proxy/)."
    fi
    ende "der Hub ließ sich nicht starten (Meldung oben). Lädt Docker das Image nicht: eine Firewall muss diesem Rechner ghcr.io und pkg-containers.githubusercontent.com über 443 erlauben; hinter einem Proxy braucht ihn der Docker-Dienst selbst (https://docs.docker.com/engine/daemon/proxy/)."
  fi
  BEREIT=0
  for versuch in $(seq 1 60); do
    if docker exec "$CONTAINER" wget -q -T 4 -O /dev/null http://127.0.0.1:8091/api/health </dev/null 2>/dev/null; then BEREIT=1; break; fi
    sleep 2
  done
  if [ "$BEREIT" -ne 1 ]; then
    docker logs --tail 20 "$CONTAINER" 2>&1 | grep -v Einmal-Code >&2 || true   # ein leeres Log ist kein zweiter Fehler
    ende "der Hub antwortet nach 120 s nicht (Log oben; mehr: docker logs $CONTAINER)"
  fi
  sag "Der Hub läuft."
  # Der Hub braucht denselben Proxy (Update-Prüfung, neue Versionen, Benachrichtigungen): er übernimmt
  # ihn, solange keiner eingestellt ist, über die Standardeingabe - die Adresse kann ein Passwort tragen.
  if [ -n "$PROXY" ]; then
    if printf '%s\n%s\n' "$PROXY" "$AUSNAHMEN" | docker exec -i "$CONTAINER" node dist/admin/netz.js proxy-uebernehmen > "$ARBEIT/proxy.txt" 2>/dev/null; then
      while IFS= read -r zeile; do sag "Hub: $zeile"; done < "$ARBEIT/proxy.txt"
    else
      sag "Der Hub hat den Proxy dieses Laufs nicht übernommen. In der Oberfläche eintragen: Einstellungen - Hub - Proxy und eigene CA."
    fi
  fi

  # ── 5. Dieser Rechner als erste Maschine ──
  # ANGEBUNDEN nennt den Erfolg, GRUND das Scheitern; genau eines von beiden ist am Ende gesetzt.
  ANGEBUNDEN=""
  GRUND=""
  ist_online() {
    docker exec "$CONTAINER" node dist/admin/deploy.js hosts </dev/null 2>/dev/null \
      | awk -F '\t' -v id="$1" '$1 == id && $2 == "online" { da = 1 } END { exit !da }'
  }
  NAME=$(hostname 2>/dev/null || uname -n)
  KENNUNG=$(printf %s "$NAME" | tr '[:upper:]' '[:lower:]')
  if [ -f /etc/machine-id ]; then KENNUNG="$KENNUNG-$(head -c 8 /etc/machine-id)"; fi
  HOST_ID=$(printf %s "$KENNUNG" | tr -c 'A-Za-z0-9._-' '-' | cut -c1-64)
  if [ "${MAXSEDO_OHNE_AGENT:-0}" = 1 ]; then
    ANGEBUNDEN="nicht angebunden (MAXSEDO_OHNE_AGENT=1)"
  elif [ ! -d /run/systemd/system ]; then
    GRUND="ohne systemd läuft kein Agent"
  elif [ -z "$NAME" ]; then
    GRUND="der Name dieses Rechners ließ sich nicht bestimmen (hostname, uname -n)"
  else
    if [ -e /etc/systemd/system/maxsedo-agent.service ]; then
      # Ein Agent ist schon da. Gehört er zu einem anderen Hub, bleibt er. Gehört er zu diesem,
      # hat er 30 s, sich zu melden; meldet er sich nicht, wird er unten neu installiert.
      ANDERER=$(sed -n 's#^HUB_URL=wss://\([^/]*\)/ws$#\1#p' /etc/maxsedo-agent.env 2>/dev/null | head -n 1)
      if [ -n "$ANDERER" ] && [ "$ANDERER" != "$AGENT_ADRESSE" ]; then
        GRUND="hier läuft schon ein Agent für einen anderen Hub ($ANDERER); er bleibt, wie er ist"
      else
        for versuch in $(seq 1 15); do
          if ist_online "$HOST_ID"; then ANGEBUNDEN="ist schon angebunden als $HOST_ID"; break; fi
          sleep 2
        done
      fi
    fi
    if [ -z "$ANGEBUNDEN" ] && [ -z "$GRUND" ]; then
      if ! docker exec "$CONTAINER" test -f dist/admin/anbinden.js </dev/null 2>/dev/null; then
        GRUND="der laufende Hub ist älter als 8.10 und bindet einen Rechner nur über die Oberfläche an. Aktualisieren: cd $ORDNER && docker compose pull && docker compose up -d - dann dieses Skript erneut starten"
      else
        sag "Binde diesen Rechner an ($HOST_ID) ..."
        # Token, CA und Signaturschlüssel kommen aus dem Container in eine Datei, die nur root liest;
        # das Installskript des Agenten liefert der Hub selbst. MAXSEDO_UPDATE_OK gilt nur für den
        # Fall oben: ein Agent dieses Hubs, der sich nicht meldet.
        if docker exec "$CONTAINER" node dist/admin/anbinden.js "$HOST_ID" > "$ARBEIT/beilage" </dev/null \
          && docker exec "$CONTAINER" wget -q -T 20 -O - http://127.0.0.1:8091/agent/install > "$ARBEIT/agent-install.sh" </dev/null \
          && HOST_ID="$HOST_ID" HOST_NAME="$NAME" HUB_ADRESSE="$AGENT_ADRESSE" MAXSEDO_UPDATE_OK=1 MAXSEDO_BEILAGE="$ARBEIT/beilage" bash "$ARBEIT/agent-install.sh" </dev/null; then
          ANGEBUNDEN="angebunden als $HOST_ID"
        else
          GRUND="das Anbinden ist gescheitert (Meldung oben)"
        fi
      fi
    fi
  fi

  # ── 6. Was jetzt zu tun ist ──
  ABDRUCK=$(docker exec "$CONTAINER" openssl x509 -in /app/env/tls/ca.crt -noout -fingerprint -sha256 </dev/null 2>/dev/null | sed 's/^[^=]*=//')
  # Keine Antwort heißt: unbekannt, ob es ein Konto gibt. Das sagt der dritte Zweig.
  SETUP=$(docker exec "$CONTAINER" wget -q -T 4 -O - http://127.0.0.1:8091/api/auth/setup </dev/null 2>/dev/null || true)
  # Wie die Oberfläche zu öffnen ist, sagt der Hub (ab 11.2): eine neue Installation nimmt sie nur über https an,
  # ein Bestand bleibt, wie er ist. Keine Antwort (ein Hub vor 11.2) heißt: wie bisher über http.
  VERBINDUNG=$(docker exec "$CONTAINER" node dist/admin/verbindung.js status </dev/null 2>/dev/null || true)
  case "$VERBINDUNG" in *"http wird:"*"abgewiesen"*) NUR_HTTPS=1 ;; *) NUR_HTTPS= ;; esac
  echo
  sag "maxsedo ist installiert."
  if [ -n "$NUR_HTTPS" ]; then
    sag "  Oberfläche:     https://$AGENT_ADRESSE"
    sag "                  Der Browser warnt beim ersten Öffnen: das Zertifikat stammt von der eigenen CA dieses Hubs."
    sag "                  Ohne Warnung: Einstellungen - Hub - Sichere Verbindung (CA am Gerät installieren oder eigenes Zertifikat)."
  else
    sag "  Oberfläche:     http://$ADRESSE:8091"
  fi
  case "$SETUP" in
    *'"needsSetup":true'*)
      CODE=$(docker logs "$CONTAINER" 2>&1 | sed -n 's/.*Einmal-Code [^:]*: \([A-Z0-9-]*\).*/\1/p' | tail -n 1)
      sag "  Erstes Konto:   dort Benutzername, Passwort (mindestens 12 Zeichen) und diesen Einmal-Code eingeben: ${CODE:-steht im Log: docker logs $CONTAINER}" ;;
    *'"needsSetup":false'*)
      sag "  Konto:          besteht schon" ;;
    *)
      sag "  Konto:          unbekannt (der Hub hat nicht geantwortet). Gibt es noch keines, steht der Einmal-Code im Log: docker logs $CONTAINER" ;;
  esac
  [ -n "$NUR_HTTPS" ] || sag "  Über https:     https://$AGENT_ADRESSE - dafür die CA des Hubs auf dem Gerät installieren (https://$AGENT_ADRESSE/agent/ca.crt)"
  sag "  CA, SHA-256:    ${ABDRUCK:-nicht lesbar}"
  sag "  Die Adresse $ADRESSE muss diesem Rechner bleiben (im Router fest vergeben)."
  [ "$TLS" = 443 ] || sag "  Firewall:       Maschinen und Geräte erreichen diesen Rechner über $TLS/tcp, nicht 443 - in einer Firewall dazwischen freigeben."
  if [ -n "$GRUND" ]; then
    sag "  Dieser Rechner: NICHT angebunden - $GRUND."
    sag "                  Später in der Oberfläche: Maschinen - Maschine anbinden."
    exit 3
  fi
  sag "  Dieser Rechner: $ANGEBUNDEN"
}

# Erst hier beginnt die Arbeit: ein abgebrochener Download führt nichts aus. Die Eingabe ist
# abgeklemmt, damit kein Befehl das Skript aus der Pipe liest.
main "$@" </dev/null
