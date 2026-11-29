# Changelog

## [0.2.0] - 2026-11-28

### Added
- Phase 5 packaging: `scripts/pi/play.sh` (`--fps`, `--fit`, `--window`, `--base`), `scripts/pi/setup.sh` (`setup_interface` v1 with PE icon extraction and prefix `ShowCrashDialog=0` clean-exit fix), `config/desktop/Age-of-Empires-Gold.desktop`, `config/profile-play.env`, and `docs/NEW-PI-SETUP.md`.
- Sandboxed optional **UPatch HD 1.2 (Release 4)** support (`scripts/pi/sandbox.sh`, `scripts/pi/apply-upatch.sh`) providing true `1280×720` 16:9 widescreen for *The Rise of Rome* alongside `cnc-ddraw` 7.1.0.0 (`maintas=true`).

### Tested
- Pi 4 (4 GB, Debian 13 trixie, Hangover 11.16 + FEX `libwow64fex.dll`, Mesa 26.2.6 V3D 4.2.14.0) against `AOE.ISO` (`EMPIRESX.EXE` 1.0 + `EMPIRES.EXE` 1.0b) and user-supplied `UPatch_HD_1.2-R4.1.zip`.
- L0–L6 + Gate 4 repeatability + initial human L7 playtest passed (`rating: "smooth"`): `59.78` FPS avg across a 15-minute 4-player Death Match (`TEMP_MAX=54.0°C`, `MEM_MIN_MB=2018`, `throttled=0x0`, `0` fatal log hits), round-trip Save/Load, clean menu Exit, and active PipeWire audio (`bcm2835 Headphones`).

## [0.1.0] - 2026-11-27

### Added
- Initial project scaffold, pure-Python ISO inspector (`scripts/host/inspect-iso.py`), Hangover 11.16 + FEX setup, `cnc-ddraw` 7.1.0.0 (`1024×768` stretched 16:9), and L0–L6 verification (`58.37` FPS avg).
