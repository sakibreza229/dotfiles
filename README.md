# Dotfiles

> [!WARNING]
> **Under Development:** These dotfiles are actively being built and are **not finished yet**. Configs, layouts, and scripts may change frequently or require manual setup.

Personal **Arch Linux + Hyprland** dotfiles powered by **Quickshell**, **pywal16**, **Kitty**, and **Cava**.

## Highlights
- **Quickshell Shell & Statusbar**: Custom glassmorphic bar, workspaces, active window controls, media marquee, system tray, notification center, OSD popups, and dynamic theming (`pywal16` + custom presets).
- **Quick Tools & Docks**: Clipboard manager (with image support), Emoji & Kaomoji picker, Color Picker (`grim` + `magick`), Screenshot (`grim` + `slurp`), Screen Recorder (`gpu-screen-recorder`), and an Apps dock.
- **Wallpaper Engine**: GPU shader transitions (`grow` / `outer`) with live `pywal16` color extraction.
- **Terminal & Audio**: Kitty with dynamic `pywal16` colors and block cursor trail, plus Cava audio visualizer synced to the active theme.

## Custom Icon Theme

You can use any Linux icon theme across GTK, Quickshell, and Qt apps:

1. **Install your icon theme** into `~/.local/share/icons/<YourIconTheme>` or `/usr/share/icons/<YourIconTheme>` (the theme name must match the folder containing `index.theme`).
2. **Update GTK 3 & GTK 4** in `gtk/gtk-3.0/settings.ini` and `gtk/gtk-4.0/settings.ini`:
   ```ini
   gtk-icon-theme-name=<YourIconTheme>
   ```
   And update `gsettings` for live GTK / portal apps:
   ```bash
   gsettings set org.gnome.desktop.interface icon-theme '<YourIconTheme>'
   ```
3. **Update Quickshell** in `quickshell/shell.qml`:
   ```qml
   //@ pragma IconTheme <YourIconTheme>
   ```
   *(Qt apps automatically inherit the GTK icon theme via `QT_QPA_PLATFORMTHEME=gtk3` in `hypr/hyprland.lua`.)*
4. **Reload Quickshell** (or restart your session) to apply the new icons everywhere.

## Upcoming
See [PLANNING.md](PLANNING.md) for upcoming features and improvements.

## License
Licensed under the [MIT License](LICENSE).
