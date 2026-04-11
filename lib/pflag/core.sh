#!/bin/bash
# pflag: core.sh
# FlagSet class and global storage

declare -gA _SEIRA_PFLAG=()

# Error handling modes
declare -gi _SEIRA_PFLAG_CONTINUE_ON_ERROR=0
declare -gi _SEIRA_PFLAG_EXIT_ON_ERROR=1

# FlagSet class (data stored in _SEIRA_PFLAG, not OOP members)
oop::class FlagSet

FlagSet::__init__() {
    local self="$1"; shift
    local error_handling="${1:-${_SEIRA_PFLAG_EXIT_ON_ERROR}}"

    _SEIRA_PFLAG["flagset:${self}"]=1
    _SEIRA_PFLAG["flags:${self}"]=""
    _SEIRA_PFLAG["parsed:${self}"]=0
    _SEIRA_PFLAG["args_count:${self}"]=0
    _SEIRA_PFLAG["error_handling:${self}"]="${error_handling}"
}

# Register a flag in the flagset's flag list
pflag::_register() {
    local fs="$1"
    local flag="$2"

    local current="${_SEIRA_PFLAG["flags:${fs}"]}"
    _SEIRA_PFLAG["flags:${fs}"]="${current:+${current} }${flag}"
}
