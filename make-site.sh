#!/bin/bash
# Writes the website in every language: ./make-site.sh [https://the-address-of-the-site]
set -euo pipefail
cd "$(dirname "$0")"
swift Tools/make-site.swift "$@"
