local function argb(alpha, hex)
  return tonumber(alpha .. hex:sub(2), 16)
end

return {
  bg_alpha     = argb("e6", "{{bg}}"),
  surface      = argb("ff", "{{surface}}"),
  surface_high = argb("ff", "{{surfaceHigh}}"),
  text         = argb("ff", "{{onSurface}}"),
  text_bg      = argb("aa", "{{surface}}"),
  primary      = argb("ff", "{{primary}}"),
}
