# Next Session Planning

## 1. Hardware Encoding for Screen Recorder
- **Goal**: Switch `gpu-screen-recorder` from CPU fallback (`libx264`) to Intel Iris Xe VA-API hardware encoding for lower CPU usage and battery drain.
- **Steps**:
  1. Install the Intel media driver:
     ```bash
     sudo pacman -S intel-media-driver
     ```
  2. Test `gpu-screen-recorder` without `-fallback-cpu-encoding yes` (or verify `vaInitialize` succeeds and `gpu-screen-recorder` automatically selects VA-API H.264/HEVC).
  3. Verify `ScreenRecorderTool.qml` records smoothly at 60 fps with minimal CPU load.

---

## 2. Lockscreen & Idle (`hyprlock` + `hypridle`)
- **Goal**: Add a cohesive lockscreen and idle management themed dynamically with `pywal16` colors so it matches the active wallpaper/theme automatically.
- **Steps**:
  1. Check/install `hyprlock` and `hypridle`:
     ```bash
     sudo pacman -S hyprlock hypridle
     ```
  2. Create `hypr/hyprlock.conf` (and symlink to `~/.config/hypr/hyprlock.conf`):
     - Source `~/.cache/wal/colors-hyprland.conf` (or generated pywal16 color variables) for background, accent ring, text, and error colors.
     - Use the current wallpaper (`WallpaperDaemon.currentWallpaper` / `~/.cache/wal/...`) with blur, circular `~/.face` avatar, clock/date in `JetBrainsMono Nerd Font`, and input field.
  3. Create `hypr/hypridle.conf` (and symlink to `~/.config/hypr/hypridle.conf`):
     - Auto-dim screen, lock with `hyprlock`, and DPMS off/suspend timeouts.
     - Start `hypridle` via `exec-once` in `hypr/hyprland.lua`.
  4. Wire lock action in `PowerPanel.qml` and `ArchMenuPanel.qml` / `keybindings.lua` (`SUPER + L` → `hyprlock`).
