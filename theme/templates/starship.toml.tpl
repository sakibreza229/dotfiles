"$schema" = 'https://starship.rs/config-schema.json'

add_newline = true

format = '''
[┌──\(](bold {{secondary}})$username[@](bold {{secondary}})$hostname[\)-\[](bold {{secondary}})$directory[\]](bold {{secondary}}) $git_branch$git_status$fill$cmd_duration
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

[cmd_duration]
min_time = 0
show_milliseconds = true
style = "dimmed {{outline}}"
format = "[$duration]($style)"

[character]
success_symbol = '[\$](bold {{primary}}) '
error_symbol = '[\$](bold {{error}}) '
