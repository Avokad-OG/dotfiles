-- Omarchy renders this template into the active theme directory as
-- avokad-nvim.lua on every `omarchy theme set`. avokad.utils.omarchy reads the
-- table, applies `palette` with mini.base16 and follows live theme switches.
-- `mode` and the tokens below are Omarchy's resolved colors.toml values.
return {
  mode = "{{ mode }}",
  palette = {
    base00 = "{{ background }}", -- default background
    base01 = "{{ lighter_background }}", -- highlighted lines, status bars
    base02 = "{{ selection }}", -- selection background
    base03 = "{{ muted }}", -- comments, line numbers
    base04 = "{{ dark_foreground }}", -- secondary text
    base05 = "{{ foreground }}", -- default foreground
    base06 = "{{ light_foreground }}",
    base07 = "{{ bright_foreground }}",
    base08 = "{{ red }}",
    base09 = "{{ orange }}",
    base0A = "{{ yellow }}",
    base0B = "{{ green }}",
    base0C = "{{ cyan }}",
    base0D = "{{ blue }}",
    base0E = "{{ magenta }}",
    base0F = "{{ brown }}",
  },
}
