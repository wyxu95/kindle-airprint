# Kindle AirPrint

**Turn any jailbroken Kindle into a zero-driver AirPrint / IPP Everywhere network printer — in pure Rust.**

Press **`Cmd+P`** on macOS, **`Ctrl+P`** on Windows/Linux, or **Share → Print** on iOS to send any webpage, Word document, slides, or academic paper directly to your Kindle. No desktop drivers, no Calibre, no Python, and no cloud Send-to-Kindle needed.

<p align="center">
  <img src="docs/macos-print-dialog.png" alt="macOS Cmd+P Print Dialog with Kindle Scribe" width="680">
</p>

![Before and after lossless PDF auto-cropping](docs/auto-crop-comparison.png)

## Features

* **Pure Rust, single static binary (~820 KB)** — zero C dependencies, zero CUPS/Python/Poppler runtime required on the Kindle.
* **Driverless IPP Everywhere & AirPrint** — implements RFC 8010/8011 IPP/2.0 over HTTP/1.1 (`chunked`, `Expect: 100-continue`, keep-alive) plus RFC 6762/6763 mDNS/DNS-SD (`_ipp._tcp.local` & `_universal._sub._ipp._tcp.local`) for zero-config LAN discovery.
* **Lossless PDF Auto-Cropping** — trims excess white margins automatically before saving:
  * Parses vector text (including Type0 CID `/DescendantFonts → /W` exact glyph widths), paths, Form XObjects, and full-page raster/scanned images (JPEG / FlateDecode / raw).
  * Uses dense body-line segmentation with 12%/88% horizontal percentiles (inspired by [zotero-android-eink](https://github.com/wyxu95/zotero-android-eink)) to ignore narrow edge noise such as review line numbers while preserving titles, figures, headers, and footnotes.
  * Groups two-sided odd & even pages separately with equalized dimensions so alternating margins stay centered with uniform zoom.
  * Normalizes cropped pages to a `[0, 0, W, H]` zero-origin box and shifts `/Annots` link rectangles so hyperlinks and all PDF renderers stay 100% aligned.
* **Native Kindle Scribe Direct Writing** — atomically publishes printed PDFs to `/mnt/us/documents/printer/` and triggers `com.lab126.scanner reScanFile` + `/var/local/cc.db` confirmation. On Kindle Scribe 3, the firmware's on-device `PdfBookConverter` (`YJOP`) automatically converts each printed PDF into Print Replica (`book.kdf`) in ~1 second with full stylus handwriting support.
* **Low-Privilege Safe** — uses `setcap cap_net_bind_service=+ep` so the server runs as non-root user `framework` while listening on standard IPP port `631`.

## How It Works

```mermaid
flowchart LR
    A["macOS / Windows / Linux / iOS\n(Cmd+P / Ctrl+P / AirPrint)"] -->|"IPP/2.0 (TCP :631)\nBorderless 300 dpi PDF"| B["kindle-airprint\n(Pure Rust on Kindle)"]
    B -->|"Lossless [0,0,W,H]\nAuto-Crop"| C["/mnt/us/documents/printer/\nTitle.pdf"]
    C -->|"lipc reScanFile\n+ cc.db confirm"| D["Kindle Library\n(Scribe auto YJOP stylus write)"]
```

## Installation (on Jailbroken Kindle)

### Option A: KUAL Extension (Recommended)
1. Download `kindle-airprint-kual.zip` from [Releases](https://github.com/wyxu95/kindle-airprint/releases) (or build with `./build.sh`).
2. Extract `kindle-airprint/` into `/mnt/us/extensions/kindle-airprint/` (on Kindle Scribe 3 ext4 userstore: `/mnt/userstore/extensions/kindle-airprint/`).
3. Open **KUAL → Kindle AirPrint → Start AirPrint Server (port 631)**.

### Option B: Manual / SSH
```sh
# Copy binary to Kindle (ext4 path recommended so setcap works)
chmod 0755 /mnt/userstore/extensions/kindle-airprint/bin/kindle-airprint
/usr/sbin/setcap cap_net_bind_service=+ep /mnt/userstore/extensions/kindle-airprint/bin/kindle-airprint
su -s /bin/sh -c "setsid /mnt/userstore/extensions/kindle-airprint/bin/kindle-airprint </dev/null >/tmp/kindle-airprint.log 2>&1 &" framework
```

Check the built-in status & recent jobs page at `http://<kindle-ip>:631/`.

## Client Setup

### Same Wi-Fi / LAN (Zero-Config Bonjour / AirPrint)
* **macOS**: System Settings → Printers & Scanners → Add Printer → select **`Kindle Scribe`**.
* **iPhone / iPad**: Tap **Share → Print** in any app → select **`Kindle Scribe`**.
* **Windows 10/11**: Settings → Bluetooth & devices → Printers & scanners → Add device → select **`Kindle Scribe`**.

### Direct IP / Tailscale / Mesh VPN
Works even across networks when your Kindle is reachable over Tailscale or a private VPN:

* **macOS / Linux**:
  ```sh
  lpadmin -p Kindle-Scribe -v ipp://<kindle-ip>:631/ipp/print -m everywhere -E
  ```
* **Windows 10/11**:
  Settings → Printers & scanners → Add manually → *Select a shared printer by name*:
  ```text
  http://<kindle-ip>:631/ipp/print
  ```
  (Uses the built-in Microsoft IPP Class Driver.)

> **Tip for web articles**: In Safari, press `Cmd+Shift+R` (Reader View) before `Cmd+P`. In Chrome/Edge, uncheck **Headers and footers** in the print dialog so auto-crop can trim the top and bottom margins cleanly.

## Configuration

All settings are optional environment variables:

| Variable | Default | Description |
| --- | --- | --- |
| `KINDLE_AIRPRINT_PORT` | `631` | TCP port for IPP & status HTTP page |
| `KINDLE_AIRPRINT_NAME` | `Kindle Scribe` | Advertised AirPrint / Bonjour printer name |
| `KINDLE_AIRPRINT_DOCS_DIR` | `/mnt/userstore/edata/documents/printer` | Backing directory where printed PDFs are saved |
| `KINDLE_AIRPRINT_NATIVE_PREFIX` | `/mnt/us/documents/printer` | Scanner path passed to `com.lab126.scanner reScanFile` |
| `KINDLE_AIRPRINT_CROP_MARGIN_PT` | `10.0` | Padding in PDF points (~3.5 mm) kept around auto-cropped content |
| `KINDLE_AIRPRINT_NO_CROP` | `0` | Set to `1` to disable automatic PDF white-margin cropping |
| `KINDLE_AIRPRINT_NO_MDNS` | `0` | Set to `1` to disable UDP 5353 mDNS/AirPrint announcements |
| `KINDLE_AIRPRINT_NO_SCANNER` | `0` | Set to `1` to skip Kindle `lipc` scanner & `cc.db` polling (useful for local desktop testing) |

## Build from Source

Requires Rust stable with the `aarch64-unknown-linux-musl` target (`rustup target add aarch64-unknown-linux-musl`) and `zip`:

```sh
./build.sh
```

Outputs:
* `build/kindle-airprint` — static 64-bit ARM Linux binary (`aarch64-unknown-linux-musl`)
* `build/kindle-airprint-kual.zip` — ready-to-install KUAL extension package

## Related Projects

* [kindle-filestash](https://github.com/wyxu95/kindle-filestash) — Web file manager, pure-Rust WASM `.nbk` Scribe notebook viewer, and browser-side EPUB/DOCX → PDOC KFX converter for rooted Kindle Scribe 3.
* [zotero-android-eink](https://github.com/wyxu95/zotero-android-eink) — E-Ink optimized Zotero Android reader whose dense-segment horizontal crop heuristics inspired `kindle-airprint`'s PDF auto-cropper.

## License

[MIT](LICENSE)
