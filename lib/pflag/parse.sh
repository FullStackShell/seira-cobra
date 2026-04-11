#!/bin/bash
# pflag: parse.sh
# Argument parsing logic

# Internal: set a flag value with type validation
pflag::_set_value() {
    local fs="$1"
    local name="$2"
    local value="$3"
    local type="${_SEIRA_PFLAG["flag:${fs}:${name}:type"]}"

    case "${type}" in
        bool)
            case "${value}" in
                true|1|yes) value="true" ;;
                false|0|no) value="false" ;;
                *)
                    echo "pflag: invalid boolean value '${value}' for --${name}" >&2
                    return 1
                    ;;
            esac
            ;;
        int)
            if [[ ! "${value}" =~ ^-?[0-9]+$ ]]; then
                echo "pflag: invalid integer value '${value}' for --${name}" >&2
                return 1
            fi
            ;;
        string_array)
            local idx="${_SEIRA_PFLAG["flag:${fs}:${name}:array_count"]}"
            _SEIRA_PFLAG["flag:${fs}:${name}:elem:${idx}"]="${value}"
            ((_SEIRA_PFLAG["flag:${fs}:${name}:array_count"]++)) || true
            _SEIRA_PFLAG["flag:${fs}:${name}:changed"]=1
            return 0
            ;;
    esac

    _SEIRA_PFLAG["flag:${fs}:${name}:value"]="${value}"
    _SEIRA_PFLAG["flag:${fs}:${name}:changed"]=1
}

# Internal: resolve a long flag name, returns 0 if found
pflag::_resolve_long() {
    local fs="$1"
    local flag_name="$2"
    local -n _pflag_resolved_name="$3"

    if [[ -n "${_SEIRA_PFLAG["flag:${fs}:${flag_name}:type"]+_}" ]]; then
        _pflag_resolved_name="${flag_name}"
        return 0
    fi

    # Check for --no-<flag> on booleans
    if [[ "${flag_name}" == no-* ]]; then
        local base="${flag_name#no-}"
        if [[ -n "${_SEIRA_PFLAG["flag:${fs}:${base}:type"]+_}" ]] && \
           [[ "${_SEIRA_PFLAG["flag:${fs}:${base}:type"]}" == "bool" ]]; then
            _pflag_resolved_name="${base}"
            return 2  # signal negated bool
        fi
    fi

    return 1
}

# Internal: resolve a shorthand to flag name
pflag::_resolve_short() {
    local fs="$1"
    local short="$2"
    local -n _pflag_resolved="$3"

    if [[ -n "${_SEIRA_PFLAG["short:${fs}:${short}"]+_}" ]]; then
        _pflag_resolved="${_SEIRA_PFLAG["short:${fs}:${short}"]}"
        return 0
    fi
    return 1
}

# Parse arguments against a flagset
FlagSet::parse() {
    local self="$1"; shift

    _SEIRA_PFLAG["parsed:${self}"]=1
    _SEIRA_PFLAG["args_count:${self}"]=0

    local -a args=("$@")
    local -i i=0
    local -i argc=${#args[@]}

    while ((i < argc)); do
        local arg="${args[${i}]}"
        ((i++)) || true

        # -- terminates flag parsing
        if [[ "${arg}" == "--" ]]; then
            while ((i < argc)); do
                local aidx="${_SEIRA_PFLAG["args_count:${self}"]}"
                _SEIRA_PFLAG["arg:${self}:${aidx}"]="${args[${i}]}"
                ((_SEIRA_PFLAG["args_count:${self}"]++)) || true
                ((i++)) || true
            done
            break
        fi

        # Long flag: --flag or --flag=value
        if [[ "${arg}" == --* ]]; then
            local flag_part="${arg#--}"
            local flag_name flag_value
            local has_eq=0

            if [[ "${flag_part}" == *=* ]]; then
                flag_name="${flag_part%%=*}"
                flag_value="${flag_part#*=}"
                has_eq=1
            else
                flag_name="${flag_part}"
            fi

            local resolved
            pflag::_resolve_long "${self}" "${flag_name}" resolved
            local resolve_rc=$?

            if ((resolve_rc == 1)); then
                echo "pflag: unknown flag --${flag_name}" >&2
                if [[ "${_SEIRA_PFLAG["error_handling:${self}"]}" == "${_SEIRA_PFLAG_EXIT_ON_ERROR}" ]]; then
                    exit 1
                fi
                return 1
            fi

            local ftype="${_SEIRA_PFLAG["flag:${self}:${resolved}:type"]}"

            if ((resolve_rc == 2)); then
                pflag::_set_value "${self}" "${resolved}" "false" || return 1
            elif [[ "${ftype}" == "bool" ]] && ((has_eq == 0)); then
                pflag::_set_value "${self}" "${resolved}" "true" || return 1
            else
                if ((has_eq == 0)); then
                    if ((i >= argc)); then
                        echo "pflag: flag --${flag_name} requires a value" >&2
                        return 1
                    fi
                    flag_value="${args[${i}]}"
                    ((i++)) || true
                fi
                pflag::_set_value "${self}" "${resolved}" "${flag_value}" || return 1
            fi
            continue
        fi

        # Short flag: -f or -f=value or -fvalue
        if [[ "${arg}" == -* ]] && [[ "${arg}" != "-" ]]; then
            local short_part="${arg#-}"

            # -f=value
            if [[ "${short_part}" == ?=* ]]; then
                local sc="${short_part:0:1}"
                local sv="${short_part:2}"
                local sname
                if ! pflag::_resolve_short "${self}" "${sc}" sname; then
                    echo "pflag: unknown shorthand flag -${sc}" >&2
                    return 1
                fi
                pflag::_set_value "${self}" "${sname}" "${sv}" || return 1
                continue
            fi

            # Single char shorthand
            if [[ ${#short_part} -eq 1 ]]; then
                local sc="${short_part}"
                local sname
                if ! pflag::_resolve_short "${self}" "${sc}" sname; then
                    echo "pflag: unknown shorthand flag -${sc}" >&2
                    return 1
                fi
                local stype="${_SEIRA_PFLAG["flag:${self}:${sname}:type"]}"
                if [[ "${stype}" == "bool" ]]; then
                    pflag::_set_value "${self}" "${sname}" "true" || return 1
                else
                    if ((i >= argc)); then
                        echo "pflag: flag -${sc} requires a value" >&2
                        return 1
                    fi
                    pflag::_set_value "${self}" "${sname}" "${args[${i}]}" || return 1
                    ((i++)) || true
                fi
                continue
            fi

            # Multi-char: -fvalue (attached value) or combined bools -abc
            local first="${short_part:0:1}"
            local sname
            if ! pflag::_resolve_short "${self}" "${first}" sname; then
                echo "pflag: unknown shorthand flag -${first}" >&2
                return 1
            fi
            local stype="${_SEIRA_PFLAG["flag:${self}:${sname}:type"]}"
            if [[ "${stype}" != "bool" ]]; then
                pflag::_set_value "${self}" "${sname}" "${short_part:1}" || return 1
            else
                # Combined bools: -abc
                local -i ci=0
                while ((ci < ${#short_part})); do
                    local cc="${short_part:${ci}:1}"
                    local cname
                    if ! pflag::_resolve_short "${self}" "${cc}" cname; then
                        echo "pflag: unknown shorthand flag -${cc}" >&2
                        return 1
                    fi
                    pflag::_set_value "${self}" "${cname}" "true" || return 1
                    ((ci++)) || true
                done
            fi
            continue
        fi

        # Positional argument
        local aidx="${_SEIRA_PFLAG["args_count:${self}"]}"
        _SEIRA_PFLAG["arg:${self}:${aidx}"]="${arg}"
        ((_SEIRA_PFLAG["args_count:${self}"]++)) || true
    done

    # Check required flags
    local flags="${_SEIRA_PFLAG["flags:${self}"]}"
    local f
    for f in ${flags}; do
        if [[ "${_SEIRA_PFLAG["flag:${self}:${f}:required"]}" == "1" ]] && \
           [[ "${_SEIRA_PFLAG["flag:${self}:${f}:changed"]}" == "0" ]]; then
            echo "pflag: required flag --${f} not set" >&2
            return 1
        fi
    done

    return 0
}
