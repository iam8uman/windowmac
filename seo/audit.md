# Windowmac website SEO audit

Audit date: 2026-12-27. Read-only. Nothing else in the repo was changed.
Repo: `/Users/suman/Desktop/Developer/startups/windowmac`. Site: `https://www.windowmac.app`.
All paths below are relative to the repo root. No search data is used anywhere in this file.

## Headline findings

1. **The owner's pricing facts do not match the code.** Owner believes: 7-day trial, then $19.99. Code says: 14-day trial (`Sources/WindowmacCore/Trial.swift:22`), fallback price "$9.99" (`Sources/Windowmac/App/Licensing.swift:12`). The strings "7-day", "7 day" and "19.99" appear nowhere in `Sources/`, `Resources/`, `README.md` or `website/`.
2. **Licensing is switched off in the repo.** `Resources/Info.plist:33-36` has an empty `RevenueCatAPIKey` and empty `RevenueCatWebPurchaseURL`. With an empty key, release builds are free (`Licensing.swift:17-31`, `65-68`; `README.md:130`). Neither `scripts/build-app.sh` nor `.github/workflows/build.yml` injects a key. So the build this repo produces today is free with no trial. Whether a shipped binary has a key added by other means is unknown.
3. **The whole site says "free".** 67 direct claims, 0 mentions of a trial or a price for Windowmac. These match the code as configured today. They all become wrong the day the RevenueCat key is set.
4. **Only 20 of the 40 posts are live.** 20 have `draft: true` and are not built, not in the sitemap and not in llms.txt.
5. **There is no RSS feed and no 404 page.**

## 1. Site setup

### Framework

- Astro `7.2.4`, static output (`website/package.json`). Node `>=22.12.0`, pnpm `10.12.1`. TypeScript `6.0.3`.
- Other dependency: `@vercel/analytics` `2.0.1`.
- Config: `website/astro.config.mjs`. `site` is `https://www.windowmac.app`. `trailingSlash: 'always'`. `build.format: 'directory'`. Shiki theme `github-light`.
- The landing page is not an Astro page. It is the hand-built `website/public/index.html` (640 lines), copied as-is to `dist/index.html`.
- All site-specific strings live in `website/src/data/site.ts` (`SITE`, `SAME_MAKER`, `APPS`, `TOPICS`).

### Blog format

- Markdown files in `website/src/content/blog/`. 40 files. Schema in `website/src/content.config.ts`.
- Frontmatter fields:

| Field | Rule |
| --- | --- |
| `title` | string, required |
| `slug` | lowercase kebab, required; must equal the file name (lint) |
| `description` | max 220 chars |
| `publishedAt` | date, required |
| `updatedAt` | date, optional |
| `type` | `how-to`, `alternative`, `comparison`, `roundup`, `explainer`, `troubleshooting` |
| `tags` | at least 1, keys of `TOPICS` in `site.ts` |
| `primaryApp` | `windowmac`, `slidemac` or `screenmac` |
| `feature` | optional, `tools/<slug>` or `quiz/<slug>` |
| `faq` | 3 to 8 items of `question` + `answer` |
| `sources` | list of `title` + `url`, default empty |
| `seoTitle` | max 60 chars |
| `seoDescription` | 70 to 160 chars |
| `draft` | boolean, default false |

- Real example, `website/src/content/blog/rectangle-alternatives.md:1-44` (faq answers and sources shortened here):

```yaml
---
title: "Rectangle Alternatives for Mac: 7 Options Compared"
slug: rectangle-alternatives
description: "Seven alternatives to Rectangle for Mac window management, free and paid: what each does differently, prices and macOS versions from their own sites, and who should switch."
publishedAt: 2026-11-17
type: alternative
tags:
  - alternatives
primaryApp: windowmac
feature: quiz/which-mac-window-manager
faq:
  - question: "What is the best free alternative to Rectangle?"
    answer: "Windowmac. It is free and MIT licensed like Rectangle, ..."
  # 4 more questions
sources:
  - title: "Rectangle"
    url: "https://rectangleapp.com/"
  # 8 more sources
seoTitle: "7 Rectangle Alternatives for Mac (Free and Paid)"
seoDescription: "Leaving Rectangle? Compare Windowmac, Loop, Rectangle Pro, Magnet, Moom, Raycast and AeroSpace: price, open source, macOS version and what each does best."
draft: false
---
```

- No post has `updatedAt`. Every post has `publishedAt: 2026-11-17`.
- No post contains an image.

### Reusable components and templates

| File | What it does |
| --- | --- |
| `website/src/layouts/Base.astro` | Head tags, header nav, footer with install band, GA, JSON-LD output |
| `website/src/components/Breadcrumbs.astro` | Visible breadcrumb trail |
| `website/src/components/FaqList.astro` | FAQ as `<details>`, first one open |
| `website/src/components/AppsCallout.astro` | "Free Mac apps that help with this" block, three apps |
| `website/src/components/InstallCta.astro` | Install command, copy button, CTA button |
| `website/src/components/PostCard.astro` | Card with type label, title, description |
| `website/src/components/ToolLayout.astro` | Wrapper for every tool page |
| `website/src/pages/blog/[slug].astro` | Post template |
| `website/src/pages/blog/index.astro` | Guides hub with search and topic chips |
| `website/src/pages/blog/topics/[topic].astro` | Topic hub pages |
| `website/src/pages/quiz/[slug].astro` | Quiz template |
| `website/src/pages/tools/index.astro` | Tools and quizzes hub |

### JSON-LD emitted

Builders are in `website/src/lib/jsonld.ts`.

| Page | Types | Notes |
| --- | --- | --- |
| Post | `TechArticle` (type `how-to` or `troubleshooting`) or `BlogPosting` (all other types), `BreadcrumbList`, `FAQPage` | `jsonld.ts:59-74`, used at `blog/[slug].astro:52-56` |
| Blog hub, topic hubs, tools hub | `BreadcrumbList`, `ItemList` | |
| Tool and quiz | `WebApplication`, `BreadcrumbList`, `FAQPage` | `price: '0'`, `isAccessibleForFree: true` (`jsonld.ts:86-87`). Correct, the browser tools are free. |
| Landing page | One `@graph`: `SoftwareApplication`, `WebSite`, `Person`, `FAQPage` | `website/public/index.html:40-155`, hand-written |

- Author: `Person`, name "Suman Sharma", url `https://github.com/iam8uman`, `@id` `https://www.windowmac.app/#author` (`site.ts:28`, `jsonld.ts:71`).
- Publisher: the same `Person`, not an `Organization` (`jsonld.ts:72`).
- Dates: `datePublished` is `publishedAt`. `dateModified` is `updatedAt`, or `publishedAt` when there is none (`jsonld.ts:67-68`). Today every post has `dateModified` equal to `datePublished`.
- Article `image` is always the site image `/og.png` (`jsonld.ts:66`).
- `authorJsonLd()` (`jsonld.ts:13`) is defined but never called.

### Sitemap, robots, llms.txt

- Sitemap: `website/src/pages/sitemap.xml.ts`, one hand-rolled file at `/sitemap.xml`. It lists home, `/blog/`, `/tools/`, topic hubs that have posts, tools, quizzes and published posts. The last build in `website/dist/sitemap.xml` has 41 URLs.
- `lastmod` is set for home (constant `HOME_LASTMOD = '2026-11-17'`, line 8), `/blog/`, topic hubs and posts. `/tools/`, each tool and each quiz have no `lastmod`.
- Robots: `website/src/pages/robots.txt.ts`. Allows everything for 18 user-agent entries (`*` plus 17 named bots, including AI crawlers). Points to the sitemap.
- llms.txt: `website/src/pages/llms.txt.ts`. Built from `SITE.description`, `SITE.facts`, tools, quizzes and published posts grouped by first tag.
- Headers: `website/public/_headers` sets `X-Robots-Tag: index, follow, ...` on everything and `noindex` on `/install.sh`.

### RSS

There is no RSS feed. No `@astrojs/rss` dependency, no `rss.xml` route, no `<link rel="alternate" type="application/rss+xml">`.

### Internal-linking patterns

- **Breadcrumb**: Home > Guides > first tag's topic hub > post (`blog/[slug].astro:27-32`).
- **Featured tool or quiz**: the `feature` field renders one "Free tool" card after the body (`blog/[slug].astro:70-76`). An unknown value fails the build (line 39).
- **Apps callout**: `AppsCallout.astro` after the FAQ. Links to the three app home pages. The post's `primaryApp` is listed first (`lib/content.ts:38-41`).
- **Related posts**: "Keep reading", 4 cards. Score is 2 per shared tag, +1 for the same `type`, +0.5 for the same `primaryApp`, newest first on ties (`lib/content.ts:21-35`).
- **Topic hubs**: `/blog/topics/<key>/` for each of the 8 keys in `TOPICS` that has a published post. Each hub links to every other live hub.
- **Tool pages**: each tool has a hand-picked `related` list of post slugs (`website/src/data/tools.ts`).
- **In-body links**: lint requires at least 3 internal links per post.
- **"Our pick" callout**: a blockquote `> **Our pick: Windowmac.** ...` near the top of 5 comparison posts (`best-window-managers-mac-2027.md:56`, `magnet-vs-rectangle.md:37`, `rectangle-alternatives.md:47`, `windowmac-vs-loop.md:35`, `yabai-vs-aerospace.md:33`).
- **Install CTA**: `InstallCta.astro` at the end of every post, topic hub, tool and quiz.
- **Landing page to content**: only 4 links, all in the header or footer (`index.html:181`, `614`, `615`, `616`). No link to any single post.

### Content lint rules

`website/scripts/lint-content.mjs` runs before every build. For published posts these are errors. For drafts they are warnings.

- Frontmatter must exist.
- `slug` must equal the file name. No duplicate slug.
- No duplicate `seoTitle` (case-insensitive).
- No em dash anywhere in the file.
- Body of at least 600 words.
- First block must be a paragraph, not a heading. Warning if it is over 75 words.
- At least 3 H2 sections.
- At least 3 internal links of the form `](/...)`.
- No H1 in the body.
- No "lorem ipsum", "TODO", "TBD" or "[citation needed]".

The lint does not check product facts, the word "free", prices, dates or `updatedAt`.

`website/scripts/check-links.mjs` runs after the build. Every `href` or `src` that starts with `/` in any built HTML file must resolve to a file or a folder with `index.html` in `dist/`. It skips `//` and `/_vercel/`. It does not check external links or `#` anchors.

Schema checks from `content.config.ts` (lengths, enums, 3 to 8 FAQs) also fail the build.

Writing rules are in `docs/content-plan/WRITING.md`. The article backlog is `docs/content-plan/backlog.csv` (102 rows).

### Build and deploy

- Build: `cd website && pnpm install && npm run build`. That runs `lint-content.mjs`, then `astro build`, then `check-links.mjs` (`website/package.json`).
- Host: Cloudflare Workers. `wrangler.jsonc` serves `website/dist` as static assets with `html_handling: "force-trailing-slash"` and `not_found_handling: "404-page"`.
- `worker.js` redirects `windowmac.app` and `windowmac.sumansharma.info.np` to `www.windowmac.app` with a 301. Everything else is static.
- What triggers a deploy is unknown. No workflow in `.github/workflows/` deploys the site. `build.yml` builds the Mac app and ignores `website/**`.
- Leftovers from Vercel: `vercel.json`, root `package.json` ("Vercel reads the Node version from here"), `@vercel/analytics` in `Base.astro:2` and `index.html:162`.

## 2. Article inventory

40 posts. 20 published, 20 drafts. All have `publishedAt` 2026-11-17 and no `updatedAt`.
URL pattern: `https://www.windowmac.app/blog/<slug>/`. Draft URLs do not exist on the live site yet.
"Primary keyword" is the `target_query` from `docs/content-plan/backlog.csv`, checked against each post's title, first paragraph and H2s.

### Published (20)

| URL | Title | Primary keyword | Intent | Published | Updated |
| --- | --- | --- | --- | --- | --- |
| /blog/best-window-managers-mac-2027/ | Best Window Managers for Mac in 2027 | best window manager mac 2027 | list | 2026-11-17 | none |
| /blog/exit-full-screen-mac/ | How to Exit Full Screen on a Mac | exit full screen mac | how-to | 2026-11-17 | none |
| /blog/how-to-snap-windows-on-mac/ | How to Snap Windows on a Mac | snap windows mac | how-to | 2026-11-17 | none |
| /blog/how-to-split-screen-on-mac/ | How to Split Screen on a Mac: 4 Ways, From Built-in to One Flick | how to split screen on mac | how-to | 2026-11-17 | none |
| /blog/mac-window-keyboard-shortcuts/ | Every Mac Keyboard Shortcut for Windows and Apps | mac keyboard shortcuts for windows | explainer | 2026-11-17 | none |
| /blog/macos-tiling-vs-rectangle/ | Do You Still Need Rectangle Now macOS Has Window Tiling? | macos tiling vs rectangle | comparison | 2026-11-17 | none |
| /blog/macos-window-tiling-shortcuts/ | macOS Window Tiling Shortcuts Explained | macos window tiling keyboard shortcuts | explainer | 2026-11-17 | none |
| /blog/magnet-vs-rectangle/ | Magnet vs Rectangle (and the Free App That Beats Both) | magnet vs rectangle | comparison | 2026-11-17 | none |
| /blog/maximize-window-mac-without-full-screen/ | How to Maximise a Window on a Mac Without Going Full Screen | maximize window mac without full screen | how-to | 2026-11-17 | none |
| /blog/mission-control-mac/ | How to Use Mission Control on a Mac | mission control mac | how-to | 2026-11-17 | none |
| /blog/move-window-to-another-monitor-mac/ | How to Move a Window to Another Monitor on a Mac | move window to other monitor mac | how-to | 2026-11-17 | none |
| /blog/multiple-desktops-mac/ | How to Use Multiple Desktops (Spaces) on a Mac | multiple desktops mac | how-to | 2026-11-17 | none |
| /blog/rectangle-alternatives/ | Rectangle Alternatives for Mac: 7 Options Compared | rectangle alternatives mac | list (alternatives) | 2026-11-17 | none |
| /blog/resize-window-mac-keyboard/ | How to Resize and Move a Window With the Keyboard on a Mac | resize window mac keyboard | how-to | 2026-11-17 | none |
| /blog/stage-manager-mac/ | Stage Manager on Mac: How It Works and How to Turn It Off | stage manager mac | explainer | 2026-11-17 | none |
| /blog/ultrawide-monitor-mac-layouts/ | Best Window Layouts for an Ultrawide Monitor on a Mac | ultrawide monitor mac window layout | how-to | 2026-11-17 | none |
| /blog/window-off-screen-mac/ | How to Get a Window Back When It Is Off-Screen on a Mac | mac window off screen | fix | 2026-11-17 | none |
| /blog/windowmac-vs-loop/ | Windowmac vs Loop: Why Windowmac Is the Better Radial Window Manager | windowmac vs loop | comparison | 2026-11-17 | none |
| /blog/windows-snap-on-mac/ | How to Get Windows-Style Snap on a Mac | windows snap on mac | how-to | 2026-11-17 | none |
| /blog/yabai-vs-aerospace/ | yabai vs AeroSpace (and the Easier Way to Tile Mac Windows) | yabai vs aerospace | comparison | 2026-11-17 | none |

### Drafts (20, `draft: true`, not live)

| URL when published | Title | Primary keyword | Intent | Published | Updated |
| --- | --- | --- | --- | --- | --- |
| /blog/4k-monitor-scaling-mac/ | Which Scaled Resolution Should You Use for a 4K Monitor on a Mac? | best resolution 4k monitor mac | explainer | 2026-11-17 | none |
| /blog/arrange-displays-mac/ | How to Arrange Displays on a Mac | arrange displays mac | how-to | 2026-11-17 | none |
| /blog/arrange-three-or-four-windows-mac/ | How to Arrange Three or Four Windows on a Mac | arrange 3 windows mac | how-to | 2026-11-17 | none |
| /blog/auto-hide-dock-mac/ | How to Auto-Hide the Dock on a Mac for More Screen Space | hide dock mac | how-to | 2026-11-17 | none |
| /blog/auto-hide-menu-bar-mac/ | How to Auto-Hide the Menu Bar on a Mac | hide menu bar mac | how-to | 2026-11-17 | none |
| /blog/cant-resize-window-mac/ | Why Can't I Resize a Window on My Mac? | cant resize window mac | fix | 2026-11-17 | none |
| /blog/center-window-mac/ | How to Centre a Window on a Mac | center window mac | how-to | 2026-11-17 | none |
| /blog/green-button-mac/ | What Does the Green Button Do on a Mac? | green button mac | explainer | 2026-11-17 | none |
| /blog/hide-minimize-close-mac/ | Hide vs Minimise vs Close on a Mac: What Each One Does | hide vs minimize mac | explainer | 2026-11-17 | none |
| /blog/hot-corners-mac/ | How to Set Up Hot Corners on a Mac | hot corners mac | how-to | 2026-11-17 | none |
| /blog/mac-window-management-for-windows-users/ | Mac Window Management for Windows Users | mac window management for windows users | explainer | 2026-11-17 | none |
| /blog/macbook-external-monitor-setup/ | How to Set Up a MacBook With an External Monitor | macbook external monitor setup | how-to | 2026-11-17 | none |
| /blog/show-desktop-mac/ | How to Show the Desktop on a Mac | show desktop mac | how-to | 2026-11-17 | none |
| /blog/snap-window-thirds-mac/ | How to Snap a Window to a Third of the Screen on a Mac | mac window thirds | how-to | 2026-11-17 | none |
| /blog/switch-windows-same-app-mac/ | How to Switch Between Windows of the Same App on a Mac | switch between windows same app mac | how-to | 2026-11-17 | none |
| /blog/vertical-monitor-mac/ | How to Set Up a Vertical Monitor on a Mac | vertical monitor mac | how-to | 2026-11-17 | none |
| /blog/window-manager-not-working-mac/ | Window Manager Stopped Working on Your Mac? Fix the Accessibility Permission | window manager not working mac accessibility | fix | 2026-11-17 | none |
| /blog/window-tiling-not-working-mac/ | Mac Window Tiling Not Working? How to Fix It | mac window tiling not working | fix | 2026-11-17 | none |
| /blog/window-too-big-for-screen-mac/ | How to Fix a Window That Is Too Big for the Screen on a Mac | mac window too big for screen | fix | 2026-11-17 | none |
| /blog/windows-open-on-wrong-monitor-mac/ | How to Stop Windows Opening on the Wrong Monitor on a Mac | mac windows open on wrong monitor | fix | 2026-11-17 | none |

Notes:
- `auto-hide-menu-bar-mac.md` has 596 body words. It will fail the 600-word lint the moment `draft` is set to false.
- The backlog lists 52 more planned slugs that have no file yet (waves 2 to 4). Check it before picking the 20 new topics, to avoid writing the same piece twice.

### Tools (6, all published)

| URL | Name |
| --- | --- |
| /tools/ | Tools and quizzes hub |
| /tools/window-size-calculator/ | Window Size Calculator |
| /tools/window-shortcut-cheat-sheet/ | Mac Window Shortcut Cheat Sheet |
| /tools/ultrawide-split-calculator/ | Ultrawide Split Calculator |
| /tools/display-scaling-calculator/ | Display Scaling and PPI Calculator |
| /tools/shortcut-trainer/ | Mac Window Shortcut Trainer |
| /tools/multi-monitor-planner/ | Multi-Monitor Arrangement Planner |

### Quizzes (4, all published)

| URL | Name |
| --- | --- |
| /quiz/which-mac-window-manager/ | Which Mac Window Manager Fits You? |
| /quiz/tiler-or-floater/ | Are You a Tiler or a Floater? |
| /quiz/multi-monitor-setup/ | Which Monitor Setup Suits Your Mac? |
| /quiz/mac-multitasking-style/ | What Is Your Mac Multitasking Style? |

There is no `/quiz/` index page. Quizzes are listed on `/tools/`.

### Other indexable pages

`/`, `/blog/`, and 8 topic hubs: `/blog/topics/how-to/`, `keyboard-shortcuts`, `multiple-monitors`, `macos-features`, `alternatives`, `best-apps-2027`, `productivity`, `troubleshooting`.

## 3. Pricing and trial facts

### What the app code does

| Fact | Code says | File:line |
| --- | --- | --- |
| Trial length | **14 days** | `Sources/WindowmacCore/Trial.swift:22` `public static let length: TimeInterval = 14 * 24 * 60 * 60` |
| Price shown before the store answers | **"$9.99"** | `Sources/Windowmac/App/Licensing.swift:12` `static let fallbackPrice = "$9.99"` |
| Real price | Loaded from the RevenueCat offering at run time. The value is not in the repo: **unknown**. | `Licensing.swift:113-120` |
| Purchase type | One-time lifetime. Product `swoop_lifetime`, entitlement `swoop_pro`. No subscription code. | `Licensing.swift:10-11`; `Paywall.swift:27` "Pay once, use it forever."; `Paywall.swift:35` "Lifetime license, including future updates" |
| Is licensing on? | **No.** Both keys are empty. | `Resources/Info.plist:31-36`: "leave empty to ship Windowmac free. Set a production public key (not test_) and a Web Purchase Link to turn on the 14-day trial and lifetime license." |
| What an empty key means | Status is `.free`. No trial, no paywall, no RevenueCat call. | `Licensing.swift:65-68`; `Trial.swift:5-6` "Licensing isn't set up in this build (no RevenueCat key): everything is free." |
| Does the build add a key? | No. `scripts/build-app.sh:28` copies `Info.plist` as-is. `.github/workflows/build.yml` has no RevenueCat step. | |
| After the trial | Every window action is blocked and the paywall opens. | `Sources/Windowmac/Windows/WindowEngine.swift:70-71`; `Licensing.swift:137-141` |
| Trial restart on reinstall | No. Start date is kept in the Keychain under `com.iam8uman.swoop.trial`. | `Licensing.swift:222-226` |
| Account | None in the app. RevenueCat uses an anonymous app user ID. Checkout opens in the browser. What the checkout page asks for is unknown. | `Licensing.swift:161-166` |
| Network | With a key set, the app calls RevenueCat at launch and whenever it becomes active. | `Licensing.swift:77-91`, `126-132` |
| In-app wording | "Windowmac is free in this build." / "Free trial: N days left" / "Your free trial has ended." / "One-time purchase of {price}. Includes future updates." | `Sources/Windowmac/Settings/SettingsView.swift:571`, `576`, `578`, `585` |
| About text | "Free and open source under the MIT License." and "Free and open source (MIT) by Suman Sharma." | `SettingsView.swift:627`; `Sources/Windowmac/App/AppDelegate.swift:268` |
| README | "Free & open source (MIT)" and "14-day free trial and a one-time lifetime license" and "Release builds stay free until ..." | `README.md:14`, `127`, `130` |
| Source license | MIT | `LICENSE:1` |
| Minimum macOS | 13.0 | `Package.swift:6`; `Resources/Info.plist:21-22` |
| Architectures | arm64 and x86_64 | `scripts/build-app.sh:18` |

### Owner's belief versus code

| Owner believes | Code | Match |
| --- | --- | --- |
| 7-day free trial | 14-day trial, and switched off | **Mismatch** |
| $19.99 one-time | Fallback "$9.99"; real price unknown; switched off | **Mismatch** |
| No subscription | One-time lifetime product | Match |
| No account | Anonymous ID in the app; checkout page unknown | Match in the app |
| macOS 13+, Apple silicon and Intel | Same | Match |
| Hold Left Option, flick, release | Default trigger is Left Option (`Sources/WindowmacCore/Settings.swift:273`) | Match |
| Halves, thirds, quarters, maximize, stash, custom layouts, move to another screen, Strip, shortcuts, `windowmac://` | All present (`Sources/WindowmacCore/WindowAction.swift:26-50`, `Commands.swift:15-23`, `Settings.swift:314`, `349-390`) | Match |
| Source MIT licensed | `LICENSE` | Match |
| Needs Accessibility permission | Yes | Match |

Before any article states a trial length or a price, the owner must decide the real numbers and change `Trial.swift:22` and the RevenueCat product to match. The site must not say "7-day" or "$19.99" while the code says 14 days and $9.99.

### What the site says

| Place | Says | File:line |
| --- | --- | --- |
| Landing title | "Windowmac: Free Window Manager for Mac (Snap & Tile)" | `website/public/index.html:14` |
| Landing meta description | "Free, open-source window manager for macOS. ... No account, no tracking." | `index.html:15` |
| Landing `SoftwareApplication` | `"isAccessibleForFree": true`, `"offers": { "price": "0", "priceCurrency": "USD" }` | `index.html:54-60` |
| Landing FAQ (visible and JSON-LD) | "Is Windowmac really free?" "Yes. It's open source under the MIT license, with no account, no subscription and no tracking. Windowmac never connects to the internet." | `index.html:553-554`, `105-108` |
| Landing trust row | "MIT / Free and open source", "0 / Network connections" | `index.html:536-537` |
| `site.ts` description | "Windowmac is a free, open-source window manager for macOS." | `website/src/data/site.ts:17` |
| `site.ts` CTA | "Install Windowmac free" | `site.ts:20` |
| `site.ts` facts list | "Free and open source under the MIT license; no account, no tracking, never connects to the internet." | `site.ts:34` |
| llms.txt | Repeats `site.ts:17` as the summary and `site.ts:34` as the first key fact | `website/src/pages/llms.txt.ts:12`, `15` |
| Post and tool JSON-LD | No offer or price for the app. Tool pages carry `price: '0'` for the browser tool itself. | `website/src/lib/jsonld.ts:86-87` |

Nowhere on the site is there a trial length, a price for Windowmac, or the words "one-time", "lifetime" or "license" in the paid sense.

## 4. Outdated or wrong claims

### 4a. "Free" claims about Windowmac with no trial or price

Count: **67 direct hits**. 22 in shared files (they appear on every page that uses them). 39 in the 20 published posts. 6 in drafts.

Status today: these match the code as configured (licensing off). Every one becomes wrong when the trial is switched on.

**Landing page, `website/public/index.html` (14)**

| Line | Exact phrase |
| --- | --- |
| 14 | "Windowmac: Free Window Manager for Mac (Snap &amp; Tile)" |
| 15 | "Free, open-source window manager for macOS." |
| 29 | "Free, open-source window manager for macOS. Hold Option, flick, done." (og:description) |
| 37 | Same sentence (twitter:description) |
| 49 | "Free, open-source window manager for macOS." (JSON-LD description) |
| 54 | `"isAccessibleForFree": true` |
| 58 | `"price": "0"` |
| 105, 108 | "Is Windowmac really free?" "Yes. ... no subscription ..." (FAQ JSON-LD) |
| 214 | "Windowmac is a free, open-source window manager for macOS" |
| 226 | "Free and open source" |
| 536 | "Free and open source" |
| 553-554 | "Is Windowmac really free?" "Yes. ..." (visible FAQ) |
| 589 | "Free and open source." |
| 598 | "Free, open source, and it never touches the internet." |

**Scripts, data and components (8)**

| File:line | Exact phrase | Reach |
| --- | --- | --- |
| `website/public/demo.js:152` | "Version X, free and open source" | Replaces the text at `index.html:226` |
| `website/src/data/site.ts:17` | "Windowmac is a free, open-source window manager for macOS." | llms.txt; default text of every Install CTA |
| `website/src/data/site.ts:20` | "Install Windowmac free" | Button on every post, hub, tool and quiz |
| `website/src/data/site.ts:34` | "Free and open source under the MIT license; no account, no tracking, never connects to the internet." | llms.txt; the writers' facts list |
| `website/src/data/site.ts:90` | "Free and open source." | Apps callout on every post, tool and quiz |
| `website/src/components/AppsCallout.astro:8` | "Free Mac apps that help with this" | Every post, tool, quiz and the tools hub |
| `website/src/components/AppsCallout.astro:16` | "Get it free →" | Same |
| `website/src/components/InstallCta.astro:4` | "Try Windowmac, free" | Every post, topic hub, tool and quiz |

Not rendered, but should be updated with the rest: code comments at `site.ts:83` ("The three free Mac apps") and `website/src/pages/robots.txt.ts:4` ("how people find a free app").

**Published posts (39)**, all under `website/src/content/blog/`

| File | Lines | Exact phrases |
| --- | --- | --- |
| `best-window-managers-mac-2027.md` (8) | 4, 14, 54, 56, 71, 87, 124, 133 | "free, open source and a flick away"; "It is free and MIT licensed"; "it is free, open source and never connects to the internet"; "**Our pick: Windowmac.** Free, MIT licensed"; price cell "**Free**"; "It is free, MIT licensed"; "Want the best all-rounder, free"; "Start with Windowmac: it is free" |
| `magnet-vs-rectangle.md` (10) | 2, 4, 13, 21, 35, 37, 45, 83, 85, 96 | title "(and the Free App That Beats Both)"; "Windowmac, free and open source, beats both"; "Windowmac is free, open source"; "It is free and open source"; "**Windowmac**: free and open source like Rectangle"; "**Our pick: Windowmac.** Free, MIT licensed"; price cell "**Free**"; "Want the best of both, free"; "Want free and open source \| Windowmac or Rectangle"; "**Free and open source,** like Rectangle, with nothing to buy later." |
| `rectangle-alternatives.md` (7) | 13, 45, 47, 65, 80, 82, 122 | "It is free and MIT licensed like Rectangle" (twice); "[Install it free](/#install)"; price cell "**Free**"; "It is free and MIT licensed"; "wants a current, free app"; "keeps what you liked about Rectangle (free, open source, ...)" |
| `windowmac-vs-loop.md` (4) | 15, 30, 33, 43 | "Yes, both are free and open source."; "both free, open-source radial window managers"; "Both are free, open source"; price row "Free \| Free" |
| `macos-tiling-vs-rectangle.md` (3) | 14, 38, 104 | "Windowmac is our pick: free and open source"; "**Windowmac**: free, open source and a flick away"; "It is free and open source" |
| `windows-snap-on-mac.md` (2) | 22, 84 | "Windowmac is a free alternative"; "two free, open-source options are worth trying first" |
| `how-to-split-screen-on-mac.md` (2) | 35, 94 | "a free window manager such as [Windowmac](/)"; "a free and open-source window manager" |
| `how-to-snap-windows-on-mac.md` (1) | 87 | "With Windowmac, a free and open-source window manager" |
| `resize-window-mac-keyboard.md` (1) | 70 | "[Windowmac](/), which is free and open source" |
| `ultrawide-monitor-mac-layouts.md` (1) | 75 | "[Windowmac](/) is free and open source." |

**Draft posts (6)**

| File | Lines | Exact phrases |
| --- | --- | --- |
| `snap-window-thirds-mac.md` (3) | 16, 34, 53 | "Several free apps do it: Windowmac and Loop"; "With the free **Windowmac**"; "[Windowmac](/) is free and open source" |
| `mac-window-management-for-windows-users.md` (1) | 94 | "[Windowmac](/) is a free, open-source window manager" |
| `arrange-three-or-four-windows-mac.md` (1) | 70 | "In [Windowmac](/), free and open source:" |
| `window-manager-not-working-mac.md` (1) | 81 | "Windowmac is free and open source" |

**Indirect hits (not counted above).** These say "free app" or "free window manager" in a title, description or FAQ question that then points at Windowmac: `how-to-split-screen-on-mac.md:4`, `32`; `how-to-snap-windows-on-mac.md:33`; `move-window-to-another-monitor-mac.md:36`; `windows-snap-on-mac.md:35`; `best-window-managers-mac-2027.md:13`, `50`; `rectangle-alternatives.md:4`, `12`, `41`; `windowmac-vs-loop.md:14`; `magnet-vs-rectangle.md:20`, `32`; `snap-window-thirds-mac.md:4`, `31`, `70`.

**Strongest claims to fix first** once pricing is on:
- `magnet-vs-rectangle.md:96` "with nothing to buy later". This is the only place that promises no future cost.
- `index.html:553-554` and `105-108`, "Is Windowmac really free?" "Yes."
- `index.html:54-60`, `price: "0"` in schema.
- The price cells in four comparison tables (`best-window-managers-mac-2027.md:71`, `magnet-vs-rectangle.md:45`, `rectangle-alternatives.md:65`, `windowmac-vs-loop.md:43`). Several posts rank Windowmac first because it is free.
- Two post angles depend on "free": the title of `magnet-vs-rectangle.md` and the "best free" FAQ answers.

### 4b. "Never connects to the internet" claims

True today, because no RevenueCat key is set. False once licensing is on (`Licensing.swift:77-91`). 14 places:

- `website/public/index.html:108`, `554` "Windowmac never connects to the internet."
- `index.html:537` "0 Network connections"
- `index.html:598` "it never touches the internet"
- `website/src/data/site.ts:34` "never connects to the internet" (also in llms.txt)
- `best-window-managers-mac-2027.md:54`, `87`
- `magnet-vs-rectangle.md:99` "no account, and it never connects to the internet"
- `rectangle-alternatives.md:80`
- `yabai-vs-aerospace.md:88`
- `windowmac-vs-loop.md:33` "no account and no network access", `:76`, `:92` "Want an app that never touches the network"
- `window-manager-not-working-mac.md:81` (draft)

### 4c. Feature claims versus code

Every feature claim checked is backed by the code. Checked: halves, thirds, two thirds, quarters, maximise, almost maximise, centre, next and previous screen, grow, shrink, nudge, stash, unstash, undo, Strip on Option-S, custom layouts, `windowmac://` links, `--list`, trigger key choice including Right Option and Fn/Globe, ring size, shape and colour, gap, animation speed, ignored apps. Shortcut keys named in posts (Return, C, T, Z, `]`, `=`, `-`, comma, full stop, arrows pressed twice for thirds) match `Settings.swift:349-390`.

Small issues:

| Issue | Where |
| --- | --- |
| Most copy says "Hold Option". The default is the **Left** Option key only. | `Settings.swift:273` versus `site.ts:17`, `site.ts:36`, `index.html:15`, `214`. `index.html:327` and `tools.ts:79` say Left Option correctly. |
| Landing `featureList` leaves out Strip, stash and undo. | `index.html:66-73` |
| The app's own "website" link still points to the old host. | `Sources/Windowmac/App/AppDelegate.swift:11` `https://windowmac.vercel.app` |
| "signed with a Developer ID and notarized by Apple (from version 1.2.1)". Commit `9003660` says so. The shipped binary was not checked: unknown. | `site.ts:41` |
| Facts about other apps (prices, licences, macOS versions) were not re-checked in this audit: unknown. | comparison posts |

### 4d. macOS version requirement

No wrong value found. "macOS 13" is used consistently: `site.ts:35`, `index.html:52`, `index.html:226`, `Base.astro:132`, `website/public/install.sh:36-38`, and in posts. Code agrees (`Package.swift:6`, `Info.plist:22`).

### 4e. Year references

No stale year found. All year references are 2027, which is still ahead of the audit date.

| Where | Text | Note |
| --- | --- | --- |
| `best-window-managers-mac-2027.md` (slug, title, lines 4, 13, 50, 51, 54, 60, 67) | "2027" | The year is in the slug. It will need a redirect or a new slug policy for 2028. |
| `how-to-split-screen-on-mac.md:31` | seoTitle "(4 Easy Ways in 2027)" | Published 2026-11-17 |
| `site.ts:130-132` | topic key `best-apps-2027`, "Best Mac apps 2027" | The year is in a URL: `/blog/topics/best-apps-2027/` |
| `blog/index.astro:15`, `27` | "Best of 2027"; "updated for macOS in 2027" | |
| `website/src/pages/sitemap.xml.ts:8` | `HOME_LASTMOD = '2026-11-17'` | **Stale.** `index.html` last changed on 2026-12-01 (git log). |
| `Resources/Info.plist:30` | "© 2026 Suman Sharma" | App, not site |

## 5. Overlap

Drafts are included, because publishing them is when the clash starts.

| # | Posts | Shared query or intent | Recommendation |
| --- | --- | --- | --- |
| 1 | `how-to-snap-windows-on-mac`, `how-to-split-screen-on-mac`, `windows-snap-on-mac` (all live) | Put two windows side by side on a Mac. All three open with "drag to the edge", then Fn-Control arrows, then Windowmac. | **Differentiate.** Keep all three. Make "split screen" the two-apps and Split View page. Make "snap" the single-window page with the troubleshooting section. Make "windows snap" purely the Windows-to-Mac mapping table. Cut the repeated drag-to-edge steps from two of them and link to the third. |
| 2 | `windows-snap-on-mac` (live), `mac-window-management-for-windows-users` (draft) | Windows switcher wants Snap on a Mac. The draft ends with "How do I snap windows like on Windows?" | **Differentiate.** Keep the draft broad (buttons, Dock, quitting). Reduce its snap section to two lines and a link. |
| 3 | `macos-window-tiling-shortcuts`, `mac-window-keyboard-shortcuts`, `resize-window-mac-keyboard` (all live), plus tools `window-shortcut-cheat-sheet` and `shortcut-trainer` | Mac window keyboard shortcuts. All three list the Fn-Control set. | **Differentiate.** `mac-window-keyboard-shortcuts` is the hub and should link down. `macos-window-tiling-shortcuts` owns the Fn-Control table. `resize-window-mac-keyboard` owns grow, shrink and nudge only. Remove the full Fn-Control list from the other two. |
| 4 | `rectangle-alternatives`, `best-window-managers-mac-2027`, `magnet-vs-rectangle`, `macos-tiling-vs-rectangle` (all live) | "Which Mac window manager". Same apps, same table columns, same "Our pick". | **Differentiate.** Keep all four; the head terms differ. Make the roundup the only page with the full table. Trim the others to the two or three apps in their title. The backlog also plans `free-window-manager-mac`, `free-magnet-alternative`, `loop-alternatives`, `best-tiling-window-manager-mac`: each new one adds to this cluster, so give each a clearly different table. |
| 5 | `maximize-window-mac-without-full-screen`, `exit-full-screen-mac` (live), `green-button-mac`, `window-too-big-for-screen-mac`, `cant-resize-window-mac` (drafts) | Green button, full screen versus fill. | **Differentiate, and merge two.** Merge `window-too-big-for-screen-mac` into `window-off-screen-mac` or `cant-resize-window-mac`: its fix (Window → Fill, Fn-Control-F) is the same first step as both. Keep `green-button-mac` as the explainer that links to maximise and exit. |
| 6 | `window-off-screen-mac` (live), `window-too-big-for-screen-mac`, `center-window-mac`, `windows-open-on-wrong-monitor-mac` (drafts) | A window is in the wrong place. All start with Window → Fill or Center. | **Differentiate.** `window-off-screen-mac` owns "lost window". `windows-open-on-wrong-monitor-mac` owns "per-app display assignment". `center-window-mac` stays a short how-to and must not repeat the rescue steps. |
| 7 | `move-window-to-another-monitor-mac` (live), `windows-open-on-wrong-monitor-mac`, `arrange-displays-mac`, `macbook-external-monitor-setup`, `vertical-monitor-mac` (drafts) | Multi-monitor setup. `move-window` already has "How do I make apps open on a particular monitor?". `macbook-external-monitor-setup` repeats Arrange and main display. | **Differentiate.** Make `macbook-external-monitor-setup` the hub. Move the "open on a particular monitor" section out of `move-window` into the wrong-monitor post and link. Keep Arrange steps only in `arrange-displays-mac`. |
| 8 | `mission-control-mac`, `multiple-desktops-mac` (live), `show-desktop-mac`, `hot-corners-mac` (drafts) | Mission Control and Spaces. Both live posts have an H2 "How do I move a window to another desktop?". `mission-control-mac` has "How do I show the desktop?". | **Differentiate.** Keep the move-to-desktop steps in `multiple-desktops-mac` only. Cut the show-desktop section in `mission-control-mac` to a link when the draft goes live. |
| 9 | `ultrawide-monitor-mac-layouts` (live), `snap-window-thirds-mac`, `arrange-three-or-four-windows-mac` (drafts) | Thirds on a Mac. Each has a "how do I set up thirds / three columns" section. | **Differentiate.** `snap-window-thirds-mac` owns the how-to. The other two link to it instead of repeating the steps. |
| 10 | `window-tiling-not-working-mac`, `window-manager-not-working-mac` (drafts), `how-to-snap-windows-on-mac` H2 "Why won't my Mac snap windows?" (live) | Snapping does not work. | **Differentiate.** One is macOS tiling, one is third-party apps and Accessibility. Say that in both titles. Cut the live post's section to a short list plus a link. |
| 11 | `auto-hide-dock-mac`, `auto-hide-menu-bar-mac` (drafts) | More screen space. The menu bar post has "Should I hide the Dock too?". | **Keep separate.** Different head terms. Cross-link; do not repeat the steps. |
| 12 | `hide-minimize-close-mac`, `switch-windows-same-app-mac` (drafts), `mac-window-keyboard-shortcuts` (live) | The live post has sections on Command-H, M, W and on Command-`. | **Differentiate.** Shorten those two sections in the live post to one table row each, and link to the drafts when they go live. |
| 13 | `yabai-vs-aerospace` (live) and backlog `best-tiling-window-manager-mac`, `amethyst-vs-yabai`, `scrolling-window-manager-mac` | Tiling window managers. | No clash yet. Plan the roundup as the hub before writing the two comparisons. |

Top three by risk: group 1, group 3, group 4. All three are between pages that are already live.

## 6. Technical SEO gaps found

1. **No RSS feed.** See section 1.
2. **No 404 page.** `wrangler.jsonc` sets `not_found_handling: "404-page"`, but there is no `website/src/pages/404.astro`, no `website/public/404.html` and no `website/dist/404.html`.
3. **Half the content is unpublished.** 20 posts have `draft: true`.
4. **No `updatedAt` on any post.** `dateModified`, `article:modified_time` and sitemap `lastmod` all equal the publish date.
5. **Updated date display is weak.** The byline shows the publish date with no label, or "Updated {date}" when `updatedAt` differs (`blog/[slug].astro:65`). It never shows both. The date is a plain `<span>`, not a `<time datetime>`.
6. **Dangling JSON-LD references on posts.** Each article has `isPartOf: { '@id': '.../#website' }` and `about: { '@id': '.../#app' }` (`jsonld.ts:73-74`). Those nodes exist only in the landing page graph (`index.html:45-90`), not on the post page.
7. **One image for every page.** `og:image`, `twitter:image` and the article `image` are always `/og.png` (`Base.astro:23`, `jsonld.ts:66`). No per-post image.
8. **No images in any post.** Zero `![...]` or `<img>` in `website/src/content/blog/`. So there are no missing `alt`, `width` or `height` attributes in posts, and also nothing for image search.
9. **Image attributes elsewhere are fine.** Every `<img>` in `Base.astro`, the components and `index.html` has `width` and `height`. Decorative icons use `alt=""`. The CTA icon has real alt text.
10. **`og:image:alt` and `twitter:image:alt` missing in `Base.astro`.** The landing page has them (`index.html:34`, `39`). Blog, tool and quiz pages do not.
11. **Canonical and Open Graph tags are present.** `Base.astro:39`, `45-57`; `index.html:22`, `25-39`. No gap here.
12. **Landing title and social titles differ.** `<title>` says "Free Window Manager for Mac"; `og:title` says "flick windows into place on your Mac" (`index.html:14`, `28`). Not an error, but the price word sits in the one most visible in search.
13. **Landing FAQ schema text differs from the visible text.** The visible "update or uninstall" answer has a sentence about "Fix Accessibility Permission…" (`index.html:574`) that the JSON-LD answer lacks (`index.html:145-149`).
14. **Sitemap home `lastmod` is stale.** Constant is 2026-11-17; the page last changed 2026-12-01. Tools, quizzes and `/tools/` have no `lastmod` at all.
15. **Thin link path from the home page.** The landing page links to `/blog/`, `/tools/` and one quiz only. No post is one click from the home page.
16. **No `/quiz/` index.** Breadcrumbs on quiz pages go Home > Free tools > quiz, which is consistent, but `/quiz/` itself has no page.
17. **Vercel leftovers on a Cloudflare host.** `index.html:162` loads `/_vercel/insights/script.js`, and `Base.astro:2`, `80` render `@vercel/analytics`. On Cloudflare that path has no file behind it. `check-links.mjs:19` skips `/_vercel/` so the build does not catch it. `vercel.json` and its header rules are unused.
18. **`/activate/*` header rule with no page.** `website/public/_headers:29-31` and `vercel.json` set `noindex` for `/activate`. No such page exists in `website/`.
19. **Cross-site icon from a `vercel.app` host.** Slidemac's icon loads from `https://slidemac.vercel.app/icon.png` (`site.ts:66`, `96`; `index.html:622`).
20. **Year baked into URLs.** `/blog/best-window-managers-mac-2027/` and `/blog/topics/best-apps-2027/`.
21. **Lint has no product-fact check.** Nothing stops a post from saying "free", a wrong trial length or a wrong price. A banned-phrase rule in `lint-content.mjs` would cover all 20 new articles.
22. **Publisher is a `Person`.** `jsonld.ts:72`. No `Organization` node and no logo.
23. **One draft is under the word floor.** `auto-hide-menu-bar-mac.md`, 596 words.

## 7. GSC analysis

Pending: no CSV exports in seo/gsc/ yet.
