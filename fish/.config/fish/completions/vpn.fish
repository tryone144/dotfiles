# Completions for the vpn function. Reuses __vpn_get_configs and
# __vpn_unit_name from ~/.config/fish/functions/vpn.fish.

# Make the helper functions available even if fish has not loaded the
# function file of the command being completed yet.
set -l vpn_fn_file (status dirname)/../functions/vpn.fish
if test -f $vpn_fn_file
    source $vpn_fn_file
end

# Prints connections the way the vpn command accepts them: bare NAME when
# unambiguous, 'ovpn:NAME' / 'wg:NAME' when the name exists as both an
# openvpn and a wireguard config. Optional argument: 'active' or 'inactive'
# to filter by the unit's current ActiveState.
function __fish_vpn_complete_conns
    set -l filter $argv[1]
    set -l all (__vpn_get_configs)
    for conn in $all
        set -l parts (string split -- ':' $conn)
        set -l unit (__vpn_unit_name $parts[1] $parts[2])
        if test -n "$filter"
            systemctl is-active $unit >/dev/null 2>&1
            set -l rc $status
            if test $filter = active
                test $rc -eq 0; or continue
            else
                test $rc -ne 0; or continue
            end
        end
        set -l display $parts[2]
        if test (count (string match --all -- "*:$parts[2]" $all)) -gt 1
            switch $parts[1]
                case openvpn
                    set display "ovpn:$parts[2]"
                case wireguard
                    set display "wg:$parts[2]"
            end
        end
        echo $display
    end
end

set -l vpn_commands help list start stop restart reload status logs

# basic commands
complete -f -c vpn -n "not __fish_seen_subcommand_from $vpn_commands" -a help -d 'print help about subcommands'
complete -f -c vpn -n "not __fish_seen_subcommand_from $vpn_commands" -a list -d 'list available connections'
complete -f -c vpn -n "not __fish_seen_subcommand_from $vpn_commands" -a start -d 'start connection service'
complete -f -c vpn -n "not __fish_seen_subcommand_from $vpn_commands" -a stop -d 'stop connection service'
complete -f -c vpn -n "not __fish_seen_subcommand_from $vpn_commands" -a restart -d 'restart connection service'
complete -f -c vpn -n "not __fish_seen_subcommand_from $vpn_commands" -a reload -d 're-sync wireguard connection without dropping it'
complete -f -c vpn -n "not __fish_seen_subcommand_from $vpn_commands" -a status -d 'show connection service status'
complete -f -c vpn -n "not __fish_seen_subcommand_from $vpn_commands" -a logs -d 'show recent logs of connection service'

# all connections for restart, reload, status, logs
complete -f -c vpn -n "__fish_seen_subcommand_from restart reload status logs; and not __fish_seen_subcommand_from (__fish_vpn_complete_conns)" -a "(__fish_vpn_complete_conns)"

# only stopped or failed connections for start
complete -f -c vpn -n "__fish_seen_subcommand_from start; and not __fish_seen_subcommand_from (__fish_vpn_complete_conns)" -a "(__fish_vpn_complete_conns inactive)"

# only running connections for stop
complete -f -c vpn -n "__fish_seen_subcommand_from stop; and not __fish_seen_subcommand_from (__fish_vpn_complete_conns)" -a "(__fish_vpn_complete_conns active)"

# no further completions after done
complete -f -c vpn -n "__fish_seen_subcommand_from help list"
complete -f -c vpn -n "__fish_seen_subcommand_from start stop restart reload status logs; and __fish_seen_subcommand_from (__fish_vpn_complete_conns)"
