# TelRouter

Route macOS `tel:` links to WhatsApp (or any other app) instead of FaceTime.

When you click a phone number in your calendar, browser, or mail app on macOS,
the system opens it with FaceTime. Some apps like WhatsApp do not appear in the
FaceTime "Default for calls" menu, because they do not register themselves as a
handler for the `tel:` scheme. TelRouter is a tiny background app that fills that
gap: it registers as a `tel:` handler, extracts the phone number, and opens it in
the messaging app of your choice.

## Why this exists

- WhatsApp (and a few other apps) do not show up in `FaceTime > Settings > General > Default for calls`.
- They understand `https://wa.me/<number>` or `whatsapp://send?phone=<number>`, but not the `tel:` format macOS sends.
- TelRouter sits in between: it catches `tel:`, keeps the digits, and rewrites the link for the target app.

## Requirements

- macOS (Apple Silicon or Intel)
- Xcode Command Line Tools (for `swiftc`). Install with: `xcode-select --install`
- The target app installed (WhatsApp for the default config)

## Install

```bash
git clone https://github.com/benjaminb10/telrouter.git
cd telrouter
chmod +x build.sh
./build.sh            # defaults to WhatsApp
```

Then set TelRouter as your default call handler:

1. Open the **FaceTime** app
2. Menu **FaceTime > Settings > General**
3. In **Default for calls**, select **TelRouter**

Test it from a terminal:

```bash
open "tel:+14155552671"
```

WhatsApp should open on that number.

## Choosing a different app

`build.sh` accepts a target as its first argument:

```bash
./build.sh whatsapp          # https://wa.me/{number}        (default, opens via browser bounce)
./build.sh whatsapp-direct   # whatsapp://send?phone={number} (opens the app directly)
./build.sh telegram          # tg://resolve?phone={number}
./build.sh signal            # sgnl://signal.me/#p/+{number}   (experimental)
```

Or set any custom URL template yourself. The token `{number}` is replaced by the
digits of the dialed number:

```bash
URL_TEMPLATE="https://my-dialer.example.com/call?n={number}" ./build.sh custom
```

After rebuilding, re-select the app in FaceTime, since the setting resets when the
app bundle is replaced.

## How it works

TelRouter is a minimal AppKit app built with `swiftc`. Its `Info.plist` declares
the `tel:` URL scheme via `CFBundleURLTypes`, and the binary subscribes to the
`kAEGetURL` Apple event. When macOS routes a `tel:` link to it, the app:

1. reads the URL string
2. keeps only the digits
3. substitutes them into the configured URL template
4. opens the resulting URL with `NSWorkspace`
5. quits immediately (it runs as an `accessory` app, so no Dock icon, no window)

The chosen URL template is stored in the app's `Info.plist` under the key
`TRURLTemplate`, so the same binary works for any target.

## Limitations

- The number must be in international format for the target app to reach the right
  contact. TelRouter strips the `+`, so `+33...` becomes `33...`. A local number
  with no country code will not resolve correctly.
- This is inherent to WhatsApp and similar apps, not to TelRouter.
- If a number has no account on the target app, the app will still open and show
  its own "no account" state.

## Uninstall

```bash
rm -rf "/Applications/TelRouter.app"
```

Then set **Default for calls** back to **Phone** (or FaceTime) in FaceTime settings.

## License

MIT. See [LICENSE](LICENSE).
