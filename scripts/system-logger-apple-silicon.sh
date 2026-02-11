#!/bin/bash

sudo powermetrics --samplers cpu_power,gpu_power,thermal -i 2000 > logs/powermetrics.log

