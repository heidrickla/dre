#!/bin/sh
# Cross-process determinism: tools/determinism-smoke.sh <directory of built binaries>
#
# The phase 1 acceptance test runs inside one process, so it cannot catch anything that varies between
# processes: address-space layout reaching a hash, a lazily initialised static, an environment read.
# Separate invocations can. One runner cannot test cross-machine determinism (docs/determinism.md).
set -eu
bin=$1

first=$("$bin/dre" engine | grep 'engine hash:')
second=$("$bin/dre" engine | grep 'engine hash:')
echo "run 1: $first"
echo "run 2: $second"
if [ "$first" != "$second" ]; then
  echo "::error::engine hash differed between two processes"
  exit 1
fi

# Differing seeds build the same problem in different orders, so all four values must be identical.
a=$("$bin/workload-hash" 0)
b=$("$bin/workload-hash" 0)
c=$("$bin/workload-hash" 99)
d=$("$bin/workload-hash" 123456789)
echo "seed 0     (run 1): $a"
echo "seed 0     (run 2): $b"
echo "seed 99           : $c"
echo "seed 123456789    : $d"
if [ "$a" != "$b" ]; then
  echo "::error::workload hash differed between two processes at the same seed"
  exit 1
fi
if [ "$a" != "$c" ] || [ "$a" != "$d" ]; then
  echo "::error::workload hash depends on construction order"
  exit 1
fi
