#!/bin/sh
# Builds the probe in a directory of its own and runs it three times.
set -e
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
include=$(erl -noshell -eval 'io:format("~s/erts-~s/include", [code:root_dir(), erlang:system_info(version)]), halt().')
cc -std=c99 -O2 -Wall -Wextra -fPIC -shared -I"$include" -o "$work/sum_nif.so" "$here/sum_nif.c"
cc -std=c99 -O2 -Wall -Wextra -pthread -o "$work/sum_port" "$here/sum_port.c"
erlc -o "$work" "$here/native.erl"
cd "$work"
for run in 1 2 3; do erl -noshell -s native main; done
