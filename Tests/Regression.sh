#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
tmp=$(mktemp -d "$PWD/.build/regression.XXXXXX")
cp Sources/*.swift "$tmp/"
# Insert a deliberately misplaced spacer before the ordinary candidates.
sed -i '' 's/let candidates = \[saved.intValue,/let candidates = [50, saved.intValue,/' "$tmp/main.swift"
sed -i '' '/self.removeSpacer()/i\
                print("rejected",position)
' "$tmp/main.swift"
swiftc -target "$(uname -m)-apple-macos13" "$tmp"/*.swift -o "$tmp/retry"
"$tmp/retry" --smoke | tee "$tmp/retry.log"
grep -q 'rejected 50' "$tmp/retry.log"
# Force all placement attempts to fail. Every item must stay visible.
sed -i '' 's/remaining:12/remaining:1/' "$tmp/main.swift"
sed -i '' 's/let candidates = \[50, saved.intValue, saved.intValue + 1, measured, measured + 1\]/let candidates = [50]/;s/n % 2 == 1\])/true] \&\& (n % 2 == 1 || !self.warning.isEmpty))/' "$tmp/main.swift"
swiftc -target "$(uname -m)-apple-macos13" "$tmp"/*.swift -o "$tmp/rollback"
"$tmp/rollback" --smoke
