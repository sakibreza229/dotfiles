{
  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/master/doc/json_schema.json",
  "logo": {
    "type": "auto",
    "padding": {
      "top": 1,
      "left": 2,
      "right": 3
    },
    "color": {
      "1": "{{primary}}",
      "2": "{{secondary}}"
    }
  },
  "display": {
    "separator": "  ",
    "color": {
      "keys": "{{primary}}",
      "title": "{{secondary}}",
      "output": "{{onSurface}}",
      "separator": "{{outline}}"
    }
  },
  "modules": [
    "title",
    {
      "type": "separator",
      "string": "─"
    },
    { "type": "os", "key": "󰣇 OS" },
    { "type": "host", "key": "󰌢 Host" },
    { "type": "board", "key": "󰚗 Board" },
    { "type": "bios", "key": "󰘚 BIOS" },
    { "type": "bootmgr", "key": "󰐥 Bootmgr" },
    { "type": "initsystem", "key": "󰒓 Init" },
    { "type": "kernel", "key": "󰌽 Kernel" },
    { "type": "uptime", "key": "󰅐 Uptime" },
    { "type": "loadavg", "key": "󰓅 Load" },
    { "type": "processes", "key": "󰔂 Processes" },
    { "type": "packages", "key": "󰏗 Packages" },
    { "type": "shell", "key": "󰆍 Shell" },
    { "type": "editor", "key": "󰷈 Editor" },
    { "type": "locale", "key": "󰗊 Locale" },
    "break",
    { "type": "de", "key": "󰧨 DE" },
    { "type": "wm", "key": " WM" },
    { "type": "wmtheme", "key": "󰔎 WM Theme" },
    { "type": "theme", "key": "󰉼 Theme" },
    { "type": "icons", "key": "󰀻 Icons" },
    { "type": "font", "key": "󰛖 Font" },
    { "type": "cursor", "key": "󰇀 Cursor" },
    { "type": "display", "key": "󰍹 Display" },
    { "type": "brightness", "key": "󰃠 Brightness" },
    { "type": "wallpaper", "key": "󰸉 Wallpaper" },
    { "type": "terminal", "key": "󰄛 Terminal" },
    { "type": "terminalfont", "key": "󰛖 Term Font" },
    { "type": "terminalsize", "key": "󰩨 Term Size" },
    { "type": "terminaltheme", "key": "󰏘 Term Theme" },
    "break",
    { "type": "cpu", "key": "󰻠 CPU" },
    { "type": "cpucache", "key": "󰘚 CPU Cache" },
    { "type": "gpu", "key": "󰢮 GPU" },
    { "type": "vulkan", "key": "󰌵 Vulkan" },
    { "type": "opengl", "key": "󰌵 OpenGL" },
    { "type": "opencl", "key": "󰌵 OpenCL" },
    { "type": "memory", "key": "󰍛 Memory" },
    { "type": "physicalmemory", "key": "󰍛 RAM Modules" },
    { "type": "swap", "key": "󰾴 Swap" },
    { "type": "disk", "key": "󰋊 Disk" },
    { "type": "btrfs", "key": "󰋊 Btrfs" },
    { "type": "physicaldisk", "key": "󰋊 Physical Disk" },
    { "type": "battery", "key": "󰁹 Battery" },
    { "type": "poweradapter", "key": "󰚥 Power" },
    { "type": "sound", "key": "󰕾 Sound" },
    { "type": "camera", "key": "󰄀 Camera" },
    { "type": "keyboard", "key": "󰌌 Keyboard" },
    { "type": "mouse", "key": "󰍽 Mouse" },
    { "type": "tpm", "key": "󰒃 TPM" },
    "break",
    { "type": "wifi", "key": "󰤨 Wi-Fi" },
    { "type": "localip", "key": "󰩟 Local IP" },
    { "type": "dns", "key": "󰇖 DNS" },
    { "type": "bluetooth", "key": "󰂯 Bluetooth" },
    { "type": "bluetoothradio", "key": "󰂯 BT Radio" },
    { "type": "player", "key": "󰎆 Player" },
    { "type": "media", "key": "󰝚 Media" },
    "break",
    {
      "type": "colors",
      "symbol": "circle"
    }
  ]
}
