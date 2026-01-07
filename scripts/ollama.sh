#!/bin/bash

# Ollama Management Script
# Usage: ./ollama.sh [command] [options]

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
CONTAINER_NAME="ollama"
COMPOSE_FILE="docker-compose.yml"
DEFAULT_MODEL="phi3:3.8b"

# Functions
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

# Check if Docker is running
check_docker() {
    if ! docker info > /dev/null 2>&1; then
        log_error "Docker is not running. Please start Docker first."
        exit 1
    fi
}

# Check for NVIDIA GPU
check_gpu() {
    if command -v nvidia-smi &> /dev/null; then
        log_success "NVIDIA GPU detected:"
        nvidia-smi --query-gpu=name,memory.total --format=csv 2>/dev/null || echo "  Unable to query GPU details"
    else
        log_warning "No NVIDIA GPU detected. Ollama will run in CPU mode."
    fi
}

# Start Ollama container
start() {
    log_info "Starting Ollama container..."
    check_docker
    docker compose -f $COMPOSE_FILE up -d
    log_success "Ollama container started."
    
    # Wait for Ollama to be ready
    wait_for_ollama
}

# Stop Ollama container
stop() {
    log_info "Stopping Ollama container..."
    docker compose -f $COMPOSE_FILE down
    log_success "Ollama container stopped."
}

# Restart Ollama container
restart() {
    log_info "Restarting Ollama container..."
    docker compose -f $COMPOSE_FILE restart
    log_success "Ollama container restarted."
    wait_for_ollama
}

# Pull a model
pull() {
    local model=${1:-$DEFAULT_MODEL}
    log_info "Pulling model: $model"
    docker exec $CONTAINER_NAME ollama pull $model
    log_success "Model $model pulled successfully."
}

# List installed models
list_models() {
    log_info "Installed models:"
    docker exec $CONTAINER_NAME ollama list
}

# Show container logs
logs() {
    local lines=${1:-50}
    docker compose -f $COMPOSE_FILE logs --tail=$lines -f
}

# Check container status
status() {
    log_info "Container status:"
    docker ps -a | grep $CONTAINER_NAME
    
    if docker ps | grep -q $CONTAINER_NAME; then
        echo ""
        log_info "Testing API connection..."
        if curl -s http://localhost:11434/api/version > /dev/null; then
            log_success "Ollama API is accessible at http://localhost:11434"
            echo ""
            log_info "API Version:"
            curl -s http://localhost:11434/api/version | python3 -m json.tool 2>/dev/null || curl -s http://localhost:11434/api/version
        else
            log_warning "Ollama API is not accessible."
        fi
    fi
}

# Wait for Ollama to be ready
wait_for_ollama() {
    log_info "Waiting for Ollama to be ready..."
    local max_attempts=30
    local attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if curl -s http://localhost:11434/api/version > /dev/null 2>&1; then
            log_success "Ollama is ready!"
            return 0
        fi
        attempt=$((attempt + 1))
        sleep 2
    done
    
    log_error "Ollama failed to start within timeout."
    return 1
}

# Show help
help() {
    echo "Ollama Management Script"
    echo ""
    echo "Usage: ./ollama.sh [command] [options]"
    echo ""
    echo "Commands:"
    echo "  start           Start Ollama container"
    echo "  stop            Stop Ollama container"
    echo "  restart         Restart Ollama container"
    echo "  pull [model]    Pull a model (default: $DEFAULT_MODEL)"
    echo "  list            List installed models"
    echo "  logs [lines]    Show container logs (default: 50 lines)"
    echo "  status          Show container and API status"
    echo "  check           Check Docker, GPU, and all prerequisites"
    echo "  verify          Run full environment verification"
    echo "  help            Show this help message"
    echo ""
    echo "Examples:"
    echo "  ./ollama.sh start"
    echo "  ./ollama.sh pull llama3.2:3b"
    echo "  ./ollama.sh pull gemma2:2b"
    echo "  ./ollama.sh pull deepseek-coder:6.7b"
    echo "  ./ollama.sh status"
    echo "  ./ollama.sh check"
    echo "  ./ollama.sh verify"
}

# Check Docker and GPU
check() {
    check_docker
    log_success "Docker is running"
    check_gpu
    
    echo ""
    log_info "Running full environment verification..."
    echo ""
    
    # Call the verification script
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    "$SCRIPT_DIR/verify-env.sh"
}

# Main command handler
case "${1:-help}" in
    start) start ;;
    stop) stop ;;
    restart) restart ;;
    pull) pull "$2" ;;
    list) list_models ;;
    logs) logs "$2" ;;
    status) status ;;
    check) check ;;
    verify)
        SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
        "$SCRIPT_DIR/verify-env.sh"
        ;;
    help|--help|-h) help ;;
    *)
        log_error "Unknown command: $1"
        help
        exit 1
        ;;
esac
