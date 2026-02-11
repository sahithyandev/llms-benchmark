#!/bin/bash

OUTPUT_FILE=$1
if [ -z "$OUTPUT_FILE" ]; then
  OUTPUT_FILE="logs/powermetrics_$(date +%Y%m%d_%H%M%S).log"
fi

# Check if running with sudo privileges
if [ "$EUID" -ne 0 ]; then
  echo "Powermetrics requires sudo privileges. Please run the benchmark script with sudo."
  echo "Usage: sudo ./scripts/benchmark.sh <model> <prompt_file>"
  exit 1
fi

powermetrics --samplers cpu_power,gpu_power,thermal -i 2000 > "$OUTPUT_FILE"

