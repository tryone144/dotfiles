function __vpn_get_configs
    # Config directories; overridable for testing.
    set -l openvpn_dir /etc/openvpn/client
    set -l wg_dir /etc/wireguard
    set -q VPN_OPENVPN_DIR; and set openvpn_dir $VPN_OPENVPN_DIR
    set -q VPN_WIREGUARD_DIR; and set wg_dir $VPN_WIREGUARD_DIR

    set -l conns
    for cfg in $openvpn_dir/*.conf
        if test -e $cfg
            set -a conns "openvpn:"(basename $cfg .conf)
        end
    end
    # /etc/wireguard is typically root-only (configs contain private keys);
    # if it is not listable the glob stays unexpanded and test -e skips it.
    for cfg in $wg_dir/*.conf
        if test -e $cfg
            set -a conns "wireguard:"(basename $cfg .conf)
        end
    end

    if test (count $conns) -gt 0
        printf '%s\n' $conns
    end
end

function __vpn_state_icon
    switch $argv[1]
        case inactive
            echo (set_color white)"*"(set_color normal)
        case failed
            echo (set_color magenta)"✘"(set_color normal)
        case active
            echo (set_color green)"✔"(set_color normal)
        case '*'
            echo (set_color yellow)"?"(set_color normal)
    end
end

function __vpn_unit_name
    switch $argv[1]
        case openvpn
            echo openvpn-client@$argv[2].service
        case wireguard
            echo wg-quick@$argv[2].service
    end
end

function __vpn_print_conn
    set -l parts (string split -- ':' $argv[1])
    # ActiveState + StatusText in one call; StatusText is the
    # "Status: ..." line shown by `systemctl status` (set via
    # sd_notify). Only openvpn-client provides it; wg-quick is a
    # oneshot unit without sd_notify.
    set -l props (systemctl show (__vpn_unit_name $parts[1] $parts[2]) --property=ActiveState --property=StatusText --value)
    set -l state (__vpn_state_icon $props[1])

    set -l line "  "(set_color blue)"[$state"(set_color blue)"]"(set_color normal)" $parts[2]"
    if test -n "$props[2]"
        set -a line " "(set_color yellow)"$props[2]"(set_color normal)
    end
    echo $line
end

# Resolves a user-supplied connection name to "type:name".
# Accepts bare NAME (must be unambiguous) or typed NAME as 'ovpn:NAME' /
# 'openvpn:NAME' / 'wg:NAME' / 'wireguard:NAME'.
function __vpn_resolve
    set -l query $argv[1]
    set -l explicit_type
    set -l conns (__vpn_get_configs)

    if string match -q -- '*:*' $query
        set -l parts (string split -- ':' $query)
        switch $parts[1]
            case ovpn openvpn
                set explicit_type openvpn
            case wg wireguard
                set explicit_type wireguard
            case '*'
                echo (set_color red)"Error:"(set_color normal)" unknown connection type '$parts[1]' (use 'ovpn' or 'wg')" >&2
                return 1
        end
        set query $parts[2]
    end

    for conn in $conns
        set -l conn_type (string split -- ':' $conn)[1]
        set -l conn_name (string split -- ':' $conn)[2]
        if test "$conn_type" = "$explicit_type" -a "$conn_name" = "$query"
            echo $conn
            return 0
        end
    end

    if test -n "$explicit_type"
        echo (set_color red)"Error:"(set_color normal)" invalid connection configuration '$argv[1]'" >&2
        echo "see 'vpn list' to show available connections" >&2
        return 1
    end

    set -l matches
    for conn in $conns
        set -l conn_name (string split -- ':' $conn)[2]
        test "$conn_name" = "$query"; and set -a matches $conn
    end

    switch (count $matches)
        case 1
            echo $matches[1]
            return 0
        case 0
            echo (set_color red)"Error:"(set_color normal)" invalid connection configuration '$query'" >&2
            echo "see 'vpn list' to show available connections" >&2
            return 1
        case '*'
            echo (set_color red)"Error:"(set_color normal)" connection '$query' is ambiguous:" >&2
            for m in $matches
                echo "       $m" >&2
            end
            echo "       disambiguate with 'ovpn:$query' or 'wg:$query'" >&2
            return 1
    end
end

function __vpn_print_usage
    set -l func $argv[1]
    echo "usage: $func ACTION [CONN]"
end

function __vpn_print_help
    echo "Manage VPN connections via systemd template units:"
    echo "  openvpn:    openvpn-client@.service, configs in /etc/openvpn/client/*.conf"
    echo "  wireguard:  wg-quick@.service,   configs in /etc/wireguard/*.conf"
    echo ""
    echo "possible values for ACTION:"
    echo "  help            show this help message"
    echo "  list            list all configured connections"
    echo "  start CONN      start service for connection CONN"
    echo "  stop CONN       stop service for connection CONN"
    echo "  restart CONN    restart service for connection CONN"
    echo "  reload CONN     re-sync a wireguard connection without dropping the tunnel"
    echo "  status CONN     show status of service for connection CONN"
    echo "  logs CONN       show recent logs for connection CONN"
    echo ""
    echo "CONN is the config file name without '.conf'. If a name exists as both"
    echo "an openvpn and a wireguard config, disambiguate with 'ovpn:NAME' or"
    echo "'wg:NAME'."
end

function vpn -d "manage openvpn and wireguard connections via systemd"
    if test (count $argv) -lt 1
        __vpn_print_usage (status function) >&2
        echo "see '"(status function)" help' for more info" >&2
        return 1
    end

    if test (count $argv) -gt 2
        echo (set_color red)"Error:"(set_color normal)" Too many parameters" >&2
        __vpn_print_usage (status function) >&2
        echo "see '"(status function)" help' for more info" >&2
        return 1
    end

    set -l cmd $argv[1]
    switch $cmd
        case help
            __vpn_print_usage (status function)
            echo ""
            __vpn_print_help
            return 0
        case list
            set -l conns (__vpn_get_configs)
            if test (count $conns) -eq 0
                echo "No connections configured."
                return 0
            end
            echo "Configured connections:"
            for type in openvpn wireguard
                set -l typed (string match -- "$type:*" $conns)
                if test (count $typed) -gt 0
                    echo (set_color --dim)"$type:"(set_color normal)
                    for conn in $typed
                        __vpn_print_conn $conn
                    end
                end
            end
            return 0
        case start
        case stop
        case restart
        case reload
        case status
        case logs
        case '*'
            echo "Unknown command: $cmd" >&2
            echo "see '"(status function)" help' for more info" >&2
            return 1
    end

    if test -z "$argv[2]"
        echo (set_color red)"Error:"(set_color normal)" Missing parameter CONN"
        echo "see '"(status function)" help' for more info" >&2
        return 1
    end

    # stdout is consumed via read; errors from __vpn_resolve go to stderr
    # and make `read` fail, which surfaces the exit status here.
    __vpn_resolve $argv[2] | read -l resolved
    if test $status -ne 0
        return 1
    end
    set -l type (string split -- ':' $resolved)[1]
    set -l cfg (string split -- ':' $resolved)[2]
    set -l unit (__vpn_unit_name $type $cfg)

    function __vpn_perform_action
        set -l action $argv[1]
        set -l unit $argv[2]
        set -l cfg $argv[3]

        systemctl $action $unit
        set -l success $status

        if test $success -ne 0
            echo (set_color red)"Error:"(set_color normal)" Could not $action VPN service for connection '$cfg'." >&2
            echo "       See 'vpn status $cfg' for possible reasons" >&2
            return $success
        end
    end

    switch $cmd
        case start
            echo "Starting VPN connection $cfg..."
            __vpn_perform_action start $unit $cfg || return $status
        case stop
            echo "Stopping VPN connection $cfg..."
            __vpn_perform_action stop $unit $cfg || return $status
        case restart
            echo "Restarting VPN connection $cfg..."
            __vpn_perform_action restart $unit $cfg || return $status
        case reload
            if test $type != wireguard
                echo (set_color red)"Error:"(set_color normal)" reload is only supported for wireguard connections" >&2
                echo "       (openvpn has no equivalent; use 'vpn restart $cfg')" >&2
                return 1
            end
            echo "Reloading VPN connection $cfg..."
            __vpn_perform_action reload $unit $cfg || return $status
        case status
            systemctl status $unit
            return $status
        case logs
            journalctl -eb --unit $unit
            return $status
    end

    echo "Done"
end
