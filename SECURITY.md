# Security Policy

## Supported Versions

Security fixes are released on the latest `1.x` minor line and published automatically to `ghcr.io/bls-isp/softwaremanager` and `BLS-ISP/ns8-nethforge`.

| Version | Supported |
|---|---|
| `1.2.x` | Yes |
| `< 1.2.0` | Upgrade to `1.2.1` or newer |

## Security Architecture Highlights

Because `swm-agent` executes with operating-system privileges (`NT AUTHORITY\SYSTEM` on Windows, `root` on Linux and macOS), **NS8-SoftwareManager** enforces defence-in-depth across every trust boundary:

1. **Rootless Podman Isolation on NethServer 8:** The server pod (`swm.service`, `swm-db.service`, `swm-app.service`) runs rootless (`org.nethserver.rootfull="0"`) bound strictly to `127.0.0.1:${TCP_PORT}:8080` behind NS8 Traefik TLS.
2. **Mandatory `Ed25519` Job & Catalog Signatures:** Every `SignedJob` (including OS patches, software deployments, self-updates, and real-time remote actions) and `SignedCatalogItem` is signed with the server's persistent `Ed25519` private key and verified by `swm-agent` against its pinned public key and expiration timestamp (`expires_at_unix`).
3. **Mandatory `SHA-256` & Binary Header Verification:** Downloaded packages and agent self-update binaries are checked against their `SHA-256` digest and platform executable magic headers (`MZ`, `ELF`, `Mach-O` / `Universal`) prior to execution.
4. **Unprivileged Desktop UI & Typed Local IPC:** `swm-center` runs as the standard desktop user and communicates over a strictly typed JSON IPC channel (`\\.\pipe\ns8-swm-ipc` with `PIPE_REJECT_REMOTE_CLIENTS`, `/run/ns8-swm/ipc.sock`, or `/var/run/ns8-swm/ipc.sock`). Arbitrary shell commands or URLs cannot cross the IPC boundary, and group policies (`allow_self_service`, `allow_user_os_updates`) are enforced inside `swm-agent`.
5. **Non-Root Homebrew Execution on macOS:** Homebrew operations execute strictly under the non-root console/Homebrew owner via `sudo -u <owner> -H` with `NONINTERACTIVE=1`.

## Reporting a Vulnerability

Please **do not** open a public GitHub issue for suspected security vulnerabilities.

Instead, report security issues privately via:
- **GitHub Private Vulnerability Reporting** (*Security -> Report a vulnerability* on `https://github.com/BLS-ISP/ns8-softwaremanager/security/advisories/new`), or
- **Email:** `info@bls-isp.de` (subject: `[SECURITY] NS8-SoftwareManager`).

Include affected versions, reproduction steps, and impact details. We aim to acknowledge reports within **48 hours** and coordinate a patched release before public disclosure.
