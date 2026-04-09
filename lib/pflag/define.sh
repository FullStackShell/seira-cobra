#!/bin/bash
# pflag: define.sh
# Flag definition methods on FlagSet

# Internal: define a flag of any type
# Usage: pflag::_define <flagset_id> <type> <name> <shorthand> <default> <usage>
pflag::_define() {
    local fs="$1"
    local type="$2"
    local name="$3"
    local short="$4"
    local default="$5"
    local usage="$6"

    if [[ -z "${name}" ]]; then
        echo "pflag::_define: flag name required" >&2
        return 1
    fi

    if [[ -n "${_SEIRA_PFLAG["flag:${fs}:${name}:type"]+_}" ]]; then
        echo "pflag::_define: flag '${name}' already defined" >&2
        return 1
    fi

    if [[ -n "${short}" && -n "${_SEIRA_PFLAG["short:${fs}:${short}"]+_}" ]]; then
        echo "pflag::_define: shorthand '${short}' already used" >&2
        return 1
    fi

    _SEIRA_PFLAG["flag:${fs}:${name}:type"]="${type}"
    _SEIRA_PFLAG["flag:${fs}:${name}:short"]="${short}"
    _SEIRA_PFLAG["flag:${fs}:${name}:default"]="${default}"
    _SEIRA_PFLAG["flag:${fs}:${name}:value"]="${default}"
    _SEIRA_PFLAG["flag:${fs}:${name}:usage"]="${usage}"
    _SEIRA_PFLAG["flag:${fs}:${name}:changed"]=0
    _SEIRA_PFLAG["flag:${fs}:${name}:hidden"]=0
    _SEIRA_PFLAG["flag:${fs}:${name}:required"]=0

    if [[ -n "${short}" ]]; then
        _SEIRA_PFLAG["short:${fs}:${short}"]="${name}"
    fi

    pflag::_register "${fs}" "${name}"
}

# Define a string flag
FlagSet::string() {
    local self="$1"; shift
    pflag::_define "${self}" "string" "$1" "$2" "$3" "$4"
}

# Define a boolean flag
FlagSet::bool() {
    local self="$1"; shift
    pflag::_define "${self}" "bool" "$1" "$2" "$3" "$4"
}

# Define an integer flag
FlagSet::int() {
    local self="$1"; shift
    pflag::_define "${self}" "int" "$1" "$2" "$3" "$4"
}

# Define a string array flag (can be specified multiple times)
FlagSet::string_array() {
    local self="$1"; shift
    pflag::_define "${self}" "string_array" "$1" "$2" "" "$3"
    _SEIRA_PFLAG["flag:${self}:$1:array_count"]=0
}

# Mark a flag as required
FlagSet::mark_required() {
    local self="$1"; shift
    _SEIRA_PFLAG["flag:${self}:$1:required"]=1
}

# Mark a flag as hidden
FlagSet::mark_hidden() {
    local self="$1"; shift
    _SEIRA_PFLAG["flag:${self}:$1:hidden"]=1
}
