<div align="center">

<img src="docs/readme_hero.svg" alt="Re-Learn The Basics Animated Hero Banner" width="100%" />

<br/>

<img src="https://readme-typing-svg.demolab.com?font=Nunito&weight=800&size=22&duration=2800&pause=900&color=6C47D9&center=true&vCenter=true&width=720&lines=10+Handcrafted+Math+Worlds+%E2%80%A2+240+Rainbow+Stars;Timer+Blitz+(90s)+%26+Endless+Marathon+Challenges;18+Collectible+Stickers+%E2%80%A2+3+Gold+World+Themes;Daily+Quests+%E2%80%A2+3+Save+Slots+%E2%80%A2+Seasonal+Christmas+Mode" alt="Animated Feature Highlights" />

![Version](https://img.shields.io/badge/Version-Beta%200.15-6C47D9?style=for-the-badge)
![Engine](https://img.shields.io/badge/Godot-4.7-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![Language](https://img.shields.io/badge/GDScript-100%25-219EBC?style=for-the-badge)
![Platforms](https://img.shields.io/badge/Platforms-Windows%20%7C%20Linux%20%7C%20Android-2D936C?style=for-the-badge)

</div>

---

## Overview

**Re-Learn The Basics** is a cozy, stress-free educational math game designed to help learners build speed, intuition, and confidence with numbers alongside **Pip**, their animated owl companion. Players explore **10 handcrafted math worlds** across **8 escalating mastery levels** (240 total stars), unlock animated and world-transforming stickers, complete daily math quests, and test their skills in **Champion Challenges**.

---

## Key Features

### 10 Math Worlds (8 Levels Each — 240 Total Stars)
Every activity scales smoothly from Level 1 fundamentals up to Level 8 Rainbow Star mastery, with visual aids, gentle retry hints, and **Pip's Study Recap** on the results screen for any tricky questions:

| # | Activity | Core Math Focus |
|---|---|---|
| 1 | **The Little Shop** | Addition, making change, and shop price reasoning |
| 2 | **Puzzle Doors** | Missing addends and mental arithmetic locks |
| 3 | **Little Builder** | Multiplication, arrays, and percentage builds |
| 4 | **Fair Sharing** | Division and equal grouping |
| 5 | **Number Patterns** | Sequences, skip-counting, and rule discovery |
| 6 | **Clock & Time** | Elapsed time, durations, and unit conversions |
| 7 | **Rocket Shapes** | Geometry, perimeters, angles, and shape logic |
| 8 | **Coin Jar** | Multi-step value counting, averages, and riddles |
| 9 | **Balance Scale** | Equation balancing via a non-calculator **Token Tray** (`+100 / +10 / +5 / +1`) |
| 10 | **Number Forge** | Place-value construction via a **Base-10 Bead Lock** (`100s / 10s / 1s`) |

### Champion Challenges (Unlocked at 100% World Completion)
- **Timer Blitz (90s):** 3-phase escalating sprint — **Warm-Up (1x)**, **Rush Hour (1.5x)**, and **Final Fever (2x points & coins)** at `0:30` remaining with timestamp-synced fast OST crossfading, quick-solve speed bonuses (`FAST!`, `LIGHTNING!`), rechargeable free skips, and milestone coin chests.
- **Endless Marathon (3 Hearts):** Escalating mixed-world survival stream with heart-loss feedback, streak scoring, and dedicated soundtrack.
- **Points-Only Scoring:** Pure personal-best point tracking (`PTS`) with animated score roll-ups and coin payouts.

### Sticker Shop, World Themes & Cosmetics (18 Stickers)

<div align="center">
  <img src="docs/readme_showcase.svg" alt="Gold Premium Animated World Themes Showcase" width="100%" />
</div>

- **9 Cozy Classics** with playful hover-lift polish.
- **6 Violet Animated Legends** featuring dual-layer procedural VFX and holographic shaders (`Comet Trail`, `3D Orbit`, `Nebula Float`, `Wing Flutter`, `Prism Rays`, `Solar Flame`).
- **3 Gold Premium World Stickers** (`Aurora Crown`, `Starfall Comet`, `Golden Blossom`) that transform the **entire game background** across all screens with Polar Northern Lights, Cosmic Starfall Comets, or Golden-Hour Sakura Blossoms.

### Progression, Seasonal Events & Accessibility
- **Daily Quests & Trophy Shelf:** 3 fresh daily math missions seeded by calendar date plus 10 lifetime trophy achievements rewarding bonus coins.
- **3 Save Slots & Player Profiles:** Independent profiles with custom player names, personalized Pip greetings, and a **Grand Math Master Certificate** at 240/240 stars.
- **Seasonal December Holiday Mode (Dec 1 – Dec 31):** Automatically dresses Pip in a Santa suit, transforms the default sky into a snowy winter wonderland with falling snow, holiday string lights, snow-capped pine trees, and plays a seamless `1:55` Christmas OST (never overriding equipped Gold Sticker worlds).
- **Grand Champion Rewards:** Full 4-frame royal cape & crown costume for Pip, procedural sunburst aura, interactive party tricks, and a dedicated **Completed Theme OST** at max stars.
- **Accessibility & Audio Controls:** Independent BGM and SFX volume sliders, quick mid-game Pause audio toggles, **Reduce Motion** mode, multi-resolution & fullscreen support, and safe 2-step Save Reset.

---

## Controls

| Action | Input |
|---|---|
| Enter digits | `0–9` keys or on-screen keypad / touch |
| Submit answer | `Enter` or **CHECK** button |
| Delete digit | `Backspace` or **Clear** button |
| Request Hint (Challenges) | `H` key or **Hint** button |
| Use Skip Charge (Timer Blitz) | `S` key or **Skip** button |
| Pause / Back | `Esc` |

---

## Project Structure

```text
re-learn-the-basics/
├── autoload/
│   └── game_state.gd             # Progression, 3 save slots, audio/OST mixer, quests & trophies
├── assets/
│   ├── art/                      # Vector SVGs (Pip costumes, backgrounds, stickers, icons)
│   ├── audio/                    # Original OSTs (Cozy, Activity, Timer Normal/Fast, Endless, Christmas, Completed) & SFX
│   └── ui/                       # Shared Godot theme and vector UI icons
├── scenes/
│   ├── intro/                    # Procedural "Arc-Based Nexus" studio intro
│   ├── title/                    # Title screen
│   ├── menu/                     # Main Menu, Progress & Sticker Shop, Settings, About
│   ├── activities/               # 3-page Activities Hub (Worlds 1–10)
│   ├── shop/                     # The Little Shop & Results Screen (with Study Recap)
│   ├── play/                     # Unified Math Activity scene (Worlds 2–10)
│   ├── challenges/               # Champion Challenges Hub & Challenge Play (Timer Blitz / Endless)
│   └── components/               # Reusable UI, SkyBackground, MenuGoldFX, StickerView, CelebrationFX, Modals
└── scripts/
    ├── math/                     # Question generators for all 10 math worlds
    └── ui/                       # Expressive TalkingAvatar animation controller
```

---

## Running & Exporting from Source

### Requirements
- **Godot Engine 4.7+** (Standard / GDScript edition)
- *(For Android APK export)* OpenJDK 17 and Android SDK (`build-tools` + `platform-tools`) configured in **Editor Settings → Export → Android**

### Run Locally
1. Clone the repository:
   ```bash
   git clone https://github.com/Sancho-soft/RE-LEARN-THE-BASICS.git
   ```
2. Open `project.godot` in **Godot 4.7**.
3. Press **`F5`** (or click **Run Project**) to start from the Studio Intro.

### Export Builds
Preconfigured export presets are included in `export_presets.cfg` for:
- **Windows Desktop** (`.exe` + `.pck`)
- **Linux** (`.x86_64` + `.pck`)
- **Android** (`.apk`, Landscape / `gl_compatibility` mobile renderer)

---

## Credits

### Creators
- **Tom Arizobal**
- **Aldren Louie Reyes**

### Testers
- **Alex Andrew Beniga**
- **John David Oquindo**
- **Maverick Matillano**

### Tester / Completed Game (100%)
- **John Benedic Dutaro**

<br/>

<div align="center">
  <img src="docs/readme_footer.svg" alt="Sancho-Soft Animated Footer" width="100%" />
</div>
