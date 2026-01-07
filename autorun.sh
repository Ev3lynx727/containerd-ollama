#!/bin/bash

# ============================================
# Ollama + OpenCode Auto-Run Script
# Reads configuration from environment variables
# Includes systemd service installation
# ============================================

set -e

# --- Configuration (from environment) ---
OLLAMA_MODEL="${OLLAMA_MODEL:-phi3:3.8b}"
OLLAMA_PORT="${OLLAMA_PORT:-11434}"
OLLAMA_COMPOSE_FILE="${OLLAMA_COMPOSE_FILE:-docker-compose.yml}"
OPENCODE_CONFIG="${OPENCODE_CONFIG:-$HOME/.config/opencode/opencode.json}"
PROJECT_CONFIG="${PROJECT_CONFIG:-./opencode.json}"
SERVICE_NAME="ollama"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m'

# --- Logging Functions ---
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${MAGENTA}[STEP]${NC} $1"
}

# --- Get Script Directory ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ============================================
# Phase 1: Prerequisites Check
# ============================================
check_prerequisites() {
    log_step "Checking prerequisites..."
    
    # Check NVIDIA Container Toolkit
    if ! command -v nvidia-container-toolkit &> /dev/null; then
        log_error "NVIDIA Container Toolkit not found"
        log_info "Install with:"
        log_info "  curl -s -L https://nvidia.github.io/nvidia-container-runtime/gpgkey | sudo apt-key add -"
        log_info "  sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit"
        log_info "  sudo systemctl restart docker"
        exit 1
    fi
    log_success "NVIDIA Container Toolkit installed"
    
    # Check Docker
    if ! docker info &> /dev/null; then
        log_error "Docker is not running"
        log_info "Start Docker with: sudo systemctl start docker"
        exit 1
    fi
    log_success "Docker is running"
    
    # Verify GPU access
    if ! docker run --rm --gpus all ubuntu:22.04 nvidia-smi &> /dev/null; then
        log_error "GPU not accessible in Docker"
        log_info "Check: cat /etc/docker/daemon.json"
        log_info "Should contain nvidia runtime configuration"
        exit 1
    fi
    log_success "GPU is accessible"
    
    log_success "All prerequisites OK"
}

# ============================================
# Phase 2: Container Management
# ============================================
start_containers() {
    log_step "Managing Ollama container..."
    
    cd "$SCRIPT_DIR"
    
    # Check if container exists
    if docker ps -a --format '{{.Names}}' | grep -q "^${SERVICE_NAME}$"; then
        # Container exists, check if running
        if docker ps --format '{{.Names}}' | grep -q "^${SERVICE_NAME}$"; then
            log_info "Container '$SERVICE_NAME' is already running"
            log_info "Restarting to apply changes..."
            docker compose -f "$OLLAMA_COMPOSE_FILE" restart
        else
            log_info "Container '$SERVICE_NAME' exists but not running"
            log_info "Starting container..."
            docker compose -f "$OLLAMA_COMPOSE_FILE" up -d
        fi
    else
        log_info "Container '$SERVICE_NAME' does not exist"
        log_info "Creating and starting container..."
        docker compose -f "$OLLAMA_COMPOSE_FILE" up -d
    fi
    
    # Wait for API to be ready
    log_info "Waiting for Ollama API..."
    local max_attempts=30
    local attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if curl -s http://localhost:$OLLAMA_PORT/api/version > /dev/null 2>&1; then
            log_success "Ollama API is ready at http://localhost:$OLLAMA_PORT"
            return 0
        fi
        attempt=$((attempt + 1))
        echo -n "."
        sleep 2
    done
    
    echo ""
    log_error "Ollama API failed to start within timeout"
    log_info "Check logs with: ./scripts/ollama.sh logs"
    exit 1
}

# ============================================
# Phase 3: Model Management
# ============================================
ensure_model() {
    log_step "Checking model: $OLLAMA_MODEL"
    
    # Check if model exists
    if docker exec "$SERVICE_NAME" ollama list 2>/dev/null | grep -q "$OLLAMA_MODEL"; then
        log_success "Model '$OLLAMA_MODEL' is already installed"
    else
        log_info "Pulling model '$OLLAMA_MODEL'..."
        docker exec "$SERVICE_NAME" ollama pull "$OLLAMA_MODEL"
        log_success "Model '$OLLAMA_MODEL' pulled successfully"
    fi
}

# ============================================
# Phase 4: OpenCode Configuration
# ============================================
configure_opencode() {
    log_step "Configuring OpenCode..."
    
    # Ensure config directory exists
    mkdir -p "$(dirname "$OPENCODE_CONFIG")"
    
    if [ -f "$PROJECT_CONFIG" ]; then
        if [ -f "$OPENCODE_CONFIG" ]; then
            # Check if different
            if ! diff -q "$PROJECT_CONFIG" "$OPENCODE_CONFIG" > /dev/null 2>&1; then
                cp "$PROJECT_CONFIG" "$OPENCODE_CONFIG"
                log_success "OpenCode configuration updated"
            else
                log_success "OpenCode configuration is already up-to-date"
            fi
        else
            cp "$PROJECT_CONFIG" "$OPENCODE_CONFIG"
            log_success "OpenCode configuration created"
        fi
    else
        log_warning "Project config not found: $PROJECT_CONFIG"
        log_info "Skipping OpenCode configuration"
    fi
}

# ============================================
# Phase 5: Status Report
# ============================================
show_status() {
    echo ""
    echo -e "${CYAN}═══════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}  Status Report${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════${NC}"
    echo ""
    
    echo -e "${BLUE}Container Status:${NC}"
    docker ps --filter "name=$SERVICE_NAME" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}\t{{.Image}}"
    echo ""
    
    echo -e "${BLUE}API Endpoint:${NC}  http://localhost:$OLLAMA_PORT"
    echo -e "${BLUE}Default Model:${NC}  $OLLAMA_MODEL"
    echo -e "${BLUE}OpenCode Config:${NC}  $OPENCODE_CONFIG"
    echo ""
    
    echo -e "${BLUE}Installed Models:${NC}"
    docker exec "$SERVICE_NAME" ollama list 2>/dev/null || echo "  Unable to list models"
    echo ""
    
    echo -e "${GREEN}✅ Ollama is ready!${NC}"
    echo ""
    echo -e "${BLUE}Next steps:${NC}"
    echo "  1. Start OpenCode:  opencode"
    echo "  2. Select model:    /models"
    echo "  3. Choose Ollama model"
    echo ""
}

# ============================================
# Systemd Service Installation
# ============================================
install_systemd_service() {
    log_step "Installing systemd service..."
    
    # Check if running as root
    if [ "$EUID" -ne 0 ]; then
        log_warning "Systemd service installation requires root privileges"
        log_info "Run with sudo: sudo ./autorun.sh --install-service"
        
        # Offer to run with sudo
        echo ""
        read -p "Run with sudo? [y/N] " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            sudo "$0" --install-service
            exit 0
        else
            log_info "Skipping systemd service installation"
            return 0
        fi
    fi
    
    # Create systemd service file
    log_info "Creating systemd service file: $SERVICE_FILE"
    
    cat > "$SERVICE_FILE" << EOF
[Unit]
Description=Ollama Local AI Model Server
Documentation=https://ollama.com/
After=docker.service
Requires=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=$(printf '%s' "$SCRIPT_DIR" | sed 's/ /\\ /g')
ExecStart=/bin/bash $(printf '%s' "$SCRIPT_DIR/autorun.sh" | sed 's/ /\\ /g')
ExecStop=$(printf '%s' "$SCRIPT_DIR/scripts/ollama.sh" | sed 's/ /\\ /g') stop
TimeoutStartSec=120
TimeoutStopSec=30

# Environment variables
Environment=OLLAMA_MODEL=$(printf '%s' "$OLLAMA_MODEL" | sed 's/ /\\ /g')
Environment=OLLAMA_PORT=$(printf '%s' "$OLLAMA_PORT" | sed 's/ /\\ /g')

[Install]
WantedBy=multi-user.target
EOF
    
    log_success "Systemd service file created"
    
    # Reload systemd
    log_info "Reloading systemd daemon..."
    systemctl daemon-reload
    
    # Enable service
    log_info "Enabling service for auto-start on boot..."
    systemctl enable "$SERVICE_NAME"
    
    log_success ""
    log_success "Systemd service installed successfully!"
    echo ""
    echo -e "${BLUE}Service Commands:${NC}"
    echo "  sudo systemctl status $SERVICE_NAME   # Check status"
    echo "  sudo systemctl start $SERVICE_NAME    # Start now"
    echo "  sudo systemctl stop $SERVICE_NAME     # Stop"
    echo "  sudo systemctl restart $SERVICE_NAME  # Restart"
    echo "  sudo systemctl disable $SERVICE_NAME  # Disable auto-start"
    echo ""
}

# ============================================
# Show Help
# ============================================
show_help() {
    echo -e "${CYAN}═══════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}  Ollama + OpenCode Auto-Run Script${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════${NC}"
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --install-service    Install systemd service for auto-start on boot"
    echo "  --help, -h           Show this help message"
    echo ""
    echo "Environment Variables:"
    echo "  OLLAMA_MODEL         Model to pull/run (default: phi3:3.8b)"
    echo "  OLLAMA_PORT          API port (default: 11434)"
    echo "  OLLAMA_COMPOSE_FILE  Docker compose file (default: docker-compose.yml)"
    echo "  OPENCODE_CONFIG      OpenCode config path (default: ~/.config/opencode/opencode.json)"
    echo ""
    echo "Examples:"
    echo "  $0                                   # Run with defaults"
    echo "  OLLAMA_MODEL=llama3.2:3b $0         # Use custom model"
    echo "  sudo $0 --install-service            # Install systemd service"
    echo ""
    echo "Systemd Service Commands:"
    echo "  sudo systemctl status ollama         # Check status"
    echo "  sudo systemctl start ollama          # Start"
    echo "  sudo systemctl stop ollama           # Stop"
    echo "  sudo systemctl restart ollama        # Restart"
    echo "  sudo systemctl disable ollama        # Disable auto-start"
    echo ""
}

# ============================================
# Main
# ============================================
main() {
    # Handle arguments
    case "${1:-run}" in
        --install-service)
            install_systemd_service
            exit 0
            ;;
        --help|-h|--help)
            show_help
            exit 0
            ;;
        run|"")
            # Default: run the full sequence
            ;;
        *)
            log_error "Unknown option: $1"
            echo ""
            show_help
            exit 1
            ;;
    esac
    
    echo -e "${CYAN}═══════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}  Ollama + OpenCode Auto-Run${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════${NC}"
    echo ""
    
    echo -e "${BLUE}Configuration:${NC}"
    echo "  OLLAMA_MODEL:        $OLLAMA_MODEL"
    echo "  OLLAMA_PORT:         $OLLAMA_PORT"
    echo "  OLLAMA_COMPOSE_FILE: $OLLAMA_COMPOSE_FILE"
    echo "  PROJECT_CONFIG:      $PROJECT_CONFIG"
    echo "  OPENCODE_CONFIG:     $OPENCODE_CONFIG"
    echo ""
    
    # Run all phases
    check_prerequisites
    start_containers
    ensure_model
    configure_opencode
    show_status
}

main "$@"
