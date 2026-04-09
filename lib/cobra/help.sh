#!/bin/bash
# cobra: help.sh
# Help and usage output generation

# Internal: print help for a command
cobra::_print_help() {
    local id="$1"
    local merged_id="${2:-}"

    local use="${_SEIRA_COBRA["cmd:${id}:use"]}"
    local short="${_SEIRA_COBRA["cmd:${id}:short"]}"
    local long="${_SEIRA_COBRA["cmd:${id}:long"]}"
    local children="${_SEIRA_COBRA["cmd:${id}:children"]}"

    if [[ -n "${long}" ]]; then
        echo "${long}"
    elif [[ -n "${short}" ]]; then
        echo "${short}"
    fi

    echo ""

    local cmd_path
    Command::command_path "${id}" cmd_path

    if [[ -n "${children}" ]]; then
        echo "Usage:"
        echo "  ${cmd_path} [command]"
    else
        echo "Usage:"
        echo "  ${cmd_path} [flags]"
    fi

    # Available commands
    if [[ -n "${children}" ]]; then
        echo ""
        echo "Available Commands:"
        local child_id
        for child_id in ${children}; do
            local child_name
            Command::name "${child_id}" child_name
            local child_short="${_SEIRA_COBRA["cmd:${child_id}:short"]}"
            printf "  %-15s %s\n" "${child_name}" "${child_short}"
        done
    fi

    # Local flags
    local lflags_var="${id}__flags"
    local lflags_id="${_SEIRA_OOP["varname:${lflags_var}"]}"
    local lflags="${_SEIRA_PFLAG["flags:${lflags_id}"]:-}"

    if [[ -n "${lflags}" ]]; then
        echo ""
        echo "Flags:"
        FlagSet::usages "${lflags_id}"
    fi

    # Persistent flags from self and ancestors
    local has_persistent=0
    local current="${id}"
    while [[ -n "${current}" ]]; do
        local pflags_var="${current}__pflags"
        local pflags_id="${_SEIRA_OOP["varname:${pflags_var}"]}"
        local pflags="${_SEIRA_PFLAG["flags:${pflags_id}"]:-}"
        if [[ -n "${pflags}" ]]; then
            has_persistent=1
            break
        fi
        current="${_SEIRA_COBRA["cmd:${current}:parent"]}"
    done

    if ((has_persistent)); then
        echo ""
        echo "Global Flags:"
        local current="${id}"
        while [[ -n "${current}" ]]; do
            local pflags_var="${current}__pflags"
            local pflags_id="${_SEIRA_OOP["varname:${pflags_var}"]}"
            local pflags="${_SEIRA_PFLAG["flags:${pflags_id}"]:-}"
            if [[ -n "${pflags}" ]]; then
                FlagSet::usages "${pflags_id}"
            fi
            current="${_SEIRA_COBRA["cmd:${current}:parent"]}"
        done
    fi

    if [[ -n "${children}" ]]; then
        echo ""
        echo "Use \"${cmd_path} [command] --help\" for more information about a command."
    fi
}

# Internal: print short usage for a command (on error)
cobra::_print_usage() {
    local id="$1"

    local cmd_path
    Command::command_path "${id}" cmd_path

    echo "Usage:"
    echo "  ${cmd_path} [flags]"
    echo ""
    echo "Use \"${cmd_path} --help\" for more information."
}

# Print help for a command (public API)
Command::help() {
    local self="$1"
    cobra::_print_help "${self}"
}
