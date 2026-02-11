#!/bin/bash

OUTPUT_FILE=$1
if [ -z "$OUTPUT_FILE" ]; then
  OUTPUT_FILE="logs/powermetrics_$(date +%Y%m%d_%H%M%S).log"
fi

# Check if powermetrics is available
if ! command -v powermetrics >/dev/null 2>&1; then
  echo "powermetrics not found. Installing..."
  echo "This script requires powermetrics which is part of XCode Command Line Tools."
  echo "Please install with: xcode-select --install"
  exit 1
fi

# Create a wrapper script to run powermetrics with sudo only
WRAPPER_SCRIPT="/tmp/powermetrics_wrapper_$$.sh"
cat > "$WRAPPER_SCRIPT" << 'EOF'
#!/bin/bash
# This script will be called with sudo
powermetrics --samplers cpu_power,gpu_power,thermal -i 2000 > "$1" 2>/dev/null &
echo $!
EOF

chmod +x "$WRAPPER_SCRIPT"

# Run powermetrics with sudo, capturing the PID
echo "Starting powermetrics (requires sudo for power metrics access)..."
echo "You may be prompted for your password..."

# Use sudo to run the wrapper script
if sudo bash "$WRAPPER_SCRIPT" "$OUTPUT_FILE"; then
  # The wrapper script outputs the PID, capture it
  sleep 1  # Give powermetrics time to start
  echo "powermetrics started successfully"
else
  echo "Failed to start powermetrics. Falling back to basic monitoring..."
  rm -f "$WRAPPER_SCRIPT"
  
  # Fallback to basic monitoring without sudo
  if command -v iostat >/dev/null 2>&1; then
    echo "Using iostat for basic system monitoring (no sudo required)"
    iostat 2 10000 > "$OUTPUT_FILE" &
    IOSTAT_PID=$!
    echo "Started iostat monitoring (PID $IOSTAT_PID)"
  else
    echo "Using basic system stats logger (no sudo required)"
    while true; do
      echo "$(date): CPU: $(top -l 1 | grep "CPU usage" | awk '{print $3, $5}')" >> "$OUTPUT_FILE"
      sleep 2
    done &
  fi
fi

# Clean up wrapper script
rm -f "$WRAPPER_SCRIPT"

