function fish_prompt
    # Transient redraw of a past prompt: only the symbol and a space.
    if contains -- --final-rendering $argv
        fish_is_root_user; and echo -n '# '; or echo -n '$ '
        return
    end

    # --- Job Control ---
    # running (&) and stopped (Ctrl-Z) job counts; empty when no jobs.
    # See functions/__job_prompt.fish.
    set -l job_str (__job_prompt)

    # --- Python virtualenv ---
    # Rendered here; fish's built-in venv prompt is disabled via
    # VIRTUAL_ENV_DISABLE_PROMPT in config.fish so it does not double up.
    set -l venv_str ""
    if set -q VIRTUAL_ENV
        # Generic folder names (.venv/venv, as uv creates) are uninformative, so
        # fall back to the project directory that contains them.
        set -l venv_name (basename $VIRTUAL_ENV)
        if contains -- $venv_name .venv venv
            set venv_name (basename (dirname $VIRTUAL_ENV))
        end
        set venv_str (set_color brblack)"($venv_name) "(set_color normal)
    end

    # --- Gentoo Style User & Host ---
    set -l color_host (set_color --bold green)
    set -l prompt_sym '$'
    if fish_is_root_user
        set color_host (set_color --bold red)
        set prompt_sym '#'
    end

    # --- Directory ---
    set -l color_cwd (set_color --bold blue)
    # Parents squashed to 1 char; last component shown in full.
    set -g fish_prompt_pwd_dir_length 1
    set -l cwd (prompt_pwd)

    # --- Assemble and Print ---
    echo -n -s $venv_str $job_str $color_host $USER @ (prompt_hostname) " " $color_cwd $cwd (set_color normal) " $prompt_sym "
end
