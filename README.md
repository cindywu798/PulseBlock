# PulseBlock · 慢屿专注

> **Anti-Anxiety ADHD Visual Time-Blocking, Tactile Rotary Dial Focus Timer & Thermal Receipt Daily Review**  
> **反焦虑 ADHD 视觉时间积木 · 拟物旋钮专注仪 · 复古热敏纸今日小票复盘**

Native SwiftUI iOS App (`iOS 16.0+`, Swift 5, zero third-party dependencies) crafted with a warm tactile cream, matte terracotta, muted sage, soft indigo, and sunbeam amber aesthetic inspired by Braun & Teenage Engineering physical objects.

## Highlights

- **True Bilingual EN / 简体中文**: Defaults to system locale with an instant `EN / 中` toggle pill in the top bar across every screen, routine pack, micro-step, and thermal receipt.
- **Tab 1 — Visual Timeline (`今日积木`)**: Color-coded ADHD-friendly time blocks (`Calm / Flow / Spark / Recharge`), duration pills (`5m / 15m / 25m / 45m / 60m`), one-tap check-off, direct **"Start Now"** dial launch, and **"Overwhelmed? Pick 1 Tiny Step"** anti-paralysis 2-minute micro-action picker.
- **Tab 2 — Tactile Focus Dial (`拟物专注仪`)**:
  - Physical circular rotary dial (`TactileDialView`) draggable from 2–90 minutes with 60 radial ticks, crisp haptic clicks (`UISelectionFeedbackGenerator`), and synthesized mechanical detent ticks (`AVAudioEngine`).
  - **2-Minute Painless Ignition Mode (`2分钟无痛启动`)**: Break task initiation paralysis with a 2-minute micro-timer that gently offers **"Keep Rolling (+15m)"** or **"Celebrate & Stop"**.
  - **Real-Time Procedural Soundscapes (`AVAudioEngine`)**: Synthesized **Pink Rain**, **Warm Brown Noise**, and **Soft Lo-Fi Drone** respecting `.ambient` audio session.
  - **Live Breathing Ring & Distraction Parking Lot (`+ Park Thought`)** without leaving focus mode.
- **Tab 3 — Parking Lot & Routine Packs (`灵感暂存箱 & 模板`)**: Convert parked intrusive thoughts straight into time blocks, or populate your day with curated packs (`ADHD Gentle Morning`, `Deep Work 90m`, `Exam Study Sprint`, `Evening Unwind`).
- **Tab 4 — Viral Thermal Paper Daily Receipt (`今日小票复盘`)**: Serrated-edge retro thermal paper receipt with completed focus blocks, total calm minutes, energy balance bar, rotated rubber mood stamps, paper textures, barcode art, and **1-tap 3× High-Res PNG Export (`ImageRenderer` → Share Sheet)**.
- **Tab 5 — Rhythm Insights & StoreKit 2 Plus (`节奏统计 & 设置`)**: 7-day calm focus minutes chart, zero-guilt streak, StoreKit 2 `PulseBlock Plus` upgrade card, language/sound/haptics toggles, and sample data reset.

## Automated iOS CI / TestFlight

- GitHub Actions workflow `.github/workflows/testflight.yml` builds on `macos-15` with Xcode Release archive, Apple Cloud Signing (`ExportOptions.plist`), automatic Bundle ID registration (`scripts/asc_helper.py`), and TestFlight upload.
- Bundle ID: `com.cindy.PulseBlock` · Team ID: `G52H23284U` · Deployment Target: `iOS 16.0`

## Interactive Web Preview

Open [`WebPreview/index.html`](WebPreview/index.html) in any modern browser to interact with all 5 tabs, twist the tactile rotary dial with Web Audio mechanical ticks & synthesized ambient noise, test 2-minute ignition, and export a high-res thermal paper receipt PNG.
