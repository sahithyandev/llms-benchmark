#!/bin/bash

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <model> <prompt_file>"
  exit 1
fi

MODEL=$1
PROMPT_FILE=$2

if [ ! -f "$PROMPT_FILE" ]; then
  echo "Prompt file $PROMPT_FILE does not exist"
  exit 1
fi

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

SAFE_MODEL=$(echo $MODEL | tr ':' '_')
SAFE_PROMPT=$(basename "$PROMPT_FILE" | sed 's/\.[^.]*$//')

RUN_DIR="results/${TIMESTAMP}-${SAFE_MODEL}-${SAFE_PROMPT}"

mkdir -p "$RUN_DIR"

RESULT_FILE="${RUN_DIR}/output.txt"
STATS_FILE="${RUN_DIR}/ollama_stats.txt"
SYS_FILE="${RUN_DIR}/system_metrics.csv"
POWER_FILE="${RUN_DIR}/powermetrics.log"
META_FILE="${RUN_DIR}/meta.txt"

echo "Benchmark run metadata" > "$META_FILE"
echo "Timestamp: $TIMESTAMP" >> "$META_FILE"
echo "Model: $MODEL" >> "$META_FILE"
echo "Prompt: $PROMPT_FILE" >> "$META_FILE"
echo "" >> "$META_FILE"

echo "Running benchmark:"
echo "Model:  $MODEL"
echo "Prompt: $PROMPT_FILE"
echo "Output directory: $RUN_DIR"
echo ""

# Start system logger
./scripts/system-logger-apple-silicon.sh "$POWER_FILE" > "${RUN_DIR}/powermetrics_start.log" 2>&1 &
LOGGER_PID=$!

echo "System logger started (PID $LOGGER_PID)"

START_TIME=$(date +%s)

/usr/bin/time -l \
  ollama run "$MODEL" "$(cat $PROMPT_FILE)" \
  | sed 's/\x1b\[[0-9;]*m//g' \
  > "$RESULT_FILE" \
  2> "$STATS_FILE"

END_TIME=$(date +%s)

# Stop logger
kill $LOGGER_PID

DURATION=$((END_TIME - START_TIME))

echo "Total duration: ${DURATION}s" >> "$META_FILE"

# Extract timing stats for JSON output
if [ -f "$STATS_FILE" ] && [ -s "$STATS_FILE" ]; then
  REAL_TIME=$(grep -E "^[ ]*[0-9.]+\s+real" "$STATS_FILE" | awk '{print $1}' || echo "0")
  MAX_MEMORY=$(grep "maximum resident set size" "$STATS_FILE" | awk '{print $1}' || echo "0")
else
  REAL_TIME="0"
  MAX_MEMORY="0"
fi

# Create JSON summary for easy visualization
JSON_FILE="${RUN_DIR}/benchmark_data.json"
cat > "$JSON_FILE" << EOF
{
  "timestamp": "$TIMESTAMP",
  "model": "$MODEL",
  "prompt_file": "$PROMPT_FILE",
  "duration_seconds": $DURATION,
  "real_time_seconds": $REAL_TIME,
  "max_memory_bytes": $MAX_MEMORY,
  "output_file": "output.txt",
  "stats_file": "ollama_stats.txt",
  "powermetrics_file": "powermetrics.log",
  "system_metrics_file": "system_metrics.csv"
}
EOF

echo ""
echo "Benchmark complete!"
echo "Duration: ${DURATION}s"
echo ""
echo "All results stored in $RUN_DIR"
echo "JSON data saved to $JSON_FILE"
