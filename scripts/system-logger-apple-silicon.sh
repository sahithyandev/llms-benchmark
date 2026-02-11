#!/bin/bash

OUTPUT_FILE=$1
if [ -z "$OUTPUT_FILE" ]; then
  OUTPUT_FILE="logs/powermetrics_$(date +%Y%m%d_%H%M%S).log"
fi

sudo powermetrics --samplers cpu_power,gpu_power,thermal -i 2000 > "$OUTPUT_FILE"

