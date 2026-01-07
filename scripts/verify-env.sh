#!/bin/bash

# Environment Verification Script
# Run this to verify all prerequisites for Ollama + OpenCode

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Counters
PASS=0
FAIL=0
WARN=0

# Functions
print_header() {
    echo ""
    echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}  $1${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
}

print_check() {
    local status=$1
    local message=$2
    local extra=$3
    
    case $status in
        PASS)
            echo -e "  ${GREEN}✓${NC} $message"
            ((PASS++)) || true
            ;;
        FAIL)
            echo -e "  ${RED}✗${NC} $message"
            ((FAIL++)) || true
            ;;
        WARN)
            echo -e "  ${YELLOW}⚠${NC} $message"
            ((WARN++)) || true
            ;;
        INFO)
            echo -e "  ${BLUE}ℹ${NC} $message"
            ;;
    esac
    
    if [ -n "$extra" ]; then
        echo -e "    ${NC}$extra"
    fi
}

print_header "Ollama + OpenCode Environment Verification"

# 1. Check Operating System
print_header "1. Operating System"
OS_INFO=$(hostnamectl 2>/dev/null | grep "Operating System" | cut -d: -f2 | xargs)
if [ -n "$OS_INFO" ]; then
    print_check "PASS" "$OS_INFO"
else
    print_check "PASS" "Linux (unknown distribution)"
fi

# 2. Check NVIDIA Driver
echo ""
print_header "2. NVIDIA Driver"
if command -v nvidia-smi &> /dev/null; then
    DRIVER_VERSION=$(nvidia-smi 2>/dev/null | grep "Driver Version" | awk '{print $3}')
    GPU_NAME=$(nvidia-smi 2>/dev/null | grep -oP "GeForce RTX \d+" || nvidia-smi 2>/dev/null | grep "NVIDIA" | awk '{print $3, $4, $5}')
    
    if [ -n "$DRIVER_VERSION" ]; then
        print_check "PASS" "NVIDIA Driver" "Version $DRIVER_VERSION"
        if [ -n "$GPU_NAME" ]; then
            print_check "PASS" "GPU Detected" "$GPU_NAME"
        fi
    else
        print_check "FAIL" "NVIDIA Driver" "nvidia-smi returned no output"
    fi
else
    print_check "FAIL" "NVIDIA Driver" "Command 'nvidia-smi' not found"
    print_check "INFO" "Install with:" "sudo ubuntu-drivers autoinstall && sudo reboot"
fi

# 3. Check NVIDIA Container Toolkit
echo ""
print_header "3. NVIDIA Container Toolkit"
if command -v nvidia-container-toolkit &> /dev/null; then
    TOOLKIT_VERSION=$(nvidia-container-toolkit --version 2>/dev/null | head -1)
    if [ -n "$TOOLKIT_VERSION" ]; then
        print_check "PASS" "NVIDIA Container Toolkit" "$TOOLKIT_VERSION"
    else
        print_check "FAIL" "NVIDIA Container Toolkit" "Installed but version unknown"
    fi
else
    print_check "FAIL" "NVIDIA Container Toolkit" "Not installed"
    print_check "INFO" "Installation:"
    print_check "INFO" "curl -s -L https://nvidia.github.io/nvidia-container-runtime/gpgkey | sudo apt-key add -"
    print_check "INFO" "sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit"
    print_check "INFO" "sudo systemctl restart docker"
fi

# 4. Check Docker
echo ""
print_header "4. Docker"
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version 2>/dev/null)
    if [ -n "$DOCKER_VERSION" ]; then
        print_check "PASS" "Docker" "$DOCKER_VERSION"
    else
        print_check "FAIL" "Docker" "Version check failed"
    fi
    
    # Check Docker service
    if systemctl is-active --quiet docker 2>/dev/null; then
        print_check "PASS" "Docker Service" "Running"
    else
        print_check "WARN" "Docker Service" "Status unknown (may need sudo)"
    fi
else
    print_check "FAIL" "Docker" "Not installed"
fi

# 5. Check Docker Daemon Configuration
echo ""
print_header "5. Docker Runtime Configuration"
DAEMON_JSON="/etc/docker/daemon.json"
if [ -f "$DAEMON_JSON" ]; then
    if grep -q "nvidia" "$DAEMON_JSON" 2>/dev/null; then
        print_check "PASS" "NVIDIA Runtime" "Configured in $DAEMON_JSON"
    else
        print_check "FAIL" "NVIDIA Runtime" "Not configured in $DAEMON_JSON"
        print_check "INFO" "Add this to $DAEMON_JSON:"
        print_check "INFO" '{"runtimes": {"nvidia": {"args": [], "path": "nvidia-container-runtime"}}}'
    fi
else
    print_check "FAIL" "Docker daemon.json" "File not found"
fi

# 6. Test GPU Access via Docker
echo ""
print_header "6. GPU Access via Docker"
echo "  Testing GPU access with --gpus flag..."

if docker run --rm --gpus all ubuntu:22.04 nvidia-smi 2>/dev/null | grep -q "NVIDIA\|GeForce"; then
    print_check "PASS" "GPU Access" "Working with --gpus all"
else
    print_check "FAIL" "GPU Access" "Container cannot access GPU"
    print_check "INFO" "Try: sudo systemctl restart docker"
fi

# 7. Summary
echo ""
print_header "Summary"
echo -e "  ${GREEN}✓ Passed:${NC}    $PASS"
echo -e "  ${RED}✗ Failed:${NC}     $FAIL"
echo -e "  ${YELLOW}⚠ Warnings:${NC}  $WARN"
echo ""

if [ $FAIL -eq 0 ]; then
    if [ $WARN -eq 0 ]; then
        echo -e "${GREEN}✅ All checks passed! Environment is ready.${NC}"
        echo ""
        echo "Next steps:"
        echo "  1. ./scripts/ollama.sh start"
        echo "  2. ./scripts/ollama.sh pull phi3:3.8b"
        echo "  3. ./scripts/setup-opencode.sh"
        echo "  4. opencode"
    else
        echo -e "${YELLOW}⚠️  Environment is mostly ready with some warnings.${NC}"
        echo ""
        echo "Review warnings above for recommendations."
    fi
    exit 0
else
    echo -e "${RED}❌ Some checks failed. Please fix the issues above.${NC}"
    echo ""
    echo "Common fixes:"
    echo "  - Install NVIDIA Container Toolkit (see README.md)"
    echo "  - Configure Docker daemon.json (see README.md)"
    echo "  - Restart Docker: sudo systemctl restart docker"
    echo ""
    echo "For detailed instructions, see README.md or docs/TROUBLESHOOTING.md"
    exit 1
fi
