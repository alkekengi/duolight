#!/bin/bash
# Builds DuoLight, puts it in /Applications and opens it.
# The local signature changes with the code, so the old Accessibility grant is cleared.
set -euo pipefail
cd "$(dirname "$0")"
./make-app.sh
osascript -e 'if application id "local.duolight.app" is running then tell application id "local.duolight.app" to quit' 2>/dev/null || true
for _ in $(seq 1 30); do pgrep -x DuoLight >/dev/null || break; sleep 0.1; done
pkill -x DuoLight || true
rm -rf /Applications/DuoLight.app
# The old Control Center buttons keep running and would answer for the new ones.
pkill -x DuoLightControls || true
for _ in $(seq 1 30); do pgrep -x DuoLightControls >/dev/null || break; sleep 0.1; done
mv DuoLight.app /Applications/
tccutil reset Accessibility local.duolight.app
open /Applications/DuoLight.app
echo "Done. Now turn on DuoLight in System Settings > Privacy & Security > Accessibility"
