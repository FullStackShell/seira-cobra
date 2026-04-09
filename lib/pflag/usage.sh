#!/bin/bash
# pflag: usage.sh
# Help and usage text formatting methods on FlagSet

# Get formatted flag usage text
# Usage: instance::usages [varname]
FlagSet::usages() {
    local self="$1"; shift
    local flags="${_SEIRA_PFLAG["flags:${self}"]:-}"
    local output=""

    local f
    for f in ${flags}; do
        if [[ "${_SEIRA_PFLAG["flag:${self}:${f}:hidden"]}" == "1" ]]; then
            continue
        fi

        local short="${_SEIRA_PFLAG["flag:${self}:${f}:short"]}"
        local type="${_SEIRA_PFLAG["flag:${self}:${f}:type"]}"
        local default="${_SEIRA_PFLAG["flag:${self}:${f}:default"]}"
        local usage="${_SEIRA_PFLAG["flag:${self}:${f}:usage"]}"

        local line=""
        if [[ -n "${short}" ]]; then
            line="  -${short}, --${f}"
        else
            line="      --${f}"
        fi

        case "${type}" in
            string) line+=" string" ;;
            int)    line+=" int" ;;
            string_array) line+=" strings" ;;
        esac

        local pad_len=$((28 - ${#line}))
        if ((pad_len > 0)); then
            line+=$(printf '%*s' "${pad_len}" "")
        else
            line+=$'\n'"$(printf '%28s' "")"
        fi

        line+="${usage}"

        if [[ "${type}" != "bool" ]] && [[ -n "${default}" ]]; then
            line+=" (default \"${default}\")"
        fi

        output+="${line}"$'\n'
    done

    if [[ $# -ge 1 ]]; then
        local -n _pflag_uref="$1"
        _pflag_uref="${output}"
    else
        printf '%s' "${output}"
    fi
}

# Print flag usage to stderr
FlagSet::print_defaults() {
    local self="$1"
    FlagSet::usages "${self}" >&2
}
