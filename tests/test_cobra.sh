#!/bin/bash
# cobra tests

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../main.sh"
source "${SCRIPT_DIR}/../../seira-testkit/testkit.sh"

assert_eq() { testkit_assert_eq "$@"; }
assert_ok() { testkit_assert_ok "$@"; }
assert_fail() { testkit_assert_fail "$@"; }

# ============================================================
echo "=== Test: Command::new ==="

Command::new root "myapp"
assert_ok $? "create root command"

# ============================================================
echo "=== Test: Command::set ==="

root::set short "My test application"
assert_ok $? "set short"
root::set long "A longer description of my test application"
assert_ok $? "set long"
root::set run "root_run"
assert_ok $? "set run"

root::set badfield "value" 2>/dev/null
assert_fail $? "set unknown field"

# ============================================================
echo "=== Test: Command::name ==="

name_val=""
root::name name_val
assert_eq "myapp" "${name_val}" "command name from use"

# ============================================================
echo "=== Test: Command::add_command ==="

Command::new greet "greet"
greet::set short "Greet someone"
root::add_command greet
assert_ok $? "add subcommand"

root::add_command nonexistent 2>/dev/null
assert_fail $? "add nonexistent child"

# ============================================================
echo "=== Test: Command::command_path ==="

path_val=""
greet::command_path path_val
assert_eq "myapp greet" "${path_val}" "command path"

# ============================================================
echo "=== Test: Command::has_subcommands ==="

root::has_subcommands; assert_ok $? "root has subcommands"
greet::has_subcommands; assert_fail $? "greet has no subcommands"

# ============================================================
echo "=== Test: Command::root ==="

root_val=""
greet::root root_val
# root_val is the instance ID of root; get its varname to verify
root_varname="${_SEIRA_OOP["instance:${root_val}:__varname__"]}"
assert_eq "root" "${root_varname}" "root from child"

# ============================================================
echo "=== Test: Command::execute - root command ==="

_root_called=""
_root_args=""
root_run() {
    local cmd="$1"; shift
    _root_called="yes"
    _root_args="$*"
}

root::execute hello world
assert_ok $? "execute root"
assert_eq "yes" "${_root_called}" "root run called"
assert_eq "hello world" "${_root_args}" "root received args"

# ============================================================
echo "=== Test: Command::execute - subcommand ==="

_greet_called=""
_greet_name=""
greet_run() {
    local cmd="$1"; shift
    _greet_called="yes"
    _greet_name="$1"
}
greet::set run "greet_run"

root::execute greet Alice
assert_ok $? "execute subcommand"
assert_eq "yes" "${_greet_called}" "greet run called"
assert_eq "Alice" "${_greet_name}" "greet received arg"

# ============================================================
echo "=== Test: Command::execute - with flags ==="

Command::new serve "serve"
serve::set short "Start server"
root::add_command serve

_serve_port=""
_serve_host=""
serve_run() {
    local cmd="$1"; shift
    local fs; ${cmd}::flags fs
    ${fs}::get "port" _serve_port
    ${fs}::get "host" _serve_host
}
serve::set run "serve_run"

serve::flags fs
${fs}::int "port" "p" 8080 "Port"
${fs}::string "host" "" "localhost" "Host"

root::execute serve --port=3000 --host=0.0.0.0
assert_ok $? "execute with flags"
assert_eq "3000" "${_serve_port}" "flag port value"
assert_eq "0.0.0.0" "${_serve_host}" "flag host value"

# ============================================================
echo "=== Test: Command::execute - persistent flags ==="

root::persistent_flags pfs
${pfs}::bool "debug" "d" false "Debug mode"

Command::new sub_pf "subpf"
sub_pf::set short "Test persistent flags"
root::add_command sub_pf

_pf_debug=""
sub_pf_run() {
    local cmd="$1"; shift
    local pfs; root::persistent_flags pfs
    ${pfs}::get "debug" _pf_debug
}
sub_pf::set run "sub_pf_run"

root::execute subpf --debug
assert_ok $? "execute with persistent flag"
assert_eq "true" "${_pf_debug}" "persistent flag inherited"

# ============================================================
echo "=== Test: Command::execute - help ==="

help_output=$(root::execute --help 2>&1)
assert_ok $? "execute --help"
[[ "${help_output}" == *"myapp"* ]]; assert_ok $? "help has command name"
[[ "${help_output}" == *"Available Commands"* ]]; assert_ok $? "help has available commands"
[[ "${help_output}" == *"greet"* ]]; assert_ok $? "help lists subcommands"

# ============================================================
echo "=== Test: Command::execute - subcommand help ==="

help_output=$(root::execute serve --help 2>&1)
assert_ok $? "subcommand help"
[[ "${help_output}" == *"--port"* ]]; assert_ok $? "help has flags"

# ============================================================
echo "=== Test: Command::execute - no run shows help ==="

Command::new norun "norun"
norun::set short "No run func"
root::add_command norun

help_output=$(root::execute norun 2>&1)
assert_ok $? "no run shows help"
[[ "${help_output}" == *"norun"* ]]; assert_ok $? "no run help has name"

# ============================================================
echo "=== Test: Command::execute - run_e error ==="

Command::new failable "failable"
failable::set short "Can fail"
root::add_command failable

fail_run_e() { return 1; }
failable::set run_e "fail_run_e"

root::execute failable 2>/dev/null
assert_fail $? "run_e error propagated"

# ============================================================
echo "=== Test: aliases ==="

Command::new version "version"
version::set short "Show version"
version::set aliases "ver v"
root::add_command version

_ver_called=""
ver_run() { _ver_called="yes"; }
version::set run "ver_run"

root::execute ver
assert_ok $? "execute via alias"
assert_eq "yes" "${_ver_called}" "alias resolved"

# ============================================================
testkit_summary || exit 1
