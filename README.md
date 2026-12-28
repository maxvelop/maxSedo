# maxsedo

Ein Panel für die eigenen Server: Maschinen, Container, Images, Netze, Pakete, virtuelle Maschinen und
Hardware an einer Stelle sehen und steuern, und Maschinen und Container sichern (Backup mit restic). Ein **Hub** (ein Container mit Oberfläche und
Datenbank) und ein **Agent** je angebundener Maschine (ein systemd-Dienst unter Linux, ein
Windows-Dienst auf Windows Server).

## Installieren

Auf einem Linux-Rechner (x86_64 oder arm64) im eigenen Netz:

```bash
curl -fsSL https://raw.githubusercontent.com/maxvelop/maxSedo/main/install.sh | sudo bash
```

Das Skript installiert Docker, wenn es fehlt, startet den Hub, bindet den Rechner selbst als erste
Maschine an und nennt am Ende die Adresse der Oberfläche und den Einmal-Code für das erste Konto. Was
es im Einzelnen tut, steht in seinem Kopf ([install.sh](install.sh)); jeder Schritt von Hand und
alles Weitere in der [Anleitung](installation.md).

maxsedo steuert jede angebundene Maschine als root. Es gehört ins eigene Netz, nie ins Internet
([Anleitung, Sicherheit](installation.md#5-sicherheit)).

## Dateien

| Datei | Inhalt |
|---|---|
| [installation.md](installation.md) | Anleitung: installieren, Maschinen anbinden, Backup, aktualisieren, sichern, entfernen |
| [changelog.md](changelog.md) | was sich je Version ändert |
| [install.sh](install.sh) | das Installskript |
| [compose.yml](compose.yml) | die Compose-Datei des Hubs |
| [LIZENZ.md](LIZENZ.md) | kostenlos nutzbar, ohne Gewähr; der Quelltext ist nicht offen |
| [FREMDLIZENZEN.md](FREMDLIZENZEN.md) | die Lizenzen der enthaltenen Software |
