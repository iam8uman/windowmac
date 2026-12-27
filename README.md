<p align="center">
  <img src="Resources/AppIcon.png" width="128" alt="Windowmac icon">
</p>

<h1 align="center">Windowmac</h1>

<p align="center"><b>Flick windows into place.</b><br>
Hold Option, flick the mouse toward where a window should go, and let go.</p>

<p align="center">
  <a href="#install"><b>Install</b></a> ·
  <a href="https://www.windowmac.app">Website</a> ·
  <a href="https://github.com/iam8uman/windowmac/releases/latest/download/Windowmac.zip">Download .zip</a><br>
  macOS 13+ · Apple silicon &amp; Intel · Open source (MIT) · 3-day free trial, then $19.99 once
</p>

<p align="center">
  <img src="docs/demo.gif" width="880" alt="Windowmac demo: holding Option shows a ring at the cursor; flicking toward a direction snaps the window to that half, third or quarter.">
</p>
<p align="center"><sub>Same demo as on the <a href="https://www.windowmac.app">website</a>, where you can try it yourself. <a href="docs/demo.mp4">MP4 version</a>.</sub></p>

---

## Features

- **Radial menu.** Hold the trigger key (Left ⌥ by default) and move the cursor in a direction. Release to snap the window there. It works without looking, and a ring at the cursor shows what you'll get.
- **Live preview.** An outline shows exactly where the window will land before you commit.
- **Keyboard shortcuts.** Hold the trigger and press a key: ← → ↑ ↓ for halves, ↩ to maximize, C to centre, 1–4 for quarters, [ ] to change screens, and more. Every key can be rebound.
- **Cycles.** Press the same key again, or click while holding the trigger, to step through a direction: Right Half → Right Third → Right Two Thirds.
- **Strip.** Too many windows? Hold the trigger and press S: every window on that screen becomes a column on one horizontal strip that scrolls. A / D move between columns (the strip scrolls to follow), ⇧A / ⇧D reorder, W cycles the width (⅓ → ½ → ⅔), ⇧W makes it full width, ⇧C centres it, and holding the trigger while scrolling or swiping slides the strip. A bar of app icons at the bottom shows every column; click one while holding the trigger to jump to it. New windows join next to the one you're in, closed ones leave, and switching apps scrolls the right window into view.
- **Stash.** Tuck a window behind the screen edge, leaving a sliver. Push the cursor against the edge to slide it out.
- **Every layout you'd expect:**
  - Maximize, Almost Maximize, Fullscreen, Centre, macOS Centre
  - Halves, quarters, horizontal and vertical thirds
  - Next, previous, left, right, top and bottom screen
  - Larger, Smaller, Grow and Shrink each edge, Move
  - Undo, Initial Frame, and your own **custom layouts**
- **Theming.** Change the radial menu's size, thickness, shape (circle or rounded square) and colour, and the preview's padding, corners, border and fill. It follows your macOS accent colour by default.
- **Automation** with the `windowmac://` URL scheme. It works from Terminal, Shortcuts, Raycast, Alfred and BetterTouchTool.
- Smooth animations, gaps between windows, haptic feedback, ignored apps, launch at login, and import/export of settings.
- **Private.** It needs only the Accessibility permission. There's no account and no telemetry; it only goes online to check your license key.

## Install

**Quickest:** paste this in Terminal. It downloads the latest release, puts Windowmac in Applications and opens it:

```bash
curl -fsSL https://www.windowmac.app/install.sh | bash
```

**Or download the .zip:**

1. [Download Windowmac.zip](https://github.com/iam8uman/windowmac/releases/latest/download/Windowmac.zip), unzip it, drag **Windowmac** into **Applications** and open it. It's signed with a Developer ID and notarized by Apple, so it opens without a warning.
2. Allow **Accessibility** when asked (System Settings → Privacy & Security → Accessibility → Windowmac).
3. Hold **Left ⌥ (Option)** and flick the mouse. 🎉

The [website](https://www.windowmac.app/#install) shows each step.

## Default controls

| While holding the trigger | Does |
|---|---|
| Move the cursor | Pick a direction on the ring |
| Click | Next step in the cycle |
| Release | Apply |
| Esc / right-click | Cancel |
| ← → ↑ ↓ | Halves → thirds → two-thirds (cycle) |
| ⇧ + arrows | Move the window |
| ↩ | Maximize → Almost Maximize |
| C | Centre → macOS Centre |
| F | Fullscreen |
| T | Centre third |
| 1 2 3 4 | Quarters |
| [ ] | Previous / next screen |
| = − | Larger / smaller |
| , . / | Stash left / stash right / unstash |
| Z / I | Undo / initial frame |
| M / H | Minimize / hide app |
| S | Strip this screen (again to turn it off) |
| A / D | Strip: focus the column on the left / right |
| ⇧A / ⇧D | Strip: move the column left / right |
| W / ⇧W | Strip: cycle width / full width |
| ⇧C / ⇧S | Strip: centre the column / float a window out or back in |
| Scroll or swipe | Strip: slide the strip |

Typing normally while holding the trigger is never blocked. Keys that aren't Windowmac shortcuts pass straight through.

## Automation

```bash
open -g "windowmac://action/maximize"
open -g "windowmac://action/right-two-thirds"
open -g "windowmac://screen/next"
open -g "windowmac://direction/top-left"     # whatever that direction does on your ring
open -g "windowmac://custom/Writing%20Mode"  # your own layout
open -g "windowmac://stash/right"
open -g "windowmac://strip/toggle"        # strip this screen
open -g "windowmac://strip/right"         # focus the next column (also: left, move-left, width, full-width, centre…)

# chain them
open -g "windowmac://action/left-half" && sleep 0.3 && open -g "windowmac://screen/next"

# list everything
/Applications/Windowmac.app/Contents/MacOS/Windowmac --list
```

## Build from source

You need Xcode 15 or later on macOS 13 or later.

```bash
git clone https://github.com/iam8uman/windowmac.git
cd windowmac
swift test                    # core logic tests
./scripts/build-app.sh        # → build/Windowmac.app
open build/Windowmac.app
```

To develop in Xcode, run `open Package.swift`. URL schemes and launch at login need the bundled app from `build-app.sh`.

Releases are automatic. Bump `CFBundleShortVersionString` in `Resources/Info.plist` and push to `main`, and GitHub Actions tests, builds and smoke-tests a universal `Windowmac.zip`, then publishes it as release `v<version>`. Pushing a `v*` tag does the same.

The product requirements, design decisions and roadmap are in [docs/PRD.md](docs/PRD.md).

### Licensing (Dodo Payments)

Windowmac has a 3-day free trial, then a one-time lifetime license sold through [Dodo Payments](https://dodopayments.com) (Merchant of Record, so tax is handled). Buyers get a license key by email and paste it into Windowmac. The app checks it with Dodo's public license endpoints (`/licenses/activate`, `/licenses/validate`, `/licenses/deactivate`), so **no API key ships in the app**.

Set it up once in the Dodo dashboard:

1. Create a one-time product ($19.99) and attach a **License Key** entitlement. Set the activation limit to the number of Macs per purchase (for example 3) and leave the expiry empty for lifetime.
2. Copy the product's static payment link: `https://checkout.dodopayments.com/buy/pdt_…?quantity=1`.
3. In `Resources/Info.plist`, set `DodoCheckoutURL` to that link and `DodoProductID` to the product ID (`pdt_…`), keep `DodoEnvironment` as `live_mode`, and set `DodoDisplayPrice`. Keys bought for any other product are refused, and the activation they used is freed.

Release builds stay free while `DodoCheckoutURL` is empty. The app validates the key on launch and every few hours; if Dodo can't be reached it keeps working for 30 days since the last good check. A refunded or revoked key stops working at the next check. **Deactivate on This Mac** (Settings → License) frees an activation for another Mac.

**Debug builds** always use Dodo test mode and stay free unless asked: `WINDOWMAC_LICENSING=1 swift run` turns licensing on against the built-in test product (`pdt_0Ns4noth6a8TnQ0hmOlBm`). Buy with a Dodo test card, then paste the emailed test key. `WINDOWMAC_TRIAL_EXPIRED=1` shows the "trial ended" screen immediately. Setting the Mac's clock back doesn't restore the trial: Windowmac keeps the latest time it has seen in the Keychain.

### Project layout

```
Sources/WindowmacCore   Pure logic: actions, geometry, radial math, cycles, settings, URL commands (unit-tested)
Sources/Windowmac       The app: Accessibility, trigger key event tap, radial menu, preview, stash, settings UI
website/            Landing page (static, deployed on Vercel)
```

## FAQ

**Why does it need Accessibility?** macOS only lets apps move other apps' windows through the Accessibility API. Windowmac uses it for that and nothing else.

**Do I have to grant permission again after updating?** Yes, once. Builds aren't signed with a Developer ID yet, so macOS treats each update as a new app. Windowmac (and the one-line installer) clears the old entry so macOS asks again; just turn Windowmac back on. If it ever stops responding, choose **Fix Accessibility Permission…** from the menu bar icon, or run `tccutil reset Accessibility com.iam8uman.windowmac` and reopen Windowmac.

**How does Strip hide windows that are scrolled off screen?** macOS can't truly hide a window, so columns off the screen are parked against the edge with a thin sliver showing (like Stash). If another display touches that edge, they hang below the screen instead. Turning Strip off, or quitting Windowmac, puts every window back where it was.

**Can I use Caps Lock as the trigger?** Remap Caps Lock to Control in System Settings → Keyboard → Modifier Keys, then choose Right Control in Windowmac. You can also use Hyperkey or Karabiner-Elements.

## License

MIT © 2026 Suman Sharma ([@iam8uman](https://github.com/iam8uman)). Inspired by radial window managers like [Loop](https://github.com/MrKai77/Loop). Windowmac is an independent implementation with no shared code.
