# Omarchy renders this template into the active theme directory as starship.toml
# on every `omarchy theme set`; ~/.config/starship.toml points at that file.
# The palette below maps the colour names this config's styles use to the
# theme's Omarchy roles (colors.toml tokens).

"$schema" = 'https://starship.rs/config-schema.json'

format = """
[](fg:surface0)\
$os\
$username\
$hostname\
$directory\
$git_branch\
$git_status\
$cmd_duration\
[](fg:surface0)\
$line_break\
$character"""

palette = 'omarchy'

[os]
disabled = false
style = "bg:surface0 fg:teal"
format = "[ $symbol]($style)"

[os.symbols]
Windows = " "
Ubuntu = "󰕈 "
SUSE = " "
Raspbian = "󰐿 "
Mint = "󰣭 "
Macos = "󰀵 "
Manjaro = " "
Linux = "󰌽 "
Gentoo = "󰣨 "
Fedora = "󰣛 "
Alpine = " "
Amazon = " "
Android = " "
AOSC = " "
Arch = "󰣇 "
Artix = "󰣇 "
CachyOS = " "
CentOS = " "
Debian = "󰣚 "
Redhat = "󱄛 "
RedHatEnterprise = "󱄛 "
Void = " "

[username]
show_always = true
style_user = "bold bg:surface0 fg:teal"
style_root = "bold bg:surface0 fg:teal"
format = '[$user ]($style)'

[hostname]
ssh_only = false
ssh_symbol = "\ueb01 "
format = "[[](fg:subtext0 bg:surface0) $ssh_symbol$hostname ]($style)"
style = "bold bg:surface0 fg:lavender"

[directory]
style = "bold bg:surface0 fg:blue"
format = "[[](fg:subtext0 bg:surface0)  $path ]($style)"
truncation_length = 3
truncation_symbol = "…/"

[directory.substitutions]
"Documents" = "󰈙 "
"Downloads" = " "
"Music" = "󰝚 "
"Pictures" = " "
"Developer" = "󰲋 "

[git_branch]
symbol = ""
style = "bg:surface0"
format = '[[[](fg:subtext0 bg:surface0) $symbol $branch ](bold fg:green bg:surface0)]($style)'

[git_status]
style = "bg:surface0"
format = '[[($all_status$ahead_behind )](bold fg:green bg:surface0)]($style)'

[nodejs]
symbol = ""
style = "bg:saphire"
format = '[[ $symbol( $version) ](fg:crust bg:saphire)]($style)'

[bun]
symbol = ""
style = "bg:saphire"
format = '[[ $symbol( $version) ](fg:crust bg:saphire)]($style)'

[c]
symbol = " "
style = "bg:saphire"
format = '[[ $symbol( $version) ](fg:crust bg:saphire)]($style)'

[rust]
symbol = ""
style = "bg:saphire"
format = '[[ $symbol( $version) ](fg:crust bg:saphire)]($style)'

[golang]
symbol = ""
style = "bg:saphire"
format = '[[ $symbol( $version) ](fg:crust bg:saphire)]($style)'

[php]
symbol = ""
style = "bg:saphire"
format = '[[ $symbol( $version) ](fg:crust bg:saphire)]($style)'

[java]
symbol = " "
style = "bg:saphire"
format = '[[ $symbol( $version) ](fg:crust bg:saphire)]($style)'

[jj_bookmark]
symbol = ""
style = "bg:yellow"
format = '[[ $symbol $bookmark(@$remote)$diverged( \\(+$overflow_count others\\)) ](fg:crust bg:yellow)]($style)'

[jj_status]
style = "bg:yellow"
format = '[[($all )](fg:crust bg:yellow)]($style)'

[kotlin]
symbol = ""
style = "bg:saphire"
format = '[[ $symbol( $version) ](fg:crust bg:saphire)]($style)'

[haskell]
symbol = ""
style = "bg:saphire"
format = '[[ $symbol( $version) ](fg:crust bg:saphire)]($style)'

[python]
symbol = ""
style = "bg:saphire"
format = '[[ $symbol( $version)(\(#$virtualenv\)) ](fg:crust bg:saphire)]($style)'

[docker_context]
symbol = ""
style = "bg:sapphire"
format = '[[ $symbol( $context) ](fg:crust bg:sapphire)]($style)'

[time]
disabled = false
time_format = "%R"
style = "bg:surface0"
format = '[[  $time ](fg:crust bg:surface0)]($style)'

# [line_break]
# disabled = true

[character]
disabled = false
success_symbol = '[\$](bold fg:green)'
error_symbol = '[\$](bold fg:red)'
vimcmd_symbol = '[❮](bold fg:green)'
vimcmd_replace_one_symbol = '[❮](bold fg:lavender)'
vimcmd_replace_symbol = '[❮](bold fg:lavender)'
vimcmd_visual_symbol = '[❮](bold fg:yellow)'

[cmd_duration]
min_time = 1
show_milliseconds = true
format = "[[](fg:subtext0 bg:surface0)  $duration ]($style)"
style = "bold mauve bg:surface0"
disabled = false
show_notifications = true
min_time_to_notify = 45000

[palettes.omarchy]
surface0 = "{{ lighter_background }}"
crust = "{{ darker_background }}"
teal = "{{ cyan }}"
subtext0 = "{{ dark_foreground }}"
lavender = "{{ bright_foreground }}"
blue = "{{ blue }}"
green = "{{ green }}"
yellow = "{{ yellow }}"
red = "{{ red }}"
sapphire = "{{ accent }}"
# `saphire` is a typo some module styles in the shared config use; keep it
# mapped so those segments still pick up a colour under Omarchy.
saphire = "{{ accent }}"
