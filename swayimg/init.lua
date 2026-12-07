-- Swayimg configuration synced with dotfiles theme engine
local ok, theme = pcall(dofile, os.getenv("HOME") .. "/.config/swayimg/colors.lua")
if not ok or type(theme) ~= "table" then
  theme = {
    bg_alpha     = 0xe6100c18,
    surface      = 0xff171224,
    surface_high = 0xff241c38,
    text         = 0xfff2ebff,
    text_bg      = 0xaa171224,
    primary      = 0xffc084fc,
  }
end

-- Browse adjacent images when opening a single file from Nemo / Yazi
swayimg.imagelist.adjacent = true

-- Text overlay
swayimg.text.font = "JetBrainsMono Nerd Font"
swayimg.text.size = 14
swayimg.text.color = theme.text
swayimg.text.background = theme.text_bg

-- Viewer colors
swayimg.viewer.set_window_background(theme.bg_alpha)
swayimg.viewer.set_image_chessboard(20, theme.surface, theme.surface_high)

-- Gallery colors
swayimg.gallery.window_color = theme.bg_alpha
swayimg.gallery.border_size = 3
swayimg.gallery.border_color = theme.primary
swayimg.gallery.selected_color = theme.surface_high
swayimg.gallery.unselected_color = theme.surface

-- Navigation keybindings (viewer & slideshow)
for _, mode in ipairs({ swayimg.viewer, swayimg.slideshow }) do
  mode.on_key({ "Right", "n" }, function()
    mode.open("next")
  end)
  mode.on_key({ "Left", "p" }, function()
    mode.open("prev")
  end)
end
