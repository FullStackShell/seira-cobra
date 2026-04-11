#!/bin/bash
# cobra: execute.sh
# Command execution, traversal, and flag merging

# Internal: find the target command by traversing args
# Sets _cobra_target (instance ID) and _cobra_remaining_args
cobra::_traverse() {
    local cmd_id="$1"; shift
    local -a args=("$@")

    _cobra_target="${cmd_id}"

    local -i i=0
    while ((i < ${#args[@]})); do
        local arg="${args[${i}]}"

        # Stop traversal at flags
        if [[ "${arg}" == -* ]]; then
            break
        fi

        # Check if arg matches a child command
        local children="${_SEIRA_COBRA["cmd:${_cobra_target}:children"]}"
        local found=0
        local child_id
        for child_id in ${children}; do
            local child_name="${_SEIRA_COBRA["cmd:${child_id}:use"]}"
            child_name="${child_name%% *}"
            local child_aliases="${_SEIRA_COBRA["cmd:${child_id}:aliases"]}"

            if [[ "${arg}" == "${child_name}" ]]; then
                _cobra_target="${child_id}"
                found=1
                break
            fi

            local alias
            for alias in ${child_aliases}; do
                if [[ "${arg}" == "${alias}" ]]; then
                    _cobra_target="${child_id}"
                    found=1
                    break
                fi
            done
            ((found)) && break
        done

        if ((found)); then
            ((i++)) || true
        else
            break
        fi
    done

    _cobra_remaining_args=("${args[@]:${i}}")
}

# Internal: merge all applicable flags for a command into a merged flagset
cobra::_merge_flags() {
    local cmd_id="$1"
    local merged_id="$2"

    # Collect ancestors (root first)
    local -a ancestors=()
    local current="${cmd_id}"
    while [[ -n "${current}" ]]; do
        ancestors=("${current}" "${ancestors[@]}")
        current="${_SEIRA_COBRA["cmd:${current}:parent"]}"
    done

    # Copy persistent flags from ancestors
    local anc
    for anc in "${ancestors[@]}"; do
        local pflags_var="${anc}__pflags"
        local pflags_id="${_SEIRA_OOP["varname:${pflags_var}"]}"
        local pflags="${_SEIRA_PFLAG["flags:${pflags_id}"]:-}"
        local f
        for f in ${pflags}; do
            if [[ -z "${_SEIRA_PFLAG["flag:${merged_id}:${f}:type"]+_}" ]]; then
                pflag::_define "${merged_id}" \
                    "${_SEIRA_PFLAG["flag:${pflags_id}:${f}:type"]}" \
                    "${f}" \
                    "${_SEIRA_PFLAG["flag:${pflags_id}:${f}:short"]}" \
                    "${_SEIRA_PFLAG["flag:${pflags_id}:${f}:default"]}" \
                    "${_SEIRA_PFLAG["flag:${pflags_id}:${f}:usage"]}"
                _SEIRA_PFLAG["flag:${merged_id}:${f}:origin"]="${pflags_id}"
            fi
        done
    done

    # Add local flags from target command
    local lflags_var="${cmd_id}__flags"
    local lflags_id="${_SEIRA_OOP["varname:${lflags_var}"]}"
    local lflags="${_SEIRA_PFLAG["flags:${lflags_id}"]:-}"
    local f
    for f in ${lflags}; do
        if [[ -z "${_SEIRA_PFLAG["flag:${merged_id}:${f}:type"]+_}" ]]; then
            pflag::_define "${merged_id}" \
                "${_SEIRA_PFLAG["flag:${lflags_id}:${f}:type"]}" \
                "${f}" \
                "${_SEIRA_PFLAG["flag:${lflags_id}:${f}:short"]}" \
                "${_SEIRA_PFLAG["flag:${lflags_id}:${f}:default"]}" \
                "${_SEIRA_PFLAG["flag:${lflags_id}:${f}:usage"]}"
            _SEIRA_PFLAG["flag:${merged_id}:${f}:origin"]="${lflags_id}"
        fi
    done
}

# Internal: write parsed values back to origin flagsets
cobra::_writeback() {
    local merged_id="$1"
    local flags="${_SEIRA_PFLAG["flags:${merged_id}"]:-}"

    local f
    for f in ${flags}; do
        if [[ "${_SEIRA_PFLAG["flag:${merged_id}:${f}:changed"]}" == "1" ]]; then
            local origin="${_SEIRA_PFLAG["flag:${merged_id}:${f}:origin"]}"
            _SEIRA_PFLAG["flag:${origin}:${f}:value"]="${_SEIRA_PFLAG["flag:${merged_id}:${f}:value"]}"
            _SEIRA_PFLAG["flag:${origin}:${f}:changed"]=1
        fi
    done
}

# Execute a command tree
# Usage: instance::execute [args...]
Command::execute() {
    local self="$1"; shift

    # Inject help flag on root persistent flags if not already defined
    local root_pflags_var="${self}__pflags"
    local root_pflags_id="${_SEIRA_OOP["varname:${root_pflags_var}"]}"
    if [[ -z "${_SEIRA_PFLAG["flag:${root_pflags_id}:help:type"]+_}" ]]; then
        pflag::_define "${root_pflags_id}" "bool" "help" "h" "false" "help for this command"
    fi

    # Traverse to find target command
    local _cobra_target
    local -a _cobra_remaining_args
    cobra::_traverse "${self}" "$@"

    local target="${_cobra_target}"

    # Merge flags and parse
    local merged_var="_cobra_merged_${self}"
    FlagSet::new "${merged_var}" "${_SEIRA_PFLAG_CONTINUE_ON_ERROR}"
    local merged_id="${_SEIRA_OOP["varname:${merged_var}"]}"
    cobra::_merge_flags "${target}" "${merged_id}"
    ${merged_var}::parse "${_cobra_remaining_args[@]}" 2>/dev/null
    local parse_rc=$?

    # Write values back to origin flagsets
    cobra::_writeback "${merged_id}"

    # Check for --help
    local help_val="false"
    ${merged_var}::get "help" help_val 2>/dev/null
    if [[ "${help_val}" == "true" ]]; then
        cobra::_print_help "${target}" "${merged_id}"
        return 0
    fi

    if ((parse_rc != 0)); then
        cobra::_print_usage "${target}" >&2
        return 1
    fi

    # Get remaining args after parsing
    local -a cmd_args
    ${merged_var}::args cmd_args

    # If no run function and has subcommands, show help
    local run_func="${_SEIRA_COBRA["cmd:${target}:run"]}"
    local run_e_func="${_SEIRA_COBRA["cmd:${target}:run_e"]}"

    if [[ -z "${run_func}" && -z "${run_e_func}" ]]; then
        cobra::_print_help "${target}" "${merged_id}"
        return 0
    fi

    # Execute: pass the command varname to the handler
    local target_varname="${_SEIRA_OOP["instance:${target}:__varname__"]}"

    if [[ -n "${run_e_func}" ]]; then
        "${run_e_func}" "${target_varname}" "${cmd_args[@]}"
        return $?
    elif [[ -n "${run_func}" ]]; then
        "${run_func}" "${target_varname}" "${cmd_args[@]}"
        return 0
    fi
}
