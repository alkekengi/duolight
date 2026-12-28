#!/bin/bash
# Writes the website in every language, in the folder site.
set -euo pipefail
cd "$(dirname "$0")"
node Tools/make-site.mjs
