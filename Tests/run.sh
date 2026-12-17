#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build Preview
swiftc -module-cache-path .build/modules Miwoqi/Measurement.swift Miwoqi/Tone.swift Tests/Check.swift -o .build/check
.build/check
