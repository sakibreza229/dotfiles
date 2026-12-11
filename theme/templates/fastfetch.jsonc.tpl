{
  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/master/doc/json_schema.json",
  "logo": {
    "type": "auto",
    "padding": {
      "top": 2,
      "left": 2,
      "right": 4
    },
    "color": {
      "1": "{{primary}}",
      "2": "{{secondary}}"
    }
  },
  "display": {
    "separator": "  ",
    "color": {
      "output": "{{onSurface}}",
      "title": "{{onSurface}}",
      "separator": "{{outline}}"
    },
    "bar": {
      "border": {
        "left": "[ ",
        "right": " ]"
      },
      "char": {
        "elapsed": "=",
        "total": "-"
      },
      "color": {
        "border": "{{onSurfaceVar}}",
        "total": "{{outline}}"
      },
      "width": 15
    },
    "percent": {
      "type": 2,
      "color": {
        "green": "{{green}}",
        "yellow": "{{warning}}",
        "red": "{{error}}"
      }
    }
  },
  "modules": [
    {
      "type": "title",
      "format": "               {#{{onSurface}}}{user-name}@{host-name}"
    },
    "break",
    {
      "type": "os",
      "key": "{#{{outline}}}╭─ {#{{error}}}󰣇 os      "
    },
    {
      "type": "kernel",
      "key": "{#{{outline}}}├─ {#{{warning}}} kernel  "
    },
    {
      "type": "bootmgr",
      "key": "{#{{outline}}}├─ {#{{green}}}▷ boot    "
    },
    {
      "type": "packages",
      "key": "{#{{outline}}}├─ {#{{primary}}}󰏗 packages"
    },
    {
      "type": "uptime",
      "key": "{#{{outline}}}╰─ {#{{secondary}}}󰅐 uptime  "
    },
    "break",
    {
      "type": "lm",
      "key": "{#{{outline}}}╭─ {#{{error}}}󰧨 lm      "
    },
    {
      "type": "wm",
      "key": "{#{{outline}}}├─ {#{{green}}} wm      "
    },
    {
      "type": "de",
      "key": "{#{{outline}}}├─ {#{{tertiary}}}󰍹 de      "
    },
    {
      "type": "shell",
      "key": "{#{{outline}}}├─ {#{{warning}}}󰆍 shell   "
    },
    {
      "type": "terminal",
      "key": "{#{{outline}}}╰─ {#{{primary}}} term    "
    },
    "break",
    {
      "type": "host",
      "key": "{#{{outline}}}╭─ {#{{green}}}󰌢 host    "
    },
    {
      "type": "chassis",
      "key": "{#{{outline}}}├─ {#{{tertiary}}}󰟀 chassis "
    },
    {
      "type": "cpu",
      "key": "{#{{outline}}}├─ {#{{secondary}}}󰻠 cpu     "
    },
    {
      "type": "memory",
      "key": "{#{{outline}}}├─ {#{{tertiary}}}󰍛 memory  ",
      "format": "{percentage-bar} {used} / {total}"
    },
    {
      "type": "swap",
      "key": "{#{{outline}}}├─ {#{{peach}}}󰾴 swap    ",
      "format": "{percentage-bar} {used} / {total}"
    },
    {
      "type": "disk",
      "folders": "/",
      "key": "{#{{outline}}}├─ {#{{error}}}󰆓 disk    ",
      "format": "{size-percentage-bar} {size-used} / {size-total} - {filesystem}"
    },
    {
      "type": "disk",
      "folders": "/",
      "key": "{#{{outline}}}╰─ {#{{green}}}󰅐 age     ",
      "format": "{days} days"
    },
    "break",
    {
      "type": "wifi",
      "key": "{#{{outline}}}╭─ {#{{tertiary}}}󰤨 wifi    ",
      "format": "{signal-quality-bar} {signal-quality}"
    },
    {
      "type": "localip",
      "key": "{#{{outline}}}╰─ {#{{secondary}}}󰩟 ip      ",
      "showIpv4": true,
      "showIpv6": false,
      "defaultRouteOnly": true,
      "format": "{ipv4}"
    },
    "break",
    {
      "type": "colors",
      "symbol": "circle",
      "paddingLeft": 13
    }
  ]
}
