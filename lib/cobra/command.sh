#!/bin/bash
# cobra: command.sh
# Command configuration, subcommand management, flag accessors

# Set a command property
# Usage: instance::set <field> <value>
Command::set() {
    local self="$1"; shift
    local field="$1"
    local value="$2"

    case "${field}" in
        use|short|long|run|run_e|aliases)
            _SEIRA_COBRA["cmd:${self}:${field}"]="${value}"
            ;;
        *)
            echo "Command::set: unknown field '${field}'" >&2
            return 1
            ;;
    esac
}

# Add subcommand(s) to this command
# Usage: instance::add_command <child_varname> [child_varname...]
Command::add_command() {
    local self="$1"; shift

    local child_varname
    for child_varname in "$@"; do
        local child_id="${_SEIRA_OOP["varname:${child_varname}"]:-}"
        if [[ -z "${child_id}" ]]; then
            echo "Command::add_command: '${child_varname}' not defined" >&2
            return 1
        fi

        _SEIRA_COBRA["cmd:${child_id}:parent"]="${self}"

        local current="${_SEIRA_COBRA["cmd:${self}:children"]}"
        _SEIRA_COBRA["cmd:${self}:children"]="${current:+${current} }${child_id}"
    done
}

# Get the local flagset varname for this command
# Usage: instance::flags [varname]
Command::flags() {
    local self="$1"
    if [[ $# -ge 2 ]]; then
        local -n _cobra_fref="$2"
        _cobra_fref="${self}__flags"
    else
        printf '%s' "${self}__flags"
    fi
}

# Get the persistent flagset varname for this command
# Usage: instance::persistent_flags [varname]
Command::persistent_flags() {
    local self="$1"
    if [[ $# -ge 2 ]]; then
        local -n _cobra_pfref="$2"
        _cobra_pfref="${self}__pflags"
    else
        printf '%s' "${self}__pflags"
    fi
}

# Get the command name (first word of use)
# Usage: instance::name [varname]
Command::name() {
    local self="$1"
    local _cobra_use="${_SEIRA_COBRA["cmd:${self}:use"]}"
    local _cobra_nm="${_cobra_use%% *}"

    if [[ $# -ge 2 ]]; then
        local -n _cobra_nref="$2"
        _cobra_nref="${_cobra_nm}"
    else
        printf '%s' "${_cobra_nm}"
    fi
}

# Get the full command path (e.g., "app sub1 sub2")
# Usage: instance::command_path [varname]
Command::command_path() {
    local self="$1"
    local _cobra_path
    Command::name "${self}" _cobra_path

    local _cobra_cur="${self}"
    while [[ -n "${_SEIRA_COBRA["cmd:${_cobra_cur}:parent"]}" ]]; do
        _cobra_cur="${_SEIRA_COBRA["cmd:${_cobra_cur}:parent"]}"
        local _cobra_pn
        Command::name "${_cobra_cur}" _cobra_pn
        _cobra_path="${_cobra_pn} ${_cobra_path}"
    done

    if [[ $# -ge 2 ]]; then
        local -n _cobra_pref="$2"
        _cobra_pref="${_cobra_path}"
    else
        printf '%s' "${_cobra_path}"
    fi
}

# Get the root command instance ID
# Usage: instance::root [varname]
Command::root() {
    local self="$1"
    local _cobra_cur="${self}"

    while [[ -n "${_SEIRA_COBRA["cmd:${_cobra_cur}:parent"]}" ]]; do
        _cobra_cur="${_SEIRA_COBRA["cmd:${_cobra_cur}:parent"]}"
    done

    if [[ $# -ge 2 ]]; then
        local -n _cobra_rref="$2"
        _cobra_rref="${_cobra_cur}"
    else
        printf '%s' "${_cobra_cur}"
    fi
}

# Check if command has subcommands
Command::has_subcommands() {
    local self="$1"
    [[ -n "${_SEIRA_COBRA["cmd:${self}:children"]}" ]]
}
