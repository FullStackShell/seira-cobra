#!/bin/bash
# pflag: accessor.sh
# FlagSet value access, lookup, and argument retrieval methods

# Get a flag value
# Usage: instance::get <name> [varname]
FlagSet::get() {
    local self="$1"; shift
    local _pflag_name="$1"

    if [[ -z "${_SEIRA_PFLAG["flag:${self}:${_pflag_name}:type"]+_}" ]]; then
        echo "FlagSet::get: unknown flag '${_pflag_name}'" >&2
        return 1
    fi

    if [[ $# -ge 2 ]]; then
        local -n _pflag_ref="$2"
        _pflag_ref="${_SEIRA_PFLAG["flag:${self}:${_pflag_name}:value"]}"
    else
        printf '%s' "${_SEIRA_PFLAG["flag:${self}:${_pflag_name}:value"]}"
    fi
}

# Get a string array flag's values
# Usage: instance::get_string_array <name> <array_varname>
FlagSet::get_string_array() {
    local self="$1"; shift
    local _pflag_name="$1"
    local -n _pflag_arr="$2"
    _pflag_arr=()

    local _pflag_count="${_SEIRA_PFLAG["flag:${self}:${_pflag_name}:array_count"]:-0}"
    local -i _pflag_j
    for ((_pflag_j=0; _pflag_j<_pflag_count; _pflag_j++)); do
        _pflag_arr+=("${_SEIRA_PFLAG["flag:${self}:${_pflag_name}:elem:${_pflag_j}"]}")
    done
}

# Set a flag value programmatically
# Usage: instance::set <name> <value>
FlagSet::set() {
    local self="$1"; shift
    local _pflag_name="$1"
    local _pflag_value="$2"

    if [[ -z "${_SEIRA_PFLAG["flag:${self}:${_pflag_name}:type"]+_}" ]]; then
        echo "FlagSet::set: unknown flag '${_pflag_name}'" >&2
        return 1
    fi

    pflag::_set_value "${self}" "${_pflag_name}" "${_pflag_value}"
}

# Lookup a flag by name, returns 0 if exists
FlagSet::lookup() {
    local self="$1"; shift
    [[ -n "${_SEIRA_PFLAG["flag:${self}:$1:type"]+_}" ]]
}

# Check if a flag was explicitly set during parsing
FlagSet::changed() {
    local self="$1"; shift
    [[ "${_SEIRA_PFLAG["flag:${self}:$1:changed"]}" == "1" ]]
}

# Check if flagset has been parsed
FlagSet::parsed() {
    local self="$1"
    [[ "${_SEIRA_PFLAG["parsed:${self}"]}" == "1" ]]
}

# Get remaining (non-flag) arguments as an array
# Usage: instance::args <array_varname>
FlagSet::args() {
    local self="$1"; shift
    local -n _pflag_args="$1"
    _pflag_args=()

    local _pflag_count="${_SEIRA_PFLAG["args_count:${self}"]:-0}"
    local -i _pflag_j
    for ((_pflag_j=0; _pflag_j<_pflag_count; _pflag_j++)); do
        _pflag_args+=("${_SEIRA_PFLAG["arg:${self}:${_pflag_j}"]}")
    done
}

# Get a specific positional argument
# Usage: instance::arg <index> [varname]
FlagSet::arg() {
    local self="$1"; shift
    local _pflag_idx="$1"

    local _pflag_count="${_SEIRA_PFLAG["args_count:${self}"]:-0}"
    if ((_pflag_idx >= _pflag_count)); then
        return 1
    fi

    if [[ $# -ge 2 ]]; then
        local -n _pflag_aref="$2"
        _pflag_aref="${_SEIRA_PFLAG["arg:${self}:${_pflag_idx}"]}"
    else
        printf '%s' "${_SEIRA_PFLAG["arg:${self}:${_pflag_idx}"]}"
    fi
}

# Get the number of positional arguments
# Usage: instance::narg [varname]
FlagSet::narg() {
    local self="$1"; shift
    local _pflag_count="${_SEIRA_PFLAG["args_count:${self}"]:-0}"

    if [[ $# -ge 1 ]]; then
        local -n _pflag_nref="$1"
        _pflag_nref="${_pflag_count}"
    else
        printf '%s' "${_pflag_count}"
    fi
}
