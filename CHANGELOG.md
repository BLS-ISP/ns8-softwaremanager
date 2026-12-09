# Changelog

Alle relevanten Änderungen an **NS8-SoftwareManager** werden in dieser Datei dokumentiert.
Das Format orientiert sich an [Keep a Changelog](https://keepachangelog.com/de/1.1.0/) und [Semantic Versioning](https://semver.org/lang/de/).

## [1.2.2] - 2026-12-09

### Security
- **Gehärtetes App-Container-Image auf Debian 13 (Trixie) (`Containerfile.app`):**
  - Migration des Laufzeit-Basis-Images von Debian 12 (`python:3.12-slim` / Bookworm) auf **Debian 13 (`docker.io/library/python:3.12-slim-trixie`)** inkl. `apt-get update && apt-get upgrade -y`, wodurch die Bookworm-CRITICALs (`CVE-2023-45853`, `CVE-2025-7458`) sowie sämtliche fixbaren Debian-12-HIGH-Schwachstellen behoben werden.
  - Isolierter Multi-Stage-Build mit dediziertem Python-Virtualenv (`/opt/venv`) ohne Test-Abhängigkeiten (`pytest`) und vollständiger Entfernung von `pip`, `wheel`, `setuptools` und `ensurepip` aus dem finalen Laufzeit-Image (`USER swm`).
- **Gehärtetes PostgreSQL-16-Datenbank-Image ohne Go-Runtime (`Containerfile.db`, `ghcr.io/bls-isp/softwaremanager-db`):**
  - Eigenes gehärtetes Datenbank-Image auf Basis von `docker.io/library/postgres:16-alpine` mit aktuellem `apk upgrade --no-cache` und Ersatz des verwundbaren Go-1.24.6-Binaries `/usr/local/bin/gosu` (`CVE-2025-68121` CRITICAL + 25 HIGH Go-stdlib-CVEs) durch Alpines natives, reines C-Werkzeug `/sbin/su-exec` (Drop-in-kompatibel zu `docker-entrypoint.sh`).
  - Bewahrt **100 % In-Place-Kompatibilität** zu bestehenden PostgreSQL-16-Volumes (`swm-db-data`) sowie `pg_dump`/Restic-Backup und Restore ohne Datenmigration.
- **Automatisierter CI-Sicherheits- & Upgrade-Gate (`.github/workflows/build-and-test.yml`, `imageroot/update-module.d/20pull_images`):**
  - Automatische Migration bestehender NS8-Instanzen beim Modul-Update (`update-module.d/20pull_images`) von `docker.io/library/postgres:16-alpine` auf `ghcr.io/bls-isp/softwaremanager-db:<version>` (`SOFTWAREMANAGER_DB_IMAGE` + `agent.dump_env()`).
  - Neuer CI-Verifikationsschritt testet vor jedem GHCR-Push ein reales PostgreSQL-16-In-Place-Upgrade inkl. `pg_dump`, prüft die gehärtete FastAPI-Laufzeitumgebung und führt automatisierte Trivy-CVE-Scans für beide Container-Images aus.

## [1.2.1] - 2026-12-09

### Added
- **Automatisierte GitHub Releases & Cross-Platform Client-Assets (`.github/workflows/build-and-test.yml`):**
  - Veröffentlicht bei SemVer-Release-Tags (`1.2.1`) automatisch ein offizielles GitHub Release inklusive `CHANGELOG`-Release-Notes, `SHA256SUMS.txt` sowie allen vorkompilierten Client-Paketen (`swm-agent` & `swm-center` für Windows `x86_64`, Linux `x86_64`, `.deb`, `.rpm` und macOS Universal `arm64 + x86_64`).
- **Mehrsprachige NS8-Katalog-Metadaten & Community-Standards (`ui/public/metadata.json`, `SECURITY.md`, `CONTRIBUTING.md`, `.github/ISSUE_TEMPLATE/`):**
  - Modul-Beschreibungen in allen fünf Katalog-Sprachen (`en`, `de`, `it`, `fr`, `es`) sowie zusätzliche Standardkategorie `system_administration` für optimale Auffindbarkeit im NS8 Software Center und im offiziellen `NethServer/ns8-apps`-Katalog (`9/9` Qualitäts-Score).
  - Ergänzt um `SECURITY.md`, `CONTRIBUTING.md` und strukturierte GitHub-Issue-Formulare.

### Fixed
- **App-Icon in der NethServer-8-Applikationsliste & im App-Drawer (`ui/`):**
  - Hochauflösendes `256×256` RGBA-Modul-Icon unter `ui/src/assets/module_default_logo.png` und `ui/public/img/module_default_logo.png` hinterlegt sowie Base64-Inlining für Bilder in `ui/vue.config.js` (`maxSize: 0`) deaktiviert, sodass `extract-ui` und `_get_downloaded_logos()` (`img/*logo*png`) das Marken-Icon in allen NS8-Cluster-Admin-Ansichten zuverlässig anzeigen.
  - Binärdateien (`*.png`, `*.ico`, `*.jpg`) bei der CRLF-Bereinigung in `Containerfile` ausgenommen und macOS in den OCI-/NS8-Image-Labels ergänzt.

## [1.2.0] - 2026-11-23

### Added
- **Vollständiger nativer macOS-Support (`swm-agent`, `swm-center`, `server/`, `web/`, `ui/`, `agent/packaging/macos/`):**
  - **macOS Universal Binaries (`arm64` Apple Silicon & `x86_64` Intel):** Automatisierter Multi-Target-Build (`aarch64-apple-darwin` + `x86_64-apple-darwin` via `lipo -create`) auf `macos-latest` in GitHub Actions und Auslieferung über `/dl/agents/macos-universal/{swm-agent,swm-center}` (inkl. Aliasen `macos`, `macos-arm64`, `macos-amd64` in `Containerfile.app`).
  - **Nativer `launchd`-Daemon, App-Bundle & MDM-Bootstrap (`/dl/install.sh`):** Automatische Kernel-Erkennung (`uname -s == "Darwin"`) im Einzeiler-Installer und neuer **macOS MDM (Jamf / Intune)**-Rollout-Generator (`skip_if_enrolled=1`), Quarantäne-Bereinigung (`xattr -dr com.apple.quarantine`), System-`LaunchDaemon` (`/Library/LaunchDaemons/org.nethserver.swm-agent.plist`), Desktop-App-Bundle (`/Applications/NS8 Software Center.app`) sowie Benutzer-`LaunchAgent` (`/Library/LaunchAgents/org.nethserver.swm-center.plist`) mit Sofortstart in der aktiven Aqua-Sitzung und Session-Watchdog.
  - **macOS-Inventar & Apple `softwareupdate` Patch-Management:** Auslesen von `sw_vers`, `IOPlatformUUID`, `/Applications/*.app/Contents/Info.plist`, `pkgutil --pkgs` und Homebrew-Paketen sowie Scannen, Ausschließen, Freigeben und Compliance-Bewertung offizieller macOS-Sicherheits- und Systemupdates über `softwareupdate -l` / `softwareupdate -i`.
  - **macOS-Softwareverteilung & Detection Rules:** Unterstützung für **Homebrew Casks (`brew_cask`)**, **Homebrew Formulae (`brew`)** (ausgeführt unter dem unprivilegierten Homebrew-Eigentümer) sowie eigene macOS-Pakete (`.pkg`, `.dmg` inkl. Read-only-Mount/Copy/Detach, `.app.zip`, `.sh`) mit `app_bundle`- und `pkgutil`-Erkennungsregeln.
  - **Gehärtetes `swm-center` & durchgängige Admin-/Cockpit-UI:** Fensterstart via `/usr/bin/open`, native macOS-Mitteilungen via `osascript`, Apple-OS-Badges, Dashboard-Verteilung, Filter, Agent-Self-Update für `macos` und Direkt-Download auf der NS8-Cockpit-Statusseite.

## [1.1.0] - 2026-11-23

### Added
- **Gehärteter Desktop-Client & Selbstheilung (`swm-center`, `swm-agent`, `agent/packaging/`, `server/`):**
  - Gruppenbasierte Desktop-Client-Richtlinien (`enforce_tray`, `allow_self_service`, `allow_user_os_updates`, `silent_notifications`) mit restriktiver Auflösung bei Mehrfach-Gruppenmitgliedschaft und zerstörungsfreiem automatischem DB-Schema-Upgrade (`ensure_schema_upgrades()`) beim Serverstart.
  - **Tray-Beenden-Sperre & Single-Instance-Guard:** Bei aktivem `enforce_tray` (Standard) entfernt `swm-center` den Menüpunkt *„Beenden“* aus dem System-Tray und ignoriert `QuitTray`-Ereignisse; ein zweiter Programmstart in derselben Benutzersitzung fokussiert über die lokale Session-Prüfung (`/api/open-window`) das bestehende Fenster statt ein zweites Tray-Icon zu öffnen.
  - **Persistenter Session-Watchdog & Dienst-Recovery:** Windows-SCM-Crash-Recovery (`sc.exe failure` Neustart nach 5s/10s/30s) für `NS8SoftwareManagerAgent`, geplanter System-Task `\NS8SoftwareCenterGuardian` inkl. Sofortstart während `install.ps1` und automatischem Respawn durch `swm-agent` nach Task-Manager-Kills, sowie globale Linux-`systemd`-User-Unit (`/etc/systemd/user/ns8-swm-center.service`, `Restart=always`, `RestartSec=5`).
  - **Live-Tray-Telemetrie & Kiosk-/Richtlinien-Durchsetzung:** `swm-agent` meldet `center_running` im Inventar und prüft `allow_self_service` sowie `allow_user_os_updates` strikt serverseitig an der lokalen IPC-Grenze (`PermissionDenied`).
  - **Neuer Tab „System & Diagnose“ in `swm-center`:** Zeigt Hostname, Geräte-ID, Server-URL, WebSocket-Status, Agent-Version und aktive IT-Richtlinien inkl. *„Jetzt mit Server synchronisieren“* (`SyncNow`) und 1-Klick-*„Diagnosebericht kopieren“* für den Helpdesk.
- **Erweiterte Echtzeit-Administrationskontrollen (`server/`, `web/`, `swm-agent`):**
  - `Ed25519`-signierte Sofortbefehle über WebSocket für **Sofort-Sync** (`POST /api/v1/admin/devices/{id}/sync`), **Desktop-Benachrichtigungen** (`POST /api/v1/admin/devices/{id}/notify` mit nativem Toast & quittierbarem Banner im Software Center) sowie **Remote-Reboot-Steuerung** (`POST /api/v1/admin/devices/{id}/reboot` mit Karenzzeit, Sofort-Neustart oder Stornierung `cancel`).
  - **Flotten-Mehrfachauswahl & Sammelsteuerung (`DevicesView.vue`, `DeviceDetailView.vue`, `PoliciesView.vue`):** Checkbox-Mehrfachauswahl mit schwebender Bulk-Aktionsleiste (`POST /api/v1/admin/devices/bulk-action` für Sammel-Freigabe, Sync, Update-Scan, Gruppenzuweisung & Rundnachrichten), Live-Anzeige `Software Center aktiv` sowie neue Dialoge für Desktop-Nachrichten und Neustart-Steuerung.

## [1.0.6] - 2026-11-23

### Fixed
- **Reiner NethServer-8-Cockpit-Stil ohne CSS-Überlagerung (`ui/`):**
  - Doppelten Import von `carbon-components.min.css`, den fehlerhaften `top: 3rem`-Abstand der Seitenleiste im Iframe sowie das `:active`-Light-Theme-Binding auf `<cv-side-nav-link>` entfernt, sodass `/cluster-admin/css/core.css` unverfälscht greift (kein weißer Balken über dem Instanznamen und kein weiß-auf-weißer aktiver Menüpunkt mehr).
  - `Status.vue`, `Settings.vue` und `About.vue` vollständig auf native NS8-Standardkomponenten (`cv-grid`, `NsInfoCard`, `NsTag`, `NsInlineNotification`, `cv-structured-list`, `NsEmptyState`) analog zu den übrigen BLS-ISP-NS8-Modulen umgestellt.

## [1.0.5] - 2026-11-23

### Added
- **Geführter Client-Rollout & Massenbereitstellungs-Assistent (`web/`, `server/`):**
  - Überarbeitete *Client-Rollout & Agent-Installation*-Ansicht mit Architektur-Erklärung der beiden Client-Komponenten (`swm-agent` Systemdienst + `swm-center` Endbenutzer-„NS8 Software Center“ ohne lokale Admin-Rechte), 1-Klick-Schnellstart-Token sowie dedizierten Tabs für **Einzelplatz-Einzeiler**, **Active Directory GPO / Intune (`install-swm-gpo.ps1`)**, **Ansible (`deploy-swm-agent.yml`)** und **Gold-Image-CLI**.
  - Neuer Endpunkt `GET /api/v1/admin/agent-artifacts` liefert Live-Dateigrößen und `SHA-256`-Prüfsummen aller Client-Binaries für Direkt-Downloads und die automatische Übernahme beim Agent-Self-Update.
  - Idempotenter Rollout-Parameter (`skip_if_enrolled=1`) sowie automatische Erstellung von Windows-Startmenü- (`NS8 Software Center.lnk`) und Linux-Desktop-Verknüpfungen (`/usr/share/applications/ns8-swm-center.desktop`) in `/dl/install.ps1` und `/dl/install.sh`.
  - First-Run-Onboarding-Leitfaden direkt auf dem Dashboard, solange noch keine Endpunkte angebunden sind.

### Fixed
- **NS8 Cluster-Admin Cockpit-UI (`ui/`):**
  - Behoben: Leerer Inhaltsbereich und abgeschnittener Titel in der Karte *Endpunkt & Portal-Routing* auf `Status.vue` (verursacht durch nicht-reaktives `$slots.content` in Vue 2 `NsInfoCard` bei asynchron geladener Konfiguration).
  - Behoben: Zweispaltiges Layout und Größen-/Zeitstempel-Formatierung für *Container-Images* (String- & Byte-Werte aus Podman) und *Persistente Volumes* sowie direkter Client-Onboarding-Leitfaden mit Server-URL und Binary-Links auf der NS8-Statusseite.

## [1.0.4] - 2026-11-23

### Fixed
- **NS8 `agent.ldapproxy` Integration (`imageroot/`):** Replaced non-existent `LdapDiscovery` imports with NS8's official `from agent.ldapproxy import Ldapproxy` across `get-configuration`, `configure-module`, `restore-module`, and `clone-module`, properly resolving string domain lists from `Ldapproxy().get_domains_list()` via `get_domain(name)` and mapping local `127.0.0.1` `ldapproxy` endpoints to `10.0.2.2` with plaintext LDAP (`LDAP_TLS="false"`).
- **NS8 OpenLDAP (`rfc2307`) Login & Service Lifecycle (`server/`, `imageroot/`):** Added anonymous subtree DN lookup for OpenLDAP user domains without a dedicated bind DN, prevented redundant double-restarts on initial `configure-module`, guarded Restic `module-dump-state` when `swm-db.service` is unconfigured, and staged prebuilt Linux binaries into `Containerfile.app` in CI.

## [1.0.3] - 2026-11-23

### Fixed
- **NS8 Cockpit Settings & Subpage Navigation (`ui/`):** Replaced invalid parent router pushes (`/apps/<instance>/settings`) with `@nethserver/ns8-ui-lib`'s official `goToAppPage(instanceName, page)` (`?page=settings`), wired `changeRoute` and initial `?page=` query-parameter handling in `App.vue`, added `initUrlBindingForApp` lifecycle hooks across `Status.vue`, `Settings.vue`, and `About.vue`, and normalized `list-backup-repositories` output parsing.

## [1.0.2] - 2026-11-23

### Fixed
- **NS8 `extract-ui` / `add-module` (`Containerfile`):** Added `ENTRYPOINT ["/"]` to the `FROM scratch` module stage so `podman create` inside NS8 `extract-ui` and `extract-image` succeeds instead of exiting with code `125`.
- **Rootless Podman Host-Loopback & LDAP Proxy (`imageroot/`):** Enabled `--network=slirp4netns:allow_host_loopback=true` on `swm.service`, loaded `agent.env` across systemd units, added `TCP_PORTS` fallback resolution, and mapped local `127.0.0.1` `LdapDiscovery` endpoints to `10.0.2.2` inside the pod.

## [1.0.0] - 2026-11-21

### Added
- **Zentrales FastAPI Management-Backend (`server/`):**
  - Asynchrone Datenbank-Anbindung (`PostgreSQL 16` & `SQLite`) mit exponentiellem Startup-Backoff und aktivem Lifespan-Hintergrund-Scheduler für Wartungsfenster und Online-Status-Bereinigung.
  - JWT-Admin-Authentifizierung mit lokalem Fallback-Administrator sowie direkter NS8-Benutzerdomänen-Anbindung (`Samba Active Directory` / `OpenLDAP`).
  - Persistente `Ed25519`-Auftrags- und Katalogsignierung sowie `SHA-256`-Integritätsprüfung für alle Pakete.
  - Eigenes Software-Paket-Repository mit Chunked-Upload, unterbrechungssicherem `HTTP 206 Range`-Download, *Detection Rules* und Prozess-Sperrprüfung (`blocked_processes`).
  - Ausgehender Echtzeit-WebSocket-Hub (`WSS`) mit Live-Log-Streaming (`stdout`/`stderr`) und Enrollment-Bootstrap-Generator (`/dl/install.ps1` & `/dl/install.sh`).
- **Moderne Admin-Web-Konsole (`web/`):**
  - Deutschsprachige Vue-3-Oberfläche mit Light- & Dark-Mode, Flotten- & Patch-Compliance-Dashboard, Geräteverwaltung (*Pending Approval*, Hardware-/Software-Inventar, *Pending Reboot*), OS-Patch-Steuerung, Software-Katalog, Bereitstellungen (*Pflicht*, *Verfügbar*, *Deinstallieren*), Wartungsfenstern und Live-Job-Logs.
- **Cross-Platform Rust-Agent (`swm-agent`):**
  - Hintergrunddienst für Windows (`NT AUTHORITY\SYSTEM` Windows Service) und Linux (`root` via `systemd`).
  - Native Windows-Update-Steuerung (WUA ohne WSUS-Zwang), Linux-Patching (`apt` & `dnf`), Session-0-sicherer `winget --scope machine`-Runner, Custom-Installer-Runner (`.msi`, `.exe`, `.ps1`, `.deb`, `.rpm`, `.sh`, `flatpak`) sowie signiertes Agent-Self-Update.
- **Single-Binary Endbenutzer „Software Center“ (`swm-center`):**
  - Vollständig ins Binary eingebettete Vue-3-Oberfläche (Light/Dark-Mode) zur Installation freigegebener Software ohne lokale Administratorrechte über abgesichertes lokales IPC (Windows Named Pipe / Linux Unix Socket).
  - Natives Windows-System-Tray-Icon (`Shell_NotifyIconW`), native Desktop-Benachrichtigungen (WinRT Toast / `notify-send`), Desktop-Autostart und interaktiver Neustart-Karenzzeit-Dialog mit Snooze-Countdown.
- **NethServer 8 Rootless Modul & CI/CD (`imageroot/`, `ui/`, `.github/workflows/`):**
  - Vollständiges Rootless-Podman-Modul hinter NS8-Traefik, Cluster-Admin Cockpit-UI (`de`/`en`), Restic-Backup/Restore/Clone sowie automatisierte GitHub-Actions-Pipeline für Tests, `.deb`/`.rpm`/`.exe`-Artefakte und GHCR-Image-Veröffentlichung (`ghcr.io/bls-isp/softwaremanager`).
