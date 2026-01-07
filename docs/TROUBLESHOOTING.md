# Troubleshooting Guide

Common issues and solutions for Ollama + OpenCode integration.

## Table of Contents

1. [Prerequisites Verification](#prerequisites-verification)
2. [GPU Issues](#gpu-issues)
3. [Container Issues](#container-issues)
4. [API Issues](#api-issues)
5. [Model Issues](#model-issues)
6. [OpenCode Issues](#opencode-issues)
7. [Performance Issues](#performance-issues)
8. [VM Environment Issues](#vm-environment-issues)

---

## Prerequisites Verification

Before troubleshooting specific issues, verify your environment is correctly set up.

### Quick Verification Checklist

Run this script to check all prerequisites:

```bash
./scripts/verify-env.sh
```

Or manually verify each component:

```bash
# 1. Check NVIDIA Driver
nvidia-smi

# Expected: Shows GPU name, VRAM, driver version
# Example output:
# +-----------------------------------------------------------------------------------------+
# | NVIDIA-SMI 590.44.01              Driver Version: 591.44         CUDA Version: 13.1     |
# | GPU Name                 Persistence-M | Bus-Id          Disp.A | Volatile Uncorr. ECC |
# +-----------------------------------------------------------------------------------------+
# |   0  NVIDIA GeForce RTX 2050        On | 00000000:01:00.0 Off |                  N/A |
# +-----------------------------------------------------------------------------------------+

# 2. Check NVIDIA Container Toolkit
nvidia-container-toolkit --version

# Expected: Version 1.18.1 or higher
# Example output:
# NVIDIA Container Runtime Hook version 1.18.1
# commit: efe99418ef87500dbe059cadc9ab418b2815b9d5

# 3. Check Docker Runtime Configuration
cat /etc/docker/daemon.json

# Expected: Contains nvidia runtime configuration
# Example:
# {
#   "runtimes": {
#     "nvidia": {
#       "args": [],
#       "path": "nvidia-container-runtime"
#     }
#   }
# }

# 4. Test GPU Access via Docker
docker run --rm --gpus all ubuntu:22.04 nvidia-smi

# Expected: Shows GPU info inside container
```

### Expected Results on Your System

| Check | Command | Expected Output |
|-------|---------|-----------------|
| Driver | `nvidia-smi` | RTX 2050, 4GB VRAM, Driver 591.44 |
| Toolkit | `nvidia-container-toolkit --version` | 1.18.1+ |
| Docker Config | `cat /etc/docker/daemon.json` | Contains nvidia runtime |
| GPU Test | `docker run --rm --gpus all ubuntu:22.04 nvidia-smi` | GPU info visible |

---

## GPU Issues

### GPU Not Detected in Container

**Symptom:**
```
ERROR: no supported GPU found
```
Or container shows 0 GPU devices.

**Solutions:**

#### Step 1: Verify NVIDIA Driver Installation

```bash
# Check if driver is installed
nvidia-smi

# If command fails, driver is not installed:
# nvidia-smi: command not found
```

**If driver not installed:**
```bash
# Ubuntu/Debian
sudo ubuntu-drivers autoinstall
sudo reboot

# Or install specific version
sudo apt install nvidia-driver-590
sudo reboot
```

#### Step 2: Install NVIDIA Container Toolkit

The Container Toolkit is REQUIRED for GPU access in containers.

```bash
# Ubuntu/Debian
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-container-runtime/gpgkey | \
  sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-container-runtime/$distribution/ \
  nvidia-container-runtime.list | sudo tee /etc/apt/sources.list.d/nvidia-container-runtime.list

sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit

# Restart Docker
sudo systemctl restart docker
```

**Verify installation:**
```bash
nvidia-container-toolkit --version
# Expected: 1.18.1 or higher
```

#### Step 3: Configure Docker Runtime

```bash
# Check current configuration
cat /etc/docker/daemon.json

# If missing nvidia runtime, edit the file:
sudo nano /etc/docker/daemon.json
```

Add or ensure this configuration:
```json
{
  "runtimes": {
    "nvidia": {
      "args": [],
      "path": "nvidia-container-runtime"
    }
  }
}
```

Then restart Docker:
```bash
sudo systemctl restart docker
```

#### Step 4: Verify GPU Detection

```bash
# Test GPU access
docker run --rm --gpus all ubuntu:22.04 nvidia-smi

# If still not working, try with explicit runtime:
docker run --rm --runtime nvidia ubuntu:22.04 nvidia-smi
```

#### Step 5: Check NVIDIA Driver Version

```bash
nvidia-smi | grep "Driver Version"
```

**Requirements:**
- Minimum: 450.80+
- Recommended: 520.0+
- Your system: 591.44 (✅)

### Out of Memory (OOM)

**Symptom:**
```
CUDA out of memory. Tried to allocate ...
Killed signal terminated program
```

**Solutions:**

#### 1. Use Smaller Model

```bash
# For 4GB VRAM, use these models:
./scripts/ollama.sh pull phi3:3.8b    # 2GB model
./scripts/ollama.sh pull gemma2:2b    # 2GB model

# Avoid models larger than 7B on 4GB VRAM
./scripts/ollama.sh pull llama2:7b    # 4GB model - may OOM
./scripts/ollama.sh pull llama2:13b   # 8GB model - WILL OOM
```

#### 2. Reduce Context Length

Edit `opencode.json`:
```json
{
  "models": {
    "phi3:3.8b": {
      "limit": {
        "context": 2048,
        "output": 1024
      }
    }
  }
}
```

#### 3. Check GPU Memory Usage

```bash
# Monitor GPU memory
nvidia-smi

# Or continuously monitor
watch -n 1 nvidia-smi
```

#### 4. Close Other GPU Applications

```bash
# List processes using GPU
nvidia-smi

# Kill unwanted processes if any
kill <PID>
```

#### 5. Force CPU Mode (Last Resort)

Edit `docker-compose.yml`:
```yaml
services:
  ollama:
    environment:
      - OLLAMA_GPU_LAYERS=0  # Force CPU inference
```

### Low GPU Utilization

**Symptom:**
```
GPU Utilization at 5-10%
Slow inference despite GPU being available
```

**Solutions:**

#### 1. Increase Parallel Requests

Edit `.env`:
```bash
OLLAMA_NUM_PARALLEL=4
```

#### 2. Use Appropriate Context Length

Longer context keeps GPU busier during inference.

#### 3. Check for Thermal Throttling

```bash
nvidia-smi
# Check Temperature column
# If above 80°C, GPU may be throttling

# Monitor temperature
watch -n 1 nvidia-smi
```

**Solutions for overheating:**
- Ensure proper cooling
- Clean dust from GPU
- Reduce ambient temperature

---

## Container Issues

### Container Fails to Start

**Symptom:**
```
Container exits immediately with code 1
```

**Solutions:**

#### 1. Check Logs

```bash
./scripts/ollama.sh logs
```

#### 2. Verify Port Availability

```bash
# Check if port 11434 is in use
netstat -tlnp | grep 11434

# If in use, find the process
lsof -i :11434

# Kill the process if needed
kill <PID>
```

#### 3. Check Volume Permissions

```bash
ls -la /var/lib/docker/volumes/
```

#### 4. Check Docker Service

```bash
# Restart Docker
sudo systemctl restart docker

# Check Docker status
systemctl status docker
```

### Container Exits After Start

**Symptom:**
```
Container runs for a few seconds then exits
```

**Solutions:**

#### 1. Check Health

```bash
./scripts/ollama.sh logs
```

#### 2. Remove and Recreate

```bash
./scripts/ollama.sh stop
docker volume rm ollama_ollama_data
./scripts/ollama.sh start
```

#### 3. Check Resource Limits

```bash
docker stats
```

---

## API Issues

### API Not Accessible

**Symptom:**
```
curl: connection refused
```

**Solutions:**

#### 1. Check Container Status

```bash
./scripts/ollama.sh status
```

#### 2. Verify Port Mapping

```bash
docker ps | grep ollama
# Should show: 0.0.0.0:11434->11434/tcp
```

#### 3. Check Firewall

```bash
# Check UFW status
sudo ufw status

# Allow port 11434 if needed
sudo ufw allow 11434
```

#### 4. Test Local Connection

```bash
# From host
curl http://localhost:11434/api/version

# From container
docker exec ollama curl http://localhost:11434/api/version
```

### API Returns 404

**Symptom:**
```
404 Not Found
```

**Solutions:**

#### 1. Use Correct Endpoints

```bash
# Correct endpoints:
http://localhost:11434/api/version
http://localhost:11434/api/tags
http://localhost:11434/v1/models
```

#### 2. Wait for Container to Be Ready

```bash
./scripts/ollama.sh restart
sleep 10
curl http://localhost:11434/api/version
```

---

## Model Issues

### Model Not Found

**Symptom:**
```
model not found
```

**Solutions:**

#### 1. List Installed Models

```bash
./scripts/ollama.sh list
```

#### 2. Pull Model

```bash
./scripts/ollama.sh pull phi3:3.8b
```

#### 3. Use Exact Model Name

```bash
# Correct:
./scripts/ollama.sh pull llama3.2:3b

# Incorrect (will fail):
./scripts/ollama.sh pull llama3.2
./scripts/ollama.sh pull llama-3.2
```

### Model Download Fails

**Symptom:**
```
failed to pull model
```

**Solutions:**

#### 1. Check Network

```bash
# Test internet connectivity
curl -I https://ollama.com
```

#### 2. Retry

```bash
./scripts/ollama.sh pull phi3:3.8b
```

#### 3. Use Different Network

Some corporate networks block model downloads.

#### 4. Manual Download

```bash
docker exec ollama ollama pull phi3:3.8b
```

### Model Too Large

**Symptom:**
```
insufficient memory
```

**Solutions:**

#### 1. Use Smaller Model

```bash
# For 4GB VRAM:
./scripts/ollama.sh pull phi3:3.8b    # 2GB
./scripts/ollama.sh pull gemma2:2b    # 2GB

# For 8GB VRAM:
./scripts/ollama.sh pull llama3.2:3b  # 2GB
./scripts/ollama.sh pull deepseek-coder:6.7b  # 4GB
```

#### 2. CPU Offload

Edit `docker-compose.yml`:
```yaml
environment:
  - OLLAMA_GPU_LAYERS=0  # Force CPU inference
```

---

## OpenCode Issues

### Model Not Showing in /models

**Symptom:**
Ollama models don't appear in OpenCode model list.

**Solutions:**

#### 1. Verify Config

```bash
cat ~/.config/opencode/opencode.json
```

#### 2. Restart OpenCode

Close and reopen OpenCode.

#### 3. Check JSON Validity

```bash
python3 -m json.tool ~/.config/opencode/opencode.json
```

#### 4. Run Setup Again

```bash
./scripts/setup-opencode.sh
```

### OpenCode Can't Connect to Ollama

**Symptom:**
```
Connection refused to localhost:11434
```

**Solutions:**

#### 1. Check Ollama Status

```bash
./scripts/ollama.sh status
```

#### 2. Verify Base URL

Ensure `baseURL` in config:
```json
{
  "provider": {
    "ollama": {
      "options": {
        "baseURL": "http://localhost:11434/v1"
      }
    }
  }
}
```

### Slow Responses

**Symptom:**
Responses take 30+ seconds.

**Solutions:**

#### 1. Check GPU Usage

```bash
nvidia-smi
```

#### 2. Ensure GPU Access

Container must have GPU access.

#### 3. Use Smaller Model

```bash
./scripts/ollama.sh pull phi3:3.8b
```

---

## Performance Issues

### High Latency

**Solutions:**

#### 1. Use GPU

```bash
nvidia-smi
# Check Processes column
```

#### 2. Optimize Model

- Use smaller models
- Reduce context window
- Limit output tokens

#### 3. Check System Load

```bash
htop
```

### Memory Leaks

**Symptom:**
System RAM slowly fills up.

**Solutions:**

#### 1. Restart Ollama Periodically

```bash
./scripts/ollama.sh restart
```

#### 2. Limit Loaded Models

Edit `.env`:
```bash
OLLAMA_MAX_LOADED_MODELS=1
```

#### 3. Weekly Restart (Cron)

```bash
# Add to crontab
crontab -e

# Add line:
0 3 * * 0 cd /home/ev3lynx/containerd-ollama && ./scripts/ollama.sh restart
```

### Container Uses Too Much Disk

**Solutions:**

#### 1. List Model Sizes

```bash
docker exec ollama ollama list
```

#### 2. Remove Unused Models

```bash
docker exec ollama ollama rm model-name
```

#### 3. Prune System

```bash
docker system prune -a
```

---

## VM Environment Issues

### NVIDIA Driver Not Installed in VM

**Symptom:**
```
nvidia-smi: command not found
```

**Solutions:**

#### Ubuntu/Debian VM

```bash
# Method 1: Automatic detection
sudo ubuntu-drivers autoinstall
sudo reboot

# Method 2: Manual installation
sudo apt install nvidia-driver-590
sudo reboot
```

#### WSL2 (Windows Subsystem for Linux)

```bash
# 1. Install NVIDIA driver on Windows
# Download from NVIDIA website for WSL2

# 2. In WSL2, verify
nvidia-smi
```

#### Virtual Machine (VMware/VirtualBox/Proxmox)

1. Enable GPU passthrough in VM settings
2. Add NVIDIA GPU as PCI device
3. Configure VM for "passthrough" mode

### GPU Not Passed Through to VM

**Symptom:**
Container sees no GPU, host sees GPU.

**Solutions:**

#### VMware

1. VM Settings > Hardware > Add > PCI Device
2. Select NVIDIA GPU
3. Configure for passthrough

#### VirtualBox

1. Enable 3D acceleration
2. Allocate 4GB+ video memory
3. Install Guest Additions

#### Proxmox

1. Enable IOMMU in /etc/default/grub:
   ```
   GRUB_CMDLINE_LINUX_DEFAULT="quiet intel_iommu=on"
   ```
2. Update grub
3. Add GPU to VM as PCI device

### Docker GPU Flag Not Working

**Symptom:**
```
docker: Error response from daemon: could not select device driver "gpu".
```

**Solutions:**

#### 1. Install NVIDIA Container Toolkit

```bash
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-container-runtime/gpgkey | \
  sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-container-runtime/$distribution/ \
  nvidia-container-runtime.list | sudo tee /etc/apt/sources.list.d/nvidia-container-runtime.list

sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit
sudo systemctl restart docker
```

#### 2. Verify Docker Configuration

```bash
cat /etc/docker/daemon.json
```

Should contain:
```json
{
  "runtimes": {
    "nvidia": {
      "args": [],
      "path": "nvidia-container-runtime"
    }
  }
}
```

### Insufficient VRAM in VM

**Symptom:**
```
CUDA out of memory
```

**Solutions:**

#### 1. Allocate More VRAM

**VirtualBox:**
- VM Settings > Display > Video Memory: 4GB+
- Enable 3D acceleration

**VMware:**
- VM Settings > Video Card > Specify custom settings
- Total video memory: 4GB+

**Proxmox:**
- VM Hardware > Video: qxl
- Ensure host has enough VRAM

#### 2. Use Smaller Models

```bash
# For 4GB VRAM:
./scripts/ollama.sh pull phi3:3.8b
./scripts/ollama.sh pull gemma2:2b
```

### WSL2 Specific Issues

**Symptom:**
GPU works in Windows but not in WSL2.

**Solutions:**

#### 1. Install NVIDIA Driver for WSL2

Download and install from NVIDIA website:
- Search for "NVIDIA Driver WSL2-Ubuntu"
- Install .deb package

#### 2. Install NVIDIA Container Toolkit for WSL2

```bash
# In WSL2
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-container-runtime/gpgkey | \
  sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-container-runtime/$distribution/ \
  nvidia-container-runtime.list | sudo tee /etc/apt/sources.list.d/nvidia-container-runtime.list

sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit
sudo systemctl restart docker
```

#### 3. Verify GPU in WSL2

```bash
nvidia-smi
docker run --rm --gpus all ubuntu:22.04 nvidia-smi
```

---

## Getting More Help

### Diagnostic Commands

```bash
# Full system check
./scripts/verify-env.sh

# Container status
./scripts/ollama.sh status

# GPU status
nvidia-smi

# Docker system
docker system df

# Container logs
./scripts/ollama.sh logs
```

### Collect Debug Info

```bash
# Create debug report
cat > debug-info.txt << EOF
Date: $(date)
Docker Version: $(docker --version)
NVIDIA Driver: $(nvidia-smi 2>&1 | head -3)
NVIDIA Container Toolkit: $(nvidia-container-toolkit --version 2>&1)
Docker Daemon Config: $(cat /etc/docker/daemon.json 2>&1)
Container Status: $(docker ps | grep ollama)
API Status: $(curl -s http://localhost:11434/api/version || echo "Not accessible")
EOF
```

### Useful Links

- [NVIDIA Container Toolkit Docs](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/)
- [Ollama Documentation](https://ollama.com/docs)
- [OpenCode Documentation](https://opencode.ai/docs/)
- [OpenCode Discord](https://opencode.ai/discord)

---

## Emergency Recovery

### Full Reset

```bash
# Stop and remove container
./scripts/ollama.sh stop
docker rm ollama

# Remove volumes
docker volume rm ollama_ollama_data

# Remove configurations
rm -rf ~/.config/opencode/opencode.json

# Start fresh
./scripts/ollama.sh start
./scripts/setup-opencode.sh
```

### Last Resort

```bash
# Nuclear option - removes everything
docker stop ollama
docker rm ollama
docker volume prune -f
docker system prune -af

# Then start over
./scripts/ollama.sh start
```
