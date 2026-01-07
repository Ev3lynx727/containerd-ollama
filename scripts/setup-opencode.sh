#!/bin/bash

# OpenCode + Ollama Setup Script
# This script configures OpenCode to use local Ollama models

set -e

# Configuration
OPENCODE_CONFIG="$HOME/.config/opencode/opencode.json"
OLLAMA_URL="http://localhost:11434/v1"
PROJECT_CONFIG="/home/ev3lynx/containerd-ollama/opencode.json"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check if Ollama is running
check_ollama() {
    log_info "Checking Ollama status..."
    if curl -s $OLLAMA_URL/models > /dev/null 2>&1; then
        log_success "Ollama is running and accessible."
        return 0
    else
        log_warning "Ollama is not accessible at $OLLAMA_URL"
        log_info "Please ensure Ollama container is running: cd containerd-ollama && ./scripts/ollama.sh start"
        return 1
    fi
}

# Create OpenCode config directory
setup_config_dir() {
    log_info "Setting up OpenCode config directory..."
    mkdir -p "$(dirname "$OPENCODE_CONFIG")"
}

# Create OpenCode config
create_config() {
    log_info "Creating OpenCode configuration..."
    
    # Use project config if available, otherwise use embedded config
    if [ -f "$PROJECT_CONFIG" ]; then
        log_info "Using project config: $PROJECT_CONFIG"
        cp "$PROJECT_CONFIG" "$OPENCODE_CONFIG"
    else
        cat > "$OPENCODE_CONFIG" << 'EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "ollama": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Ollama (Local)",
      "options": {
        "baseURL": "http://localhost:11434/v1",
        "apiKey": "ollama-no-key-required"
      },
      "models": {
        "phi3:3.8b": {
          "name": "Phi 3 (3.8B) - Microsoft",
          "limit": {
            "context": 4096,
            "output": 2048
          }
        },
        "gemma2:2b": {
          "name": "Gemma 2 (2B) - Google",
          "limit": {
            "context": 8192,
            "output": 4096
          }
        },
        "llama3.2:3b": {
          "name": "Llama 3.2 (3B) - Meta",
          "limit": {
            "context": 8192,
            "output": 4096
          }
        },
        "llama2:7b": {
          "name": "Llama 2 (7B) - Meta",
          "limit": {
            "context": 4096,
            "output": 2048
          }
        },
        "deepseek-coder:6.7b": {
          "name": "DeepSeek Coder (6.7B)",
          "limit": {
            "context": 4096,
            "output": 2048
          }
        }
      }
    }
  },
  "model": "phi3:3.8b"
}
EOF
    
    log_success "OpenCode configuration created at $OPENCODE_CONFIG"
}

# Verify configuration
verify_config() {
    log_info "Verifying OpenCode configuration..."
    
    if [ -f "$OPENCODE_CONFIG" ]; then
        log_success "Configuration file exists."
        
        # Validate JSON syntax
        if python3 -c "import json; json.load(open('$OPENCODE_CONFIG'))" 2>/dev/null; then
            log_success "Configuration JSON is valid."
        else
            log_warning "Configuration JSON may have syntax issues."
        fi
    else
        log_error "Configuration file not found."
    fi
}

# Show available models in Ollama
show_ollama_models() {
    log_info "Models available in Ollama:"
    curl -s $OLLAMA_URL/models 2>/dev/null | python3 -c "
import json, sys
data = json.load(sys.stdin)
models = data.get('models', [])
for m in models:
    print(f\"  - {m.get('name', 'unknown')}\")
" 2>/dev/null || echo "  Unable to fetch models"
}

# Main
main() {
    echo "=========================================="
    echo "  OpenCode + Ollama Setup"
    echo "=========================================="
    echo ""
    
    setup_config_dir
    
    if check_ollama; then
        create_config
        verify_config
        echo ""
        log_success "Setup complete!"
        echo ""
        log_info "Next steps:"
        echo "  1. Start OpenCode: opencode"
        echo "  2. Run /models to select Ollama model"
        echo "  3. Run /connect if prompted for credentials"
        echo ""
        log_info "To test Ollama integration:"
        echo "  curl -s $OLLAMA_URL/models"
        echo ""
        show_ollama_models
    else
        log_warning "Skipping configuration due to Ollama not running."
        log_info "After starting Ollama, run this script again."
    fi
}

main "$@"
