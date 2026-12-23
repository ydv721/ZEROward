# ZEROward

Windows PC Security Diagnostic & Installer Prototype

## Features
- Local CPU, memory, and disk diagnostics
- Read-only Windows network, TCP-state counts, firewall and Microsoft Defender status
- Windows System and Application event log summaries
- ALEKOV ZTNA/XDR training functionality

## Windows Installer

The standalone **ZEROward Local** distribution is built separately from the coursework client. It keeps read-only local diagnostics and clearly marked synthetic security demos; no ALEPH vendor or connection modules are included in its installer.

See [Local edition build and distribution instructions](distribution/README.md). Windows installer builds are produced by the Build ZEROward Local Windows installer Actions workflow; a prerelease can be published only after the install/launch/remove smoke test passes.

### Original prototype
The installer source is available in `installer/`.

The prototype installer packages Node.js and launches the
local application in the default web browser.

## Limitations
This release is based on the ALEKOV 22-stage project.
It includes a local PC diagnostic dashboard and read-only Defender status.
It is a browser-based prototype, not a native desktop window. Live ALEPH
identity, XDR and AI services require their external integration; demo data
is clearly marked. The diagnostic views do not change Windows settings.

## Security
Local diagnostics do not guarantee that the PC is secure.
External ALEKOV services may remain disconnected.

## Local run (Windows)

```powershell
cd on-client
npm.cmd start
```

Open `http://127.0.0.1:5189/`. In 보호 현황, select 다시 조회 and Windows 상태 조회.
Use `npm.cmd run demo` only for example data. Demo includes permitted/denied/challenge access decisions and synthetic XDR records (Brute Force, Web Injection, Known CVE). They are not real detections. Stop the server with Ctrl+C.

Run `npm.cmd test` in `on-client` for local regression checks. Actual Windows diagnostics must be verified on Windows.
