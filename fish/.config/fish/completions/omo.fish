# omo = opencode in tmux (see functions/omo.fish).
# Completions wrap opencode: TUI flags and the dynamic --session IDs come from
# completions/opencode.fish (official generated script + custom block).
complete -c omo -w opencode

# Project directories of live opencode tmux sessions as directory-arg
# candidates: `omo <TAB>` suggests where a TUI is already running.
function __omo_running_projects
    for s in (tmux list-sessions -F '#{session_name}' 2>/dev/null | string match -r '^opencode')
        set -l p (tmux display-message -p -t $s '#{pane_current_path}' 2>/dev/null)
        and echo "$p\t$s"
    end | sort -u
end

# Suppress while typing a flag value (--server/--session/--prompt);
# --session gets its own candidates from the opencode wrap above.
complete -c omo -n 'not __fish_prev_arg_in --server --session -s --prompt' \
    -a '(__omo_running_projects)' -d 'directory of a live opencode session'
