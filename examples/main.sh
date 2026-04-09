#!/bin/bash
# seira-cobra example: CLI application with subcommands

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../main.sh"

# --- Root command ---
Command::new root "myapp"
root::set short "My example CLI application"
root::set long "A demonstration of seira-cobra, a port of spf13/cobra for Bash."

local pfs; root::persistent_flags pfs
${pfs}::bool "verbose" "v" false "Enable verbose output"

root_run() {
    local cmd="$1"; shift
    echo "Hello from myapp! Use --help to see available commands."
}
root::set run "root_run"

# --- Greet subcommand ---
Command::new greet "greet"
greet::set short "Greet someone"
greet::set long "Print a greeting message to the specified person."

local fs; greet::flags fs
${fs}::string "name" "n" "World" "Name to greet"
${fs}::int "times" "t" 1 "Number of times to greet"

greet_run() {
    local cmd="$1"; shift
    local fs; ${cmd}::flags fs
    local pfs; root::persistent_flags pfs
    local name times verbose
    ${fs}::get "name" name
    ${fs}::get "times" times
    ${pfs}::get "verbose" verbose

    local i
    for ((i = 0; i < times; i++)); do
        if [[ "${verbose}" == "true" ]]; then
            echo "[greet] Hello, ${name}! (iteration $((i + 1)))"
        else
            echo "Hello, ${name}!"
        fi
    done
}
greet::set run "greet_run"
root::add_command greet

# --- Serve subcommand ---
Command::new serve "serve"
serve::set short "Start a server"

local fs; serve::flags fs
${fs}::string "host" "" "localhost" "Host address"
${fs}::int "port" "p" 8080 "Port number"

serve_run() {
    local cmd="$1"; shift
    local fs; ${cmd}::flags fs
    local host port
    ${fs}::get "host" host
    ${fs}::get "port" port
    echo "Starting server on ${host}:${port}..."
}
serve::set run "serve_run"
root::add_command serve

# --- Version subcommand (with alias) ---
Command::new version "version"
version::set short "Print version"
version::set aliases "ver"

version_run() { echo "myapp v1.0.0"; }
version::set run "version_run"
root::add_command version

# --- Execute ---
root::execute "$@"
