# Monokai Pro colors for fish, fzf, bat and ls, the palette of sway, waybar,
# rofi and Alacritty (.dpopchev/README.md, Palette). Global and tracked here, so the theme lives
# in the repository and not in fish_variables or the untracked themes/ folder;
# a value set here carries no --theme marker, so fish never swaps it.
status is-interactive; or exit

set -g fish_color_normal fcfcfa
set -g fish_color_command a9dc76
set -g fish_color_keyword ff6188
set -g fish_color_quote ffd866
set -g fish_color_redirection ab9df2
set -g fish_color_end fc9867
set -g fish_color_error ff6188
set -g fish_color_param fcfcfa
set -g fish_color_option 78dce8
set -g fish_color_operator 78dce8
set -g fish_color_escape ab9df2
set -g fish_color_comment 727072
set -g fish_color_autosuggestion 727072
set -g fish_color_valid_path --underline
set -g fish_color_selection fcfcfa --background=5b595c
set -g fish_color_search_match --background=5b595c
set -g fish_color_history_current --bold
set -g fish_color_cancel ff6188
set -g fish_color_status ff6188
set -g fish_color_cwd 78dce8
set -g fish_color_cwd_root ff6188
set -g fish_color_user a9dc76
set -g fish_color_host a9dc76
set -g fish_color_host_remote ffd866

set -g fish_pager_color_progress 939293
set -g fish_pager_color_prefix a9dc76 --bold
set -g fish_pager_color_completion fcfcfa
set -g fish_pager_color_description 939293
set -g fish_pager_color_selected_background --background=403e41

# fzf (colours only, so the layout options of the scripts stay theirs), bat and ls.
set -gx FZF_DEFAULT_OPTS "--color=bg:#2d2a2e,gutter:#2d2a2e,bg+:#403e41,fg:#fcfcfa,fg+:#fcfcfa,hl:#a9dc76,hl+:#a9dc76,info:#939293,border:#727072,prompt:#78dce8,pointer:#ff6188,marker:#ffd866,spinner:#ab9df2,header:#939293"
set -gx BAT_THEME "Monokai Extended"

# LS_COLORS as a literal, 24-bit: cyan 78dce8, purple ab9df2, green a9dc76,
# red ff6188, orange fc9867, yellow ffd866.
set -l cyan 38\;2\;120\;220\;232
set -l purple 38\;2\;171\;157\;242
set -l green 38\;2\;169\;220\;118
set -l red 38\;2\;255\;97\;136
set -l orange 38\;2\;252\;152\;103
set -l yellow 38\;2\;255\;216\;102
set -l ls "di=1;$cyan:ln=$purple:ex=$green:or=$red:mi=$red"
for ext in tar gz tgz bz2 xz zst zip 7z rar
    set ls "$ls:*.$ext=$orange"
end
for ext in png jpg jpeg gif webp svg bmp mp3 flac ogg wav mp4 mkv webm mov
    set ls "$ls:*.$ext=$yellow"
end
set -gx LS_COLORS $ls
