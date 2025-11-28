#!/usr/bin/env zsh
set -euo pipefail

# Usage: ./scripts/run_tlc.sh [path/to/tla2tools.jar]
# If no jar path is supplied, the script downloads the latest tla2tools.jar
# into `tools/tla2tools.jar` and runs TLC on `laptop.tla` using `laptop.cfg`.

JAR=${1:-tools/tla2tools.jar}
CONFIG=${2:-laptop.cfg}

if [ ! -f "$JAR" ]; then
  mkdir -p "$(dirname "$JAR")"
  echo "Downloading tla2tools.jar to $JAR..."
  curl -L -o "$JAR" https://github.com/tlaplus/tlaplus/releases/latest/download/tla2tools.jar
fi

if ! command -v java >/dev/null 2>&1; then
  echo "Java not found. Install Java (for example: 'brew install openjdk') and retry."
  exit 1
fi

echo "Running TLC on laptop.tla with $CONFIG..."
# Use a throughput-optimized GC as recommended by TLC to improve performance
java -XX:+UseParallelGC -cp "$JAR" tlc2.TLC -config "$CONFIG" laptop.tla
rc=$?
echo "TLC exit code: $rc"
exit $rc
