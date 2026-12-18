#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
xcrun swiftc -module-cache-path .build/modules -target "$(uname -m)-apple-macos14.0" \
    Sources/{Artwork,KeyboardBlocker,Session,Controls}.swift Tests/*.swift -o .build/tests
.build/tests "$@"
