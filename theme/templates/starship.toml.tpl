"$schema" = 'https://starship.rs/config-schema.json'

add_newline = true

format = '''
[┌──\(](bold {{secondary}})$username[@](bold {{secondary}})$hostname[\)-\[](bold {{secondary}})$directory[\]](bold {{secondary}}) $git_branch$git_status$package$python$nodejs$rust$golang$lua$c$java$php$ruby$fill$cmd_duration
[└─](bold {{secondary}})$character'''

[fill]
symbol = " "

[username]
show_always = true
style_user = "bold {{primary}}"
style_root = "bold {{error}}"
format = "[$user]($style)"

[hostname]
ssh_only = false
style = "bold {{primary}}"
format = "[$hostname]($style)"

[directory]
style = "bold {{onSurface}}"
truncation_length = 0
truncate_to_repo = false
read_only = " 󰌾"
format = "[󰉋 $path]($style)[$read_only]($read_only_style)"

[git_branch]
symbol = " "
style = "bold {{tertiary}}"
format = "[$symbol$branch]($style) "

[git_status]
style = "bold {{error}}"
conflicted = "󰞇 "
ahead = "⇡${count} "
behind = "⇣${count} "
diverged = "⇕⇡${ahead_count}⇣${behind_count} "
untracked = "󰎔 ${count} "
stashed = "󰏗 ${count} "
modified = "󰏫 ${count} "
staged = "󰐕 ${count} "
renamed = "󰑕 ${count} "
deleted = "󰆴 ${count} "
format = "([$all_status$ahead_behind]($style))"

[package]
symbol = "󰏗 "
style = "bold {{peach}}"
format = "[${symbol}Pkg $version]($style) "

[python]
symbol = " "
style = "bold {{warning}}"
format = "[${symbol}Python $version( \\($virtualenv\\))]($style) "

[nodejs]
symbol = " "
style = "bold {{green}}"
format = "[${symbol}Node $version]($style) "

[rust]
symbol = " "
style = "bold {{peach}}"
format = "[${symbol}Rust $version]($style) "

[golang]
symbol = " "
style = "bold {{tertiary}}"
format = "[${symbol}Go $version]($style) "

[lua]
symbol = " "
style = "bold {{primary}}"
format = "[${symbol}Lua $version]($style) "

[c]
symbol = " "
style = "bold {{primary}}"
format = "[${symbol}C $version]($style) "

[java]
symbol = " "
style = "bold {{error}}"
format = "[${symbol}Java $version]($style) "

[php]
symbol = " "
style = "bold {{secondary}}"
format = "[${symbol}PHP $version]($style) "

[ruby]
symbol = " "
style = "bold {{error}}"
format = "[${symbol}Ruby $version]($style) "

[cmd_duration]
min_time = 0
show_milliseconds = true
style = "dimmed {{outline}}"
format = "[󱎫 $duration]($style)"

[character]
success_symbol = '[\$](bold {{primary}}) '
error_symbol = '[\$](bold {{error}}) '
