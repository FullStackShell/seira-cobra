#!/bin/bash
# seira-cobra: CLI application framework for seira
# Port of spf13/pflag + spf13/cobra for Bash
# Requires Bash 4.3+ (nameref support)
# shellcheck disable=SC1091

_SEIRA_COBRA_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# seira-oop dependency
source "${_SEIRA_COBRA_DIR}/../seira-oop/main.sh"

# pflag: flag parsing
source "${_SEIRA_COBRA_DIR}/lib/pflag/core.sh"
source "${_SEIRA_COBRA_DIR}/lib/pflag/define.sh"
source "${_SEIRA_COBRA_DIR}/lib/pflag/parse.sh"
source "${_SEIRA_COBRA_DIR}/lib/pflag/accessor.sh"
source "${_SEIRA_COBRA_DIR}/lib/pflag/usage.sh"

# cobra: command framework
source "${_SEIRA_COBRA_DIR}/lib/cobra/core.sh"
source "${_SEIRA_COBRA_DIR}/lib/cobra/command.sh"
source "${_SEIRA_COBRA_DIR}/lib/cobra/execute.sh"
source "${_SEIRA_COBRA_DIR}/lib/cobra/help.sh"
