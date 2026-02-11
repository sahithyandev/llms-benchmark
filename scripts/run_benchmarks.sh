#!/bin/bash

# Batch benchmark runner
# Usage: ./scripts/run_benchmarks.sh [--model <model_name> | --prompt <prompt_file>]

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 --model <model_name>    # Run all prompts with given model"
  echo "       $0 --prompt <prompt_file> # Run all models with given prompt"
  echo ""
  echo "Available models:"
  ollama list | grep -v "NAME" | awk '{print "  " $1}'
  echo ""
  echo "Available prompts:"
  find prompts -name "*.txt" -type f | sort | sed 's/^/  /'
  exit 1
fi

MODE=$1
VALUE=$2

# Check if benchmark script exists
if [ ! -f "./scripts/single-benchmark.sh" ]; then
  echo "Error: single-benchmark.sh not found in ./scripts/"
  exit 1
fi

# Check if running with sudo if needed
if [ "$EUID" -ne 0 ]; then
  echo "Note: You may need sudo for powermetrics. If prompted, run with sudo."
fi

echo "Starting batch benchmark run..."
echo "Mode: $MODE"
echo "Value: $VALUE"
echo "================================"

if [ "$MODE" = "--model" ]; then
  MODEL=$VALUE
  
  # Check if model exists in ollama
  if ! ollama list | grep -q "^$MODEL "; then
    echo "Error: Model '$MODEL' not found in ollama"
    echo "Available models:"
    ollama list | grep -v "NAME" | awk '{print "  " $1}'
    exit 1
  fi
  
  # Find all prompt files
  PROMPT_FILES=$(find prompts -name "*.txt" -type f | sort)
  
  if [ -z "$PROMPT_FILES" ]; then
    echo "No prompt files found in prompts/ directory"
    exit 1
  fi
  
  echo "Running all prompts with model: $MODEL"
  echo "Found $(echo "$PROMPT_FILES" | wc -l) prompt files"
  echo ""
  
  for prompt_file in $PROMPT_FILES; do
    echo "Running: $MODEL with $(basename "$prompt_file")"
    echo "----------------------------------------"
    
    # Check if script requires sudo and we're not root
    if [ "$EUID" -ne 0 ]; then
      echo "Attempting to run with sudo..."
      sudo ./scripts/single-benchmark.sh "$MODEL" "$prompt_file"
    else
      ./scripts/single-benchmark.sh "$MODEL" "$prompt_file"
    fi
    
    if [ $? -eq 0 ]; then
      echo "✓ Completed: $MODEL with $(basename "$prompt_file")"
    else
      echo "✗ Failed: $MODEL with $(basename "$prompt_file")"
    fi
    echo ""
  done
  
elif [ "$MODE" = "--prompt" ]; then
  PROMPT_FILE=$VALUE
  
  # Check if prompt file exists
  if [ ! -f "$PROMPT_FILE" ]; then
    echo "Error: Prompt file '$PROMPT_FILE' not found"
    echo "Available prompts:"
    find prompts -name "*.txt" -type f | sort | sed 's/^/  /'
    exit 1
  fi
  
  # Get all available models from ollama
  MODELS=$(ollama list | grep -v "NAME" | awk '{print $1}')
  
  if [ -z "$MODELS" ]; then
    echo "No models found in ollama"
    exit 1
  fi
  
  echo "Running prompt $PROMPT_FILE with all models"
  echo "Found $(echo "$MODELS" | wc -l) models"
  echo ""
  
  for model in $MODELS; do
    echo "Running: $(basename "$PROMPT_FILE") with $model"
    echo "----------------------------------------"
    
    # Check if script requires sudo and we're not root
    if [ "$EUID" -ne 0 ]; then
      echo "Attempting to run with sudo..."
      sudo ./scripts/single-benchmark.sh "$model" "$PROMPT_FILE"
    else
      ./scripts/single-benchmark.sh "$model" "$PROMPT_FILE"
    fi
    
    if [ $? -eq 0 ]; then
      echo "✓ Completed: $(basename "$PROMPT_FILE") with $model"
    else
      echo "✗ Failed: $(basename "$PROMPT_FILE") with $model"
    fi
    echo ""
  done
  
else
  echo "Error: Invalid mode. Use --model or --prompt"
  exit 1
fi

echo "================================"
echo "Batch benchmark run complete!"

# Generate visualizations if data exists
if [ -d "results" ] && [ "$(find results -name "benchmark_data.json" | wc -l)" -gt 0 ]; then
  echo ""
  echo "Generating visualizations..."
  if command -v python3 &> /dev/null; then
    if [ -f "./scripts/visualize_results.py" ]; then
      python3 ./scripts/visualize_results.py
    else
      echo "Visualization script not found at ./scripts/visualize_results.py"
    fi
  else
    echo "Python3 not found. Install Python to generate visualizations."
  fi
fi

echo ""
echo "All results stored in the results/ directory"
echo "Run 'python3 scripts/visualize_results.py' to create plots"
