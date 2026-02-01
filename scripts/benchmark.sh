#!/bin/bash

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <model> <prompt_file>"
  exit 1
fi

MODEL=$1
PROMPT_FILE=$2

if [ ! -f "prompts/$PROMPT_FILE" ]; then
  echo "Prompt file prompts/$PROMPT_FILE does not exist"
  exit 1
fi

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

SAFE_MODEL=$(echo $MODEL | tr ':' '_')
SAFE_PROMPT=$(echo $PROMPT_FILE | sed 's/\.[^.]*$//')

RUN_DIR="results/${TIMESTAMP}-${SAFE_MODEL}-${SAFE_PROMPT}"

mkdir -p "$RUN_DIR"

RESULT_FILE="${RUN_DIR}/output.txt"
STATS_FILE="${RUN_DIR}/ollama_stats.txt"
SYS_FILE="${RUN_DIR}/system_metrics.csv"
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
./scripts/system_logger.sh "$SYS_FILE" &
LOGGER_PID=$!

echo "System logger started (PID $LOGGER_PID)"

START_TIME=$(date +%s)

OLLAMA_DEBUG=1 /usr/bin/time -l \
  ollama run "$MODEL" "$(cat prompts/$PROMPT_FILE)" \
  > "$RESULT_FILE" \
  2> "$STATS_FILE"

END_TIME=$(date +%s)

# Stop logger
kill $LOGGER_PID

DURATION=$((END_TIME - START_TIME))

echo "Total duration: ${DURATION}s" >> "$META_FILE"

echo ""
echo "Benchmark complete!"
echo "Duration: ${DURATION}s"
echo ""
echo "All results stored i

