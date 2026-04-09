#!/bin/bash
# pflag tests

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../main.sh"

_test_count=0
_test_pass=0
_test_fail=0

assert_eq() {
    local expected="$1" actual="$2" msg="${3:-}"
    ((_test_count++)) || true
    if [[ "${expected}" == "${actual}" ]]; then
        ((_test_pass++)) || true
        echo "  PASS: ${msg}"
    else
        ((_test_fail++)) || true
        echo "  FAIL: ${msg}"
        echo "    expected: '${expected}'"
        echo "    actual:   '${actual}'"
    fi
}

assert_ok() {
    local exit_code="$1" msg="${2:-}"
    ((_test_count++)) || true
    if [[ "${exit_code}" -eq 0 ]]; then
        ((_test_pass++)) || true
        echo "  PASS: ${msg}"
    else
        ((_test_fail++)) || true
        echo "  FAIL: ${msg} (exit code: ${exit_code})"
    fi
}

assert_fail() {
    local exit_code="$1" msg="${2:-}"
    ((_test_count++)) || true
    if [[ "${exit_code}" -ne 0 ]]; then
        ((_test_pass++)) || true
        echo "  PASS: ${msg}"
    else
        ((_test_fail++)) || true
        echo "  FAIL: ${msg} (expected failure but got success)"
    fi
}

# ============================================================
echo "=== Test: FlagSet::new ==="

FlagSet::new test_fs
assert_ok $? "create flagset"

# ============================================================
echo "=== Test: flag definitions ==="

test_fs::string "output" "o" "default.txt" "Output file path"
assert_ok $? "define string flag"

test_fs::string "output" "x" "dup" "duplicate" 2>/dev/null
assert_fail $? "reject duplicate flag name"

test_fs::string "name" "n" "World" "Name to greet"
assert_ok $? "define second string flag"

test_fs::bool "verbose" "v" false "Enable verbose"
assert_ok $? "define bool flag"

test_fs::int "count" "c" 0 "Count"
assert_ok $? "define int flag"

# ============================================================
echo "=== Test: long flags with = ==="

test_fs::parse --output=hello.txt --verbose --count=42 --name="John"
assert_ok $? "parse long flags with ="

val=""
test_fs::get "output" val
assert_eq "hello.txt" "${val}" "string flag value"

test_fs::get "verbose" val
assert_eq "true" "${val}" "bool flag value"

test_fs::get "count" val
assert_eq "42" "${val}" "int flag value"

test_fs::get "name" val
assert_eq "John" "${val}" "second string flag value"

# ============================================================
echo "=== Test: long flags with space ==="

FlagSet::new t_space
t_space::string "file" "f" "" "File"
t_space::int "port" "p" 8080 "Port"

t_space::parse --file /tmp/out.txt --port 3000
assert_ok $? "parse long flags with space"

t_space::get "file" val
assert_eq "/tmp/out.txt" "${val}" "string flag with space"
t_space::get "port" val
assert_eq "3000" "${val}" "int flag with space"

# ============================================================
echo "=== Test: short flags ==="

FlagSet::new t_short
t_short::string "file" "f" "" "File"
t_short::bool "verbose" "v" false "Verbose"
t_short::int "num" "n" 0 "Number"

t_short::parse -f myfile.txt -v -n 5
assert_ok $? "parse short flags"

t_short::get "file" val; assert_eq "myfile.txt" "${val}" "short string"
t_short::get "verbose" val; assert_eq "true" "${val}" "short bool"
t_short::get "num" val; assert_eq "5" "${val}" "short int"

# ============================================================
echo "=== Test: short attached value ==="

FlagSet::new t_att
t_att::string "file" "f" "" "File"
t_att::parse -fmyfile.txt
t_att::get "file" val
assert_eq "myfile.txt" "${val}" "attached short value"

# ============================================================
echo "=== Test: short flag with = ==="

FlagSet::new t_seq
t_seq::string "file" "f" "" "File"
t_seq::parse -f=output.txt
t_seq::get "file" val
assert_eq "output.txt" "${val}" "short flag with ="

# ============================================================
echo "=== Test: positional arguments ==="

FlagSet::new t_args
t_args::string "flag" "f" "" "Flag"
t_args::parse arg1 --flag=val arg2 arg3

posargs=()
t_args::args posargs
assert_eq "3" "${#posargs[@]}" "positional arg count"
assert_eq "arg1" "${posargs[0]}" "first arg"
assert_eq "arg2" "${posargs[1]}" "second arg"
assert_eq "arg3" "${posargs[2]}" "third arg"

# ============================================================
echo "=== Test: double dash ==="

FlagSet::new t_dd
t_dd::string "flag" "f" "" "Flag"
t_dd::parse --flag=val -- --not-a-flag -x remaining

t_dd::get "flag" val; assert_eq "val" "${val}" "flag before --"

posargs=()
t_dd::args posargs
assert_eq "3" "${#posargs[@]}" "args after -- count"
assert_eq "--not-a-flag" "${posargs[0]}" "preserves flag-like"
assert_eq "-x" "${posargs[1]}" "preserves short flag-like"

# ============================================================
echo "=== Test: changed ==="

FlagSet::new t_chg
t_chg::string "set_flag" "s" "default" "Set"
t_chg::string "unset" "u" "default" "Unset"
t_chg::parse --set_flag=newval

t_chg::changed "set_flag"; assert_ok $? "changed true for set"
t_chg::changed "unset"; assert_fail $? "changed false for unset"

# ============================================================
echo "=== Test: narg and arg ==="

FlagSet::new t_narg
t_narg::parse foo bar baz

narg_val=""
t_narg::narg narg_val
assert_eq "3" "${narg_val}" "narg count"

arg_val=""
t_narg::arg 0 arg_val; assert_eq "foo" "${arg_val}" "arg 0"
t_narg::arg 2 arg_val; assert_eq "baz" "${arg_val}" "arg 2"
t_narg::arg 5 2>/dev/null; assert_fail $? "arg out of range"

# ============================================================
echo "=== Test: bool negation ==="

FlagSet::new t_nobool
t_nobool::bool "color" "" true "Colors"
t_nobool::parse --no-color
t_nobool::get "color" val
assert_eq "false" "${val}" "bool negation"

# ============================================================
echo "=== Test: combined short bools ==="

FlagSet::new t_comb
t_comb::bool "aa" "a" false "A"
t_comb::bool "bb" "b" false "B"
t_comb::bool "cc" "c" false "C"
t_comb::parse -abc

t_comb::get "aa" val; assert_eq "true" "${val}" "combined -a"
t_comb::get "bb" val; assert_eq "true" "${val}" "combined -b"
t_comb::get "cc" val; assert_eq "true" "${val}" "combined -c"

# ============================================================
echo "=== Test: int validation ==="

FlagSet::new t_intval
t_intval::int "port" "p" 0 "Port"
t_intval::parse --port=abc 2>/dev/null
assert_fail $? "reject non-integer"

# ============================================================
echo "=== Test: required ==="

FlagSet::new t_req
t_req::string "name" "n" "" "Name"
t_req::mark_required "name"
t_req::parse 2>/dev/null
assert_fail $? "required not set fails"

FlagSet::new t_req2
t_req2::string "name" "n" "" "Name"
t_req2::mark_required "name"
t_req2::parse --name=hello
assert_ok $? "required set passes"

# ============================================================
echo "=== Test: usages ==="

FlagSet::new t_usage
t_usage::string "output" "o" "out.txt" "Output file"
t_usage::bool "verbose" "v" false "Verbose"
t_usage::int "jobs" "j" 4 "Jobs"

usage_text=""
t_usage::usages usage_text
[[ "${usage_text}" == *"--output"* ]]; assert_ok $? "usage has --output"
[[ "${usage_text}" == *"-v"* ]]; assert_ok $? "usage has -v"
[[ "${usage_text}" == *"--jobs"* ]]; assert_ok $? "usage has --jobs"

# ============================================================
echo "=== Test: string_array ==="

FlagSet::new t_arr
t_arr::string_array "tag" "t" "Add a tag"
t_arr::parse --tag=foo --tag=bar -t baz

tags=()
t_arr::get_string_array "tag" tags
assert_eq "3" "${#tags[@]}" "array count"
assert_eq "foo" "${tags[0]}" "elem 0"
assert_eq "bar" "${tags[1]}" "elem 1"
assert_eq "baz" "${tags[2]}" "elem 2"

# ============================================================
echo "=== Test: programmatic set ==="

FlagSet::new t_set
t_set::string "mode" "" "dev" "Mode"
t_set::set "mode" "prod"
t_set::get "mode" val
assert_eq "prod" "${val}" "programmatic set"

# ============================================================
echo "=== Test: defaults ==="

FlagSet::new t_def
t_def::string "host" "" "localhost" "Host"
t_def::int "port" "" 8080 "Port"
t_def::bool "tls" "" true "TLS"
t_def::parse

t_def::get "host" val; assert_eq "localhost" "${val}" "string default"
t_def::get "port" val; assert_eq "8080" "${val}" "int default"
t_def::get "tls" val; assert_eq "true" "${val}" "bool default"

# ============================================================
echo ""
echo "Results: ${_test_pass}/${_test_count} passed, ${_test_fail} failed"
if [[ "${_test_fail}" -gt 0 ]]; then
    exit 1
fi
