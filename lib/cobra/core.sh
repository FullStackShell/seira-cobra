#!/bin/bash
# cobra: core.sh
# Command class and global storage

declare -gA _SEIRA_COBRA=()

# Command class (data stored in _SEIRA_COBRA, not OOP members)
oop::class Command

# Constructor: Command::new <varname> [use_string]
Command::__init__() {
    local self="$1"; shift
    local varname="${_SEIRA_OOP["instance:${self}:__varname__"]}"
    local use="${1:-${varname}}"

    _SEIRA_COBRA["cmd:${self}"]=1
    _SEIRA_COBRA["cmd:${self}:use"]="${use}"
    _SEIRA_COBRA["cmd:${self}:short"]=""
    _SEIRA_COBRA["cmd:${self}:long"]=""
    _SEIRA_COBRA["cmd:${self}:run"]=""
    _SEIRA_COBRA["cmd:${self}:run_e"]=""
    _SEIRA_COBRA["cmd:${self}:children"]=""
    _SEIRA_COBRA["cmd:${self}:parent"]=""
    _SEIRA_COBRA["cmd:${self}:aliases"]=""

    # Create flagsets for this command
    FlagSet::new "${self}__flags" "${_SEIRA_PFLAG_CONTINUE_ON_ERROR}"
    FlagSet::new "${self}__pflags" "${_SEIRA_PFLAG_CONTINUE_ON_ERROR}"
}
