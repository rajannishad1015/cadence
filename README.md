<div align="center">

# Cadence Lake

**A calm, 100% offline focus timer for Android — built with Flutter, Dart, and custom GLSL shaders.**

[![Version](https://img.shields.io/badge/version-13.0.0-0d6b57?style=for-the-badge)](https://github.com/rajannishad1015/cadence)
[![Platform](https://img.shields.io/badge/Android-8.0%2B-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/rajannishad1015/cadence)
[![Flutter](https://img.shields.io/badge/Flutter-3.41-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Privacy](https://img.shields.io/badge/Internet%20Permission-NONE-1a1a1a?style=for-the-badge)](#privacy--offline-first-architecture)

<br/>

[Live Demo](#-demo) • [Screenshots](#-screenshots) • [Features](#-features) • [Time & Weather](#-living-wallpapers--weather) • [Architecture](#-privacy--offline-first-architecture) • [Build](#-build-from-source)

<br/>

<img src="docs/demo.gif" alt="Cadence Lake Demo Walkthrough" width="320" style="border-radius: 24px;" />

<sub><i>23-second walkthrough rendered directly from Flutter: launch transition, accelerated focus session, completion celebration, Focus Garden, ambient mixer, sleep timer, and unlockable scenes.</i></sub>

</div>

---

## ✨ Why Cadence?

Most focus apps want an account, a subscription, and a constant internet connection. **Cadence Lake** is different:

- **Zero Internet Permission** — verified at build time via `aapt dump permissions`. Your tasks, history, and audio stay on your device.
- **Living Glass Interface** — frosted dial, backdrop blur clipped to foreground controls, floating navigation bar, animated selection indicators, and spring-physics buttons.
- **Dynamic Local-Time Lighting** — skies, water reflections, and glass colors shift naturally through morning, afternoon, sunset, and night using only your phone's local clock.
- **Procedural Ambient Audio** — synthesized locally through a single stereo Android `AudioTrack` with gain ramping. Zero downloaded audio packs.
- **Optional Strict Focus** — Android Accessibility guard that gently returns you to Home when selected distracting apps open during a running work timer.

---

## 🎬 Demo

<div align="center">

| Launch & Focus Session | Completion & Rewards | Ambient Mixer & Scenes |
| :---: | :---: | :---: |
| Accelerated work timer in Zen mode with Deep Focus active | Growing plant, XP & confetti celebration sheet | Local soundscapes, sleep timer, Northern Lights & Lantern Garden |

</div>

> **Tip:** The demo GIF above was generated headlessly from `tool/movie.dart` using real Flutter rendering and illustrative sample data.

---

## 📸 Screenshots

### Living Wallpapers & Weather

Cadence shifts both lighting and weather locally — **no location or network access required**.

<table>
  <tr>
    <td align="center" width="25%">
      <img src="docs/screenshots/timer-morning-rain.png" alt="Morning Rain" width="210" /><br/>
      <b>Morning • Rain</b><br/>
      <sub>Warm golden light & soft rain</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/screenshots/timer-afternoon.png" alt="Afternoon Clear" width="210" /><br/>
      <b>Afternoon • Clear</b><br/>
      <sub>Clear blue glass & calm lake</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/screenshots/timer-sunset-snow.png" alt="Sunset Snow" width="210" /><br/>
      <b>Sunset • Snow</b><br/>
      <sub>Coral & rose tones with drift</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/screenshots/timer-night-storm.png" alt="Night Storm" width="210" /><br/>
      <b>Night • Storm</b><br/>
      <sub>Moonlight, rain & deep blue glass</sub>
    </td>
  </tr>
</table>

### Productivity, Analytics & Focus Guard

<table>
  <tr>
    <td align="center" width="25%">
      <img src="docs/screenshots/tasks-planner.png" alt="Tasks and Smart Focus Planner" width="210" /><br/>
      <b>Tasks & Planner</b><br/>
      <sub>Smart Focus Planner & cycles</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/screenshots/analytics-island.png" alt="Analytics with Expanded Dynamic Island" width="210" /><br/>
      <b>Analytics & Island</b><br/>
      <sub>Expanded Dynamic Island + stats</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/screenshots/settings.png" alt="Settings" width="210" /><br/>
      <b>Settings</b><br/>
      <sub>Motion, weather & timer options</sub>
    </td>
    <td align="center" width="25%">
      <img src="docs/screenshots/strict-focus.png" alt="Strict Focus" width="210" /><br/>
      <b>Strict Focus</b><br/>
      <sub>Optional Accessibility app guard</sub>
    </td>
  </tr>
</table>

---

## 🚀 Features

<details open>
<summary><b>🆕 What's New in Version 13</b></summary>

- **Reorganized More tab** — direct shortcuts for Projects, Calendar, and History, with expandable groups for Focus tools, Reports, Garden & rewards, and Settings & appearance.
- **Rich task editor** — add tags, notes, and editable checklist steps while creating a task. Edit steps in place, check them off, or remove them.
- **Safer project & task management** — archive projects to exclude them from focus suggestions; deleting a project moves tasks and sessions to `General`; deleting a task clears dependencies while preserving history.
- **Full session editing** — open any session in History, Calendar, or Analytics to adjust time, duration, task, project, review, and notes with automatic overlap checks.
- **Accurate cycle counts** — task cycles are rebuilt from linked, completed focus and flow sessions (including after backup restore).
- **Hardened backups** — duplicate record IDs and circular dependencies are rejected, broken links are cleaned on load, and large saves run on background JSON encoding.

</details>

<details>
<summary><b>🌦️ Living Wallpapers, Dynamic Island & Performance (v12)</b></summary>

- **Weather modes** — `Auto` simulates conditions from local time, date, and scene. Or lock to `Clear`, `Clouds`, `Rain`, `Snow`, `Fog`, or `Storm` (with slow lightning glow).
- **In-app Dynamic Island** — appears on other tabs while a timer runs or is paused. Tap or swipe down to expand, pause/resume, or jump back to the timer.
- **Fluid gestures** — slide across the navigation bar to switch tabs, swipe up on the dial to enter Zen mode, and swipe down to exit. Pressed glass buttons compress and spring back.
- **Adaptive performance** — `Auto` tracks frame timings and respects Android Battery Saver; `Full` keeps maximum detail; `Saver` disables backdrop blur, lowers particle counts, and caps ambient repaints at 15 fps (timer & gestures remain independent).
- **Background audio** — Android media playback service keeps focus and sleep soundscapes alive when you switch apps, with a notification action to stop sound without resetting your timer.

</details>

<details>
<summary><b>📅 Smart Focus Planner & Monthly Insights</b></summary>

- **Smart Focus Planner** — set deadlines, priorities, and estimated cycles on each task. Choose your daily availability window and Cadence auto-builds a schedule with short and long breaks, respecting prerequisites.
- **Calendar integration** — corner dots mark open task deadlines; tap a date to jump right in.
- **Monthly insights** — summarizes all projects with period-over-period comparisons, 2-hour peak-productivity windows, interruption tag tracking, and local Markdown export.
- **Weekly report** — automatic Monday–Sunday breakdown comparing incomplete weeks against the same weekdays of the previous week.

</details>

<details>
<summary><b>🌱 Focus Garden, Missions & Unlockable Scenes</b></summary>

- **Living sprout** — grows during every active work session (using configured Focus duration as the reference in Flowmodoro).
- **Rare plants** — every 7th completed plant is a **Golden Maple**, and every 15th is a **Moon Blossom** (takes priority on overlaps).
- **Day & night life** — butterflies drift in daylight; fireflies glow at night.
- **XP & levels** — completed work sessions grant `10 XP + 1 XP/min`. Bonuses unlock for daily targets, two-session days, active weeks, and streak milestones (3, 7, 14, 30 days). Levels advance every 100 XP.
- **Unlockable themes & scenes** — earn **Wild Mint**, **Iris**, **Northern Lights** (100 XP), and **Lantern Garden** (250 XP) purely from your local history.

</details>

<details>
<summary><b>🎧 Procedural Ambient Sound Mixer</b></summary>

- **Three presets**: Cabin, Coast, and Grove.
- **Eight individual channels**: rain, fireplace, ocean, forest, thunder, brown noise, binaural tones, and mechanical tick.
- **Follow wallpaper** — automatically matches the soundscape to all seven scenes (including surf for Ocean and bird calls for Japanese Garden).
- **Sleep timer** — schedule 5 to 90 minutes of ambient audio independently of your focus interval.
- **Single AudioTrack synthesis** — smooth gain ramps with zero track restarts when adjusting sliders.

</details>

<details>
<summary><b>🛡️ Deep Focus & Strict Focus</b></summary>

- **Deep Focus** — hides navigation, reset, skip, and sound controls and pauses wallpaper motion during a focus session. Leaves Android notifications and Do Not Disturb untouched.
- **Strict Focus (optional)** — separate Accessibility service (`FocusGuard`) that watches only window changes for user-selected apps during a running work timer and returns you to Home.
  - Does **not** read screen contents, log activity, or disable apps.
  - Automatically pauses on breaks, pause, or completion.
  - App selection stays strictly local and is excluded from JSON backups.

</details>

<details>
<summary><b>🧩 Home Screen Widget & Live Notifications</b></summary>

- **Cadence widget** — translucent frosted card with start, pause, resume, and reset controls. Refreshes with the 4 time-of-day glass palettes.
- **Live timer notification** — Android `Chronometer` showing remaining time with pause/resume and expandable Reset. No task titles or notes appear on the lock screen.
- **Boot rescheduling** — `TimerAlarm` reschedules active intervals after device reboot.

</details>

---

## 🌅 Living Wallpapers & Weather

Colors blend smoothly for **30 minutes on either side** of each boundary using only the local system clock:

| Local Time | Period | Glass & Sky Palette |
| :---: | :---: | :--- |
| `06:00 – 12:00` | **Morning** | Warm golden light |
| `12:00 – 17:00` | **Afternoon** | Clear blue glass |
| `17:00 – 19:00` | **Sunset** | Coral and rose tones |
| `19:00 – 06:00` | **Night** | Moonlight and deep blue glass |

Available scenes: **Lake**, **Japanese Garden**, **Snow Mountains**, **Ocean**, **Space**, plus unlockable **Northern Lights** and **Lantern Garden**.

---

## 🔒 Privacy & Offline-First Architecture

Cadence is built with **zero third-party Flutter platform plugins** — only Flutter's embedding and custom Android method channels.

```mermaid
flowchart LR
    UI["Flutter UI & GLSL Shader<br/>(lib/ + shaders/lake.frag)"]
    MC["Method Channels"]
    DB["Private Local JSON<br/>(Backup & Restore)"]
    AUD["Sounds.java + Playback.java<br/>(Stereo AudioTrack Service)"]
    ALM["TimerAlarm.java + CadenceWidget.java<br/>(Exact Alarms & Live Widget)"]
    FG["FocusGuard.java<br/>(Optional Accessibility Service)"]

    UI <--> MC
    UI <--> DB
    MC <--> AUD
    MC <--> ALM
    MC <--> FG
```

| Android Permission | Purpose |
| :--- | :--- |
| `VIBRATE` | Haptic touch feedback & two-part session completion pulse |
| `POST_NOTIFICATIONS` | Live timer chronometer & completion alerts |
| `USE_EXACT_ALARM` | Accurate timer deadlines across sleep/idle |
| `RECEIVE_BOOT_COMPLETED` | Reschedule active intervals after reboot |
| `FOREGROUND_SERVICE` / `_MEDIA_PLAYBACK` | Background ambient audio playback |
| `INTERNET` | **Not requested** (enforced by `assemble.ps1`) |

---

## 🕹️ Controls Cheat Sheet

| Screen | Action |
| :--- | :--- |
| **Focus Dial** | Tap to open presets, Flowmodoro & controls • Swipe up for Zen • Swipe down to exit |
| **Navigation Bar** | Tap or slide across tabs to switch smoothly |
| **Dynamic Island** | Tap or swipe down to expand • Pause/resume • Tap `Open timer` to return |
| **Tasks** | Tap a task to edit notes, tags, dependencies & checklist • Play button starts timer |
| **Stats** | Tap any bar for daily breakdown • Share icon exports CSV or Markdown |
| **More** | Shortcuts to Projects, Calendar, History, Focus Garden, Badges & Settings |

---

## 🛠️ Build from Source

### Prerequisites
- Flutter `3.41.2` / Dart `3.11`
- JDK `17`
- Android SDK & Build Tools `34`
- Gradle `8.7`
- LLVM `llvm-strip`
- PowerShell `7`

### Commands

```powershell
# 1. Fetch dependencies (offline-capable after initial cache)
flutter pub get

# 2. Analyze Dart code
dart analyze lib tool

# 3. Build, package (arm64-v8a, armeabi-v7a, x86_64), sign & verify APK
pwsh -NoProfile -File assemble.ps1
```

The signed APK is written to `build/Cadence-Offline.apk`.
> **Note:** No signing keystore is committed to this repository. `assemble.ps1` expects your private key at `%USERPROFILE%\.android\cadence-offline\`.

### Regenerate Preview Assets

Both preview entry points run in a local headless Flutter renderer and are excluded from the release APK:

- `tool/preview.dart` — renders the screenshots using illustrative sample data.
- `tool/movie.dart` — renders the silent 23-second walkthrough video (`build/motion9.mp4`).
- `tool/terrain.dart` — optional baker for static terrain layers used by `shaders/lake.frag`.

---

## ⬆️ Upgrading from Earlier Versions

1. In Cadence v3–v12, go to **Settings → Backup & restore → Export JSON Backup**.
2. Install the updated APK over the existing app (keep the existing app installed).
3. Upgrades from v4–v12 keep the local Flutter workspace automatically; v3 upgrades migrate via an offscreen, network-blocked WebView.
4. Keep your JSON backup until you have verified your tasks and history.

---

<div align="center">

Made offline with Flutter, Dart, and GLSL shaders.  
App ID: `app.cadence.offline` • Version Code: `13` • Android 8.0+

</div>
