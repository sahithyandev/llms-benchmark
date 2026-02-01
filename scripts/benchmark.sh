#!/bin/bash

MODELS=("mistral:7b-instruct-v0.2-q4_0" "qwen3:14b" "qwen3-coder:30b")
PROMPTS=("short.txt" "medium.txt" "long.txt" "code.txt" "logic.txt")

for model in "${MODELS[@]}"
do
  echo "===== Testing $model ====="

  for prompt in "${PROMPTS[@]}"
  do
    echo "Running $prompt"

    /usr/bin/time -l \
      OLLAMA_DEBUG=1 ollama run $model "$(cat prompts/$prompt)" \
      > results/$(echo $model | tr ':' '_')_${prompt}.txt \
      2> logs/$(echo $model | tr ':' '_')_${prompt}_stats.txt
  done
done

