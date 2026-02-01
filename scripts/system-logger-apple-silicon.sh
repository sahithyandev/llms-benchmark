#!/bin/bash

sudo powermetrics --samplers cpu_power,gpu_power,thermal \
  --interval 2000 > logs/powermetrics.log

