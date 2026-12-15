function omo --description "Start opencode in tmux so omo-slim can open subagent panes"
    # v2: the shared background service is reachable by default, so no --port
    # listener and no env injection are needed. Background delegation is native,
    # and omo-slim's pane viewers (opencode mini) rediscover the shared service.
    #
    # v2.3: argv passthrough (`omo --standalone`, `omo --session <id>`, `omo <dir>`).
    # The tmux session is keyed by the directory opencode works in: the first
    # positional argument that is an existing directory, else the invocation cwd.
    # Flags and flag values are never directories, so test -d alone filters them.
    # -A attaches only to the session for that directory; any other directory
    # spawns its own session and the previous one keeps running detached.
    set -l dir $PWD
    for arg in $argv
        if test -d $arg
            set dir (realpath $arg)
            break
        end
    end
    set -l name opencode-(string replace -ra '[^a-zA-Z0-9_-]' '_' (basename $dir))
    if set -q TMUX
        # Inside tmux: open a window instead of a nested session.
        tmux new-window -n opencode -c $dir opencode $argv
    else
        # -A attaches when a session for this directory already exists;
        # -c pins newly created sessions to it.
        tmux new-session -A -s $name -c $dir opencode $argv
    end
end
