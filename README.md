# Om Meditation

**Listen. Detect. Connect.**

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![State Management](https://img.shields.io/badge/State-Riverpod-00A8E8)
![Audio DSP](https://img.shields.io/badge/DSP-C%2B%2B%20YIN%20FFI-FFB01C)
![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20Windows%20%7C%20Linux-161B22)

A cross-platform, offline-first meditation and Om chanting companion engineered with native real-time acoustic pitch detection, consistency heatmaps, curated ambient soundscapes, and idempotent cloud synchronization.

---

## Table of Contents

- [Key Features & Engineering Highlights](#key-features--engineering-highlights)
- [End-to-End Connection & Data Flow](#end-to-end-connection--data-flow)
- [Layered Architecture & Responsibility Map](#layered-architecture--responsibility-map)
- [Core Technical Pipelines](#core-technical-pipelines)
- [Project Directory Structure](#project-directory-structure)
- [Detailed File-by-File Breakdown](#detailed-file-by-file-breakdown)
- [Tech Stack & Design Tokens](#tech-stack--design-tokens)
- [Getting Started](#getting-started)
- [Screenshots](#screenshots)

---

## Key Features & Engineering Highlights

- **Real-Time Native Acoustic DSP (`yin_pitch_ffi`):** Processes raw microphone PCM audio streams directly on-device via a native C++ YIN pitch-detection engine over Dart FFI, tracking vocal fundamental frequency ($F_0$) and harmonic stability to count valid Om chants with ultra-low latency.
- **Precision Silent Meditation Timer:** Features a circular progress dialer paired with an `Hour : Minute : Second` `CupertinoTimerPicker` target configurator, dual-channel audio playback (looping ambient track + completion alert chime), and automatic session logging.
- **Consistency Heatmaps & Deep Analytics:** Visualizes yearly GitHub-style practice heatmaps, current/best daily streaks, chanting-to-meditation ratios, and historical session logs.
- **Offline-First Idempotent Batch Sync:** Every completed session is persisted locally with a deterministic `client_id` and synced in batches to the Go + MongoDB backend when network connectivity is available, guaranteeing zero duplicate entries on retries.
- **Local Soundscape Caching:** Integrates with the Freesound catalog, sanitizes raw audio filenames (stripping `.wav`/`.mp3` extensions), and caches downloaded tracks locally for instant offline playback.
- **Responsive Cross-Platform Web Viewport:** Renders natively full-screen on mobile devices while automatically constraining desktop and tablet browser viewports into a centered, mobile-proportioned frame (`~1:2.15` aspect ratio) via `LayoutBuilder` and `MediaQuery` overrides.
- **Privacy-First & Atomic Account Lifecycle:** All microphone audio stays strictly in-memory on the device (never recorded or uploaded). Includes secure JWT storage and a 10-second countdown-guarded account deletion flow that atomically wipes cloud and local storage.

---

## End-to-End Connection & Data Flow

This diagram illustrates how data, user actions, audio streams, and network payloads flow across every module in `lib/`:

```mermaid
flowchart TD
    %% Entry & Shell
    MAIN["main.dart<br/>(ProviderScope, Dark Theme, Web Frame, Auth Gate)"]
    LOGIN["screens/auth/login.dart"]
    SIGNUP["screens/auth/signup.dart"]
    TABS["screens/tabs.dart<br/>(Bottom Nav Shell)"]
    DRAWER["widgets/practice_drawer.dart"]

    %% Core Practice Screens
    OM_SCR["screens/om_counting.dart"]
    TIMER_SCR["screens/meditation_timer.dart"]

    %% Stats & Settings Screens
    STATS["screens/stats_screen.dart"]
    ANALYTICS["screens/stats_analytics_screen.dart"]
    SETTINGS["screens/settings.dart"]
    PICKER["screens/sound_picker.dart"]
    ABOUT["screens/about.dart"]

    %% Widgets
    TARGET_BS["widgets/settings_widgets/target_bottom_sheet.dart"]
    TEXT_TILE["widgets/settings_widgets/text_tile.dart"]

    %% Providers
    OM_CTRL["providers/omDetectionController.dart"]
    TIMER_PROV["providers/timer.dart"]
    SESSION_PROV["providers/session_provider.dart"]
    TARGET_PROV["providers/target.dart"]
    TARGET_TIME["providers/target_time.dart"]
    PLAYER["providers/player.dart"]
    ALERT_SND["providers/alert_sound.dart"]
    BG_SND["providers/bg_sound.dart"]
    DL_STATE["providers/sounds_downloads_state.dart"]

    %% Models & Services
    SOUND_MODEL["models/sound.dart"]
    AUTH_SVC["services/auth_services.dart"]

    %% External / Native / Storage
    YIN_FFI(("Native C++ YIN FFI<br/>(Mic PCM to Pitch F0)"))
    LOCAL_DB[("Local Storage<br/>(SharedPrefs + SecureStorage + Audio Cache)")]
    BACKEND(("Go REST API + MongoDB<br/>(/login, /signup, /sessions/sync)"))

    %% Navigation Flow
    MAIN -->|No JWT| LOGIN
    LOGIN <--> SIGNUP
    MAIN -->|Valid JWT| TABS
    LOGIN & SIGNUP -->|Auth Success| TABS
    TABS --> DRAWER
    DRAWER --> SETTINGS & ABOUT
    TABS --> OM_SCR & TIMER_SCR & STATS
    STATS --> ANALYTICS
    SETTINGS --> TARGET_BS & PICKER
    ABOUT & SETTINGS --> TEXT_TILE

    %% Auth & Sync Flow
    LOGIN & SIGNUP & SETTINGS <--> AUTH_SVC
    AUTH_SVC <-->|JWT & Wipe| LOCAL_DB
    AUTH_SVC <-->|REST / HTTPS| BACKEND
    SESSION_PROV <-->|Batch Sync client_id| BACKEND

    %% Audio & Practice Flow
    YIN_FFI -->|Live Pitch & Chant Events| OM_CTRL
    OM_CTRL --> OM_SCR
    TIMER_PROV <--> TIMER_SCR
    TARGET_PROV --> OM_SCR & TARGET_BS & SETTINGS
    TARGET_TIME --> TIMER_SCR & SETTINGS

    %% Sound & Download Flow
    SOUND_MODEL --> PICKER & ALERT_SND & BG_SND
    PICKER <--> DL_STATE
    DL_STATE <-->|Cached .mp3/.wav| LOCAL_DB
    PICKER --> ALERT_SND & BG_SND
    ALERT_SND & BG_SND --> PLAYER
    PLAYER --> OM_SCR & TIMER_SCR & SETTINGS & PICKER

    %% Session Persistence Flow
    OM_SCR & TIMER_SCR -->|Completed Session| SESSION_PROV
    SESSION_PROV <-->|Offline Queue| LOCAL_DB
    SESSION_PROV -->|History, Streaks & Heatmaps| STATS & ANALYTICS
```

---

## Layered Architecture & Responsibility Map

The codebase follows a strict unidirectional dependency hierarchy split across **5 architectural layers**:

```mermaid
graph LR
    subgraph L1 ["1. App Shell & Entry"]
        M1["main.dart"]
        M2["tabs.dart"]
        M3["practice_drawer.dart"]
    end

    subgraph L2 ["2. Feature Screens"]
        S1["om_counting.dart"]
        S2["meditation_timer.dart"]
        S3["stats_screen.dart"]
        S4["stats_analytics_screen.dart"]
        S5["settings.dart"]
        S6["sound_picker.dart"]
        S7["about.dart"]
        S8["login.dart / signup.dart"]
    end

    subgraph L3 ["3. Reusable UI Components"]
        W1["target_bottom_sheet.dart"]
        W2["text_tile.dart"]
    end

    subgraph L4 ["4. Riverpod State & DSP"]
        P1["omDetectionController.dart"]
        P2["session_provider.dart"]
        P3["timer.dart"]
        P4["target.dart & target_time.dart"]
        P5["player.dart"]
        P6["alert_sound.dart & bg_sound.dart"]
        P7["sounds_downloads_state.dart"]
    end

    subgraph L5 ["5. Data Models & External I/O"]
        D1["models/sound.dart"]
        D2["services/auth_services.dart"]
    end

    L1 --> L2
    L2 --> L3
    L2 --> L4
    L3 --> L4
    L4 --> L5
```

---

## Core Technical Pipelines

### 1. Real-Time Pitch Detection Lifecycle
1. `OmCountingScreen` activates `omDetectionController`, opening a live PCM audio capture stream.
2. Audio frames are passed over Dart FFI to the native C++ YIN autocorrelation engine (`yin_pitch_ffi`).
3. Detected $F_0$ frequencies and voicing probabilities are evaluated against sustained vocal thresholds; once a valid Om resonance completes, the chant counter increments and updates the UI progress ring.

### 2. Offline-First Session Sync Protocol
1. Completing a chanting or silent meditation session dispatches a raw, non-derivable event payload (`client_id`, `mode`, `chant_count`, `duration_seconds`, `completed_at`) to `session_provider.dart`.
2. The session is immediately committed to `SharedPreferences` so offline users never lose progress and analytics update instantaneously.
3. When online, `session_provider.dart` flushes unsynced records to `POST /sessions/sync` with a JWT bearer token; the backend enforces a composite unique index on `(user_id, client_id)` for idempotency.

---

## Project Directory Structure

```text
lib/
├── main.dart                                      # Root entry, ProviderScope, theme, auth gate & web frame
├── models/
│   └── sound.dart                                 # Immutable audio track data model
├── providers/
│   ├── alert_sound.dart                           # Selected completion chime state & persistence
│   ├── bg_sound.dart                              # Selected background ambient track state & persistence
│   ├── omDetectionController.dart                 # Native C++ YIN FFI pitch detection & chant counter
│   ├── player.dart                                # Centralized dual-mode audio playback engine
│   ├── session_provider.dart                      # Offline session ledger, batch sync & analytics aggregator
│   ├── sounds_downloads_state.dart                # Local audio download & file-cache state tracker
│   ├── target.dart                                # Daily Om chanting count target state
│   ├── target_time.dart                           # Silent meditation target duration (in seconds) state
│   └── timer.dart                                 # Countdown/elapsed meditation timer state
├── screens/
│   ├── auth/
│   │   ├── login.dart                             # User login screen with JWT storage & error handling
│   │   └── signup.dart                            # User registration screen
│   ├── about.dart                                 # App metadata, acoustic privacy guarantee & attributions
│   ├── meditation_timer.dart                      # Silent meditation dialer & active session screen
│   ├── om_counting.dart                           # Live Om chanting practice & pitch feedback screen
│   ├── settings.dart                              # Targets, HMS timer dialer, audio volumes & account controls
│   ├── sound_picker.dart                          # Freesound catalog browser, previewer & downloader
│   ├── stats_analytics_screen.dart                # Yearly consistency heatmaps & deep trend analytics
│   ├── stats_screen.dart                          # Practice overview, streaks & session history logs
│   └── tabs.dart                                  # Main authenticated bottom-navigation shell
├── services/
│   └── auth_services.dart                         # REST client for /login, /signup & /delete-account
└── widgets/
    ├── practice_drawer.dart                       # Slide-out navigation drawer
    └── settings_widgets/
        ├── target_bottom_sheet.dart               # Modal stepper sheet for setting chant count targets
        └── text_tile.dart                         # Reusable dark-themed key-value display tile
```

---

## Detailed File-by-File Breakdown

### A. Application Entry Point (`lib/`)
* **`main.dart`**: Wraps the entire widget tree in Riverpod's `ProviderScope` with `appResetNotifier` support to purge in-memory state cleanly upon logout or account deletion. Configures the global dark theme, inspects `FlutterSecureStorage` on boot to route between `TabsScreen` and `LoginScreen`, and wraps desktop/tablet web builds inside a `LayoutBuilder` + `MediaQuery` mobile viewport container (`~1:2.15` aspect ratio).

### B. Data Models (`lib/models/`)
* **`sound.dart`**: Defines the immutable `Sound` blueprint (`id`, sanitized display `name` stripped of `.wav`/`.mp3` extensions, preview URL, category `alert` or `background`, and cached local file path) consumed across `SoundPickerScreen`, `alert_sound.dart`, and `bg_sound.dart`.

### C. State Management & Business Logic (`lib/providers/`)
* **`omDetectionController.dart`**: Core acoustic DSP controller. Streams raw microphone PCM frames into the native C++ `yin_pitch_ffi` engine, evaluates fundamental frequency ($F_0$) stability, and emits real-time pitch and chant-completion events to the UI.
* **`session_provider.dart`**: Offline-first session ledger and sync engine. Persists completed sessions locally in `SharedPreferences` with unique `client_id` keys, executes idempotent batch synchronization against `POST /sessions/sync`, and computes daily streaks and heatmap matrices for the analytics screens.
* **`timer.dart`**: Manages the silent meditation countdown/elapsed timer lifecycle (`start`, `pause`, `resume`, `reset`, and completion triggers).
* **`target.dart`**: Stores and persists the user's daily Om chanting count target (e.g., `108` chants) in `SharedPreferences`.
* **`target_time.dart`**: Stores and persists the silent meditation target duration in whole seconds (`saved_meditation_target_seconds`), consumed by `SettingsScreen` (via the HMS `CupertinoTimerPicker`) and `MeditationTimerScreen`.
* **`player.dart`**: Centralized audio playback controller handling looping ambient background soundscapes, one-shot completion alert chimes, and live volume/track previews inside Settings and SoundPicker.
* **`alert_sound.dart` & `bg_sound.dart`**: Hold and persist the user's active alert chime and background ambient `Sound` selections across app restarts.
* **`sounds_downloads_state.dart`**: Tracks download states (`idle`, `downloading`, `downloaded`) and local filesystem paths for Freesound tracks, enabling zero-latency offline playback after initial download.

### D. UI Screens (`lib/screens/`)
* **`auth/login.dart` & `auth/signup.dart`**: Handle user authentication forms, input validation, JWT persistence via `AuthService`, network/CORS error feedback, and post-auth routing to `TabsScreen`.
* **`tabs.dart`**: Authenticated shell hosting bottom navigation across Chanting, Silent Meditation, and Stats screens alongside `PracticeDrawer`.
* **`om_counting.dart`**: Live Om chanting workspace displaying real-time chant counts, vocal pitch feedback from `omDetectionController`, target progress rings from `target.dart`, and session completion commits to `session_provider.dart`.
* **`meditation_timer.dart`**: Silent meditation screen rendering a circular duration dialer bound to `target_time.dart`, driving countdowns via `timer.dart`, playing background ambience, and triggering alert chimes + session logging upon completion.
* **`stats_screen.dart`**: Primary progress dashboard presenting current/best streaks, cumulative chants/meditation minutes, and chronological practice logs.
* **`stats_analytics_screen.dart`**: Deep analytics view rendering yearly GitHub-style consistency heatmaps, chanting vs. silent meditation distributions, and multi-day practice trends.
* **`settings.dart`**: Central configuration and account management hub featuring live current-value subtitles, the chanting target modal (`TargetBottomSheet`), an HMS `CupertinoTimerPicker` duration dialer, logarithmic alert/background volume sliders, soundscape pickers, logout confirmation, and a 10-second timer-locked permanent account deletion flow.
* **`sound_picker.dart`**: Catalog interface for browsing, previewing, downloading, and selecting alert chimes and ambient background tracks.
* **`about.dart`**: Displays application version metadata, the on-device acoustic privacy guarantee, and third-party audio attributions.

### E. Backend & Network Services (`lib/services/`)
* **`auth_services.dart`**: Handles HTTPS communication with `/login`, `/signup`, and `/delete-account`, manages JWT credentials in `FlutterSecureStorage`, and orchestrates full local + remote data erasure on account deletion.

### F. Reusable Widgets (`lib/widgets/`)
* **`practice_drawer.dart`**: Slide-out navigation drawer providing quick access to `SettingsScreen` and `AboutScreen`.
* **`settings_widgets/target_bottom_sheet.dart`**: Dark-themed modal bottom sheet featuring a bounded increment/decrement stepper (`1–1000`) for configuring Om chanting count targets.
* **`settings_widgets/text_tile.dart`**: Reusable dark-card key-value display row ensuring consistent typography and spacing across `SettingsScreen` and `AboutScreen`.

---

## Tech Stack & Design Tokens

### Technology Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | Flutter (Dart 3, Material & Cupertino Widgets) |
| **State Management** | Riverpod (`StateNotifierProvider`, `ProviderScope`) |
| **Native Audio DSP** | C++ YIN Pitch Detection via Dart FFI (`yin_pitch_ffi`) |
| **Audio Playback** | `just_audio` + Local File Caching |
| **Local Persistence** | `shared_preferences` (Offline Queue & Settings), `flutter_secure_storage` (JWT) |
| **Backend & Database** | Go REST API + MongoDB (Compound & TTL Indexed Collections) |

### UI Color Palette

| Token | Hex Code | Usage |
| :--- | :--- | :--- |
| **Background Canvas** | `#0D1117` | Primary scaffold and screen background |
| **Surface Card** | `#161B22` | Elevated cards, app bars, dialogs, and bottom sheets |
| **Primary Text** | `#F5F2EB` | High-contrast warm off-white typography |
| **Chant Accent** | `#FFB01C` | Om chanting highlights, progress rings, and primary CTAs |
| **Meditation Accent** | `CyanAccent` | Silent timer dialer, duration controls, and ambient audio sliders |

---

## Getting Started

### Prerequisites
- **Flutter SDK:** `>= 3.x`
- **Android Build Toolchain:** Android SDK `36` (`compileSdk 36`, AGP `8.9.1`)
- **Backend Server:** Running instance of the Go REST API with CORS enabled for web builds

### Installation & Local Execution

1. **Clone the repository**
   ```bash
   git clone [https://github.com/ShashankRampardos/Om_chanting_app.git](https://github.com/ShashankRampardos/Om_chanting_app.git)
   cd Om_chanting_app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Backend Endpoint**
   Verify the base API URL in `lib/services/auth_services.dart` (and session sync service) points to your active Go backend deployment.

4. **Run the application**
   ```bash
   # Android / iOS Device or Emulator
   flutter run

   # Web Browser (renders inside mobile-proportioned frame on desktop/tablet)
   flutter run -d chrome
   ```

---

## Screenshots

| Live Om Chanting | Silent Meditation Timer | Consistency Heatmaps | Settings & Soundscapes |
| :---: | :---: | :---: | :---: |
| <img src="assets/screenshots/chanting.png" width="210" /> | <img src="assets/screenshots/timer.png" width="210" /> | <img src="assets/screenshots/analytics.png" width="210" /> | <img src="assets/screenshots/settings.png" width="210" /> |