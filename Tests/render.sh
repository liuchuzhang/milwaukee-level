#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build Preview
swiftc -module-cache-path .build/modules Miwoqi/Measurement.swift Miwoqi/Dial.swift Miwoqi/Panel.swift Tests/Render.swift -o .build/render
.build/render
