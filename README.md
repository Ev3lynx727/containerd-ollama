# Ollama + OpenCode Integration

A complete setup for running local AI models with OpenCode using Ollama containerized with GPU support.

## Overview

This project provides a ready-to-use configuration for running [Ollama](https://ollama.com/) as a Docker container with NVIDIA GPU support, integrated with [OpenCode](https://opencode.ai/) for local AI-assisted development.

### Key Features

- 🚀 **GPU-Accelerated**: Full NVIDIA GPU support for faster inference
- 🔧 **Containerized**: Docker-based deployment for reproducibility
- 📦 **Model Ready**: Pre-configured with recommended coding models
- 🔄 **Easy Management**: Built-in scripts for common operations
- 📝 **Well Documented**: Comprehensive documentation and guides

## Prerequisites

### Hardware Requirements

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| GPU | NVIDIA with 4GB VRAM | NVIDIA RTX 2050+ with 8GB+ VRAM |
| RAM | 8GB | 16GB+ |
| Storage | 10GB | 50GB+ SSD |
| CPU | x86_64 | x86_64 with 4+ cores |

### Software Requirements

- Docker Engine 20.10+
- Docker Compose v2+
- **NVIDIA Container Toolkit (REQUIRED for GPU)**
- NVIDIA GPU Driver 450.80+
- Python 3.8+ (for validation scripts)

### GPU Compatibility

This setup has been tested with:

- ✅ NVIDIA GeForce RTX 2050 (4GB)
- ✅ NVIDIA RTX 3060/4060/4070
- ✅ NVIDIA A100/V100 (data center GPUs)

---

## NVIDIA Container Toolkit (REQUIRED)

**IMPORTANT:** GPU support inside Docker containers REQUIRES the NVIDIA Container Toolkit to be installed and configured.

### What is NVIDIA Container Toolkit?

The NVIDIA Container Toolkit enables Docker containers to access NVIDIA GPUs with full performance. Without it, containers cannot use the GPU even if the driver is installed on the host.

### Your System Verification

Run these commands to verify your environment:

```bash
# 1. Check NVIDIA driver
nvidia-smi

# 2. Check NVIDIA Container Toolkit version
nvidia-container-toolkit --version

# 3. Check Docker runtime configuration
cat /etc/docker/daemon.json

# 4. Test GPU access inside container
docker run --rm --gpus all ubuntu:22.04 nvidia-smi
```

**Expected Results on Your System:**

| Check | Command | Expected Output |
|-------|---------|-----------------|
| Driver | `nvidia-smi` | Shows RTX 2050, 4GB VRAM, Driver 591.44 |
| Toolkit | `nvidia-container-toolkit --version` | Version 1.18.1+ |
| Docker Config | `cat /etc/docker/daemon.json` | Contains `"nvidia"` runtime |
| GPU Test | `docker run --rm --gpus all ubuntu:22.04 nvidia-smi` | Shows GPU info |

### Installation (If Not Already Installed)

If any verification step failed, install the NVIDIA Container Toolkit:

#### Ubuntu/Debian

```bash
# Step 1: Add NVIDIA package repository
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-container-runtime/gpgkey | \
  sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-container-runtime/$distribution/ \
  nvidia-container-runtime.list | sudo tee /etc/apt/sources.list.d/nvidia-container-runtime.list

# Step 2: Install NVIDIA Container Toolkit
sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit

# Step 3: Restart Docker daemon
sudo systemctl restart docker

# Step 4: Verify installation
nvidia-container-toolkit --version
```

#### Other Distributions

See the official installation guide:
- https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html

### Docker Runtime Configuration

Your `/etc/docker/daemon.json` should contain:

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

If this file is different, update it and restart Docker:

```bash
sudo nano /etc/docker/daemon.json
# Add the nvidia runtime configuration above
sudo systemctl restart docker
```

### VM Environment Considerations

If running in a virtual machine:

#### VMware
1. Enable GPU passthrough in VM settings
2. Add PCI device for NVIDIA GPU
3. Configure VM to use "NVIDIA Virtual GPU" or passthrough mode

#### VirtualBox
1. Enable 3D acceleration
2. Allocate sufficient video memory (minimum 4GB recommended)
3. Install Guest Additions

#### WSL2 (Windows)
1. Install NVIDIA driver on Windows (WSDDM version)
2. Install WSL2 backend for NVIDIA Container Toolkit
3. Use `nvidia-container-cli` in WSL2

#### Proxmox
1. Enable IOMMU
2. Configure GPU passthrough (pci_acs_override)
3. Add GPU as PCI device to VM

### Troubleshooting GPU Access

```bash
# Check if GPU is visible to container
docker run --rm --gpus all ubuntu:22.04 nvidia-smi

# If GPU not found, check:
# 1. Driver installation: nvidia-smi
# 2. Container Toolkit: nvidia-container-toolkit --version
# 3. Docker config: cat /etc/docker/daemon.json
# 4. Restart Docker: sudo systemctl restart docker
```

---

## Systemd Service (Auto-Start on Boot)

Install a systemd service to automatically start Ollama when your system boots.

### Install Service

```bash
# Run with sudo to install systemd service
sudo ./autorun.sh --install-service
```

This will:
- Create systemd service file at `/etc/systemd/system/ollama.service`
- Enable the service for auto-start on boot
- Start Ollama immediately

### Service Commands

```bash
# Check status
sudo systemctl status ollama

# Start manually
sudo systemctl start ollama

# Stop
sudo systemctl stop ollama

# Restart
sudo systemctl restart ollama

# Disable auto-start (keep service installed)
sudo systemctl disable ollama

# Remove service completely
sudo systemctl disable ollama
sudo rm /etc/systemd/system/ollama.service
sudo systemctl daemon-reload
```

### Environment Variables for Service

Edit `/etc/systemd/system/ollama.service` or create an environment file:

```bash
# Create environment file
sudo nano /etc/systemd/system/ollama.service.d/ollama.conf

# Add:
[Service]
Environment=OLLAMA_MODEL=llama3.2:3b
Environment=OLLAMA_PORT=11434

# Reload and restart
sudo systemctl daemon-reload
sudo systemctl restart ollama
```

---

## Troubleshooting

### GPU Not Detected in Container

```bash
# Check 1: NVIDIA driver
nvidia-smi

# Check 2: Container Toolkit
nvidia-container-toolkit --version

# Check 3: Docker runtime
cat /etc/docker/daemon.json

# Check 4: Test GPU access
docker run --rm --gpus all ubuntu:22.04 nvidia-smi
```

See [docs/TROUBLESHOOTING.md](./docs/TROUBLESHOOTING.md) for more solutions.

### Ollama API Not Accessible

```bash
# Check container status
./scripts/ollama.sh status

# View logs
./scripts/ollama.sh logs

# Restart container
./scripts/ollama.sh restart
```

### Model Not Working

```bash
# Check if model is pulled
./scripts/ollama.sh list

# Re-pull if needed
./scripts/ollama.sh pull phi3:3.8b
```

### OpenCode Not Connecting

```bash
# Verify config
./scripts/setup-opencode.sh

# Check OpenCode config
cat ~/.config/opencode/opencode.json

# Test API
curl http://localhost:11434/api/version
```

See [docs/TROUBLESHOOTING.md](./docs/TROUBLESHOOTING.md) for more solutions.

## API Reference

### Ollama REST API

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/api/version` | GET | Get Ollama version |
| `/api/tags` | GET | List installed models |
| `/api/generate` | POST | Generate text |
| `/api/chat` | POST | Chat completion |
| `/api/embed` | POST | Generate embeddings |

### OpenAI Compatibility

Ollama provides OpenAI-compatible API at `/v1`:

```bash
# List models
curl http://localhost:11434/v1/models

# Chat completion
curl http://localhost:11434/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "llama3.2:3b",
    "messages": [{"role": "user", "content": "Hello!"}]
  }'
```

## Security Considerations

- **Local Only**: All processing happens locally - no data leaves your machine
- **No Authentication**: Ollama API has no auth by default (safe for local use)
- **Network Isolation**: Container uses bridge network by default
- **Volume Security**: Model data stored in Docker volume

## Performance Tips

1. **Use GPU**: Always run with GPU support for best performance
2. **Model Size**: Match model size to your VRAM (4GB VRAM = 2-3B models)
3. **Context Length**: Adjust `limit.context` based on your needs
4. **Keep Alive**: Set `OLLAMA_KEEP_ALIVE` to avoid model reloads

## Maintenance

### Update Ollama

```bash
# Pull latest image
docker compose pull ollama

# Restart container
./scripts/ollama.sh restart
```

### Clean Up Models

```bash
# SSH into container
docker exec -it ollama /bin/bash

# Remove unused models
ollama rm <model-name>

# Exit
exit
```

### Backup Models

```bash
# Backup volume
docker run --rm -v ollama_data:/data -v $(pwd):/backup alpine tar czf /backup/ollama-backup.tar.gz -C /data .
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## License

This project is open source and available under the MIT License.

## Acknowledgments

- [Ollama](https://ollama.com/) - Local AI model runner
- [OpenCode](https://opencode.ai/) - AI-powered code editor
- [NVIDIA](https://nvidia.com/) - GPU support

---

**Questions or Issues?**

- Check [docs/TROUBLESHOOTING.md](./docs/TROUBLESHOOTING.md)
- Run `./scripts/verify-env.sh` to diagnose environment issues
- Open an issue on GitHub
- Join the OpenCode Discord
