# Ollama + OpenCode Project Overview
# containerd-ollama

## Project Summary

This project enables running local AI models with OpenCode using Ollama in a Docker container with GPU acceleration.

## Prerequisites Check

### Required: NVIDIA Container Toolkit

GPU support in Docker requires **NVIDIA Container Toolkit**. This is a mandatory prerequisite.

#### Quick Verification

Run this command to verify your environment:

```bash
./scripts/verify-env.sh
```

Or manually check each component:

```bash
# 1. Check NVIDIA driver
nvidia-smi

# 2. Check Container Toolkit
nvidia-container-toolkit --version

# 3. Check Docker runtime
cat /etc/docker/daemon.json

# 4. Test GPU in container
docker run --rm --gpus all ubuntu:22.04 nvidia-smi
```

#### Your System Status

| Component | Status | Details |
|-----------|--------|---------|
| NVIDIA Driver | ✅ | 591.44 |
| CUDA Version | ✅ | 13.1 |
| GPU | ✅ | RTX 2050 (4GB VRAM) |
| NVIDIA Container Toolkit | ✅ | 1.18.1 |
| Docker Runtime | ✅ | nvidia runtime configured |
| GPU via Docker | ✅ | Verified working |

#### If Any Check Fails

See `README.md` for installation instructions:
- **NVIDIA Container Toolkit**: Required for GPU access in containers
- **Docker Configuration**: `/etc/docker/daemon.json` must include nvidia runtime
- **VM Users**: Ensure GPU passthrough is enabled in your VM settings

---

## Quick Start

```bash
# 1. Navigate to project
cd containerd-ollama

# 2. Verify prerequisites (RECOMMENDED)
./scripts/verify-env.sh

# 3. Start Ollama
./scripts/ollama.sh start

# 4. Pull a model (for RTX 2050 - 4GB VRAM)
./scripts/ollama.sh pull phi3:3.8b

# 5. Configure OpenCode
./scripts/setup-opencode.sh

# 6. Use with OpenCode
opencode
/models  # Select Ollama model
```

## Files Created

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Ollama container configuration with GPU support |
| `opencode.json` | OpenCode provider configuration for Ollama |
| `.env.example` | Environment variables template |
| `autorun.sh` | One-click startup script with systemd support |
| `README.md` | Complete documentation |
| `MODEL.md` | Model recommendations by GPU |
| `scripts/ollama.sh` | Ollama container management |
| `scripts/setup-opencode.sh` | OpenCode configuration setup |
| `scripts/verify-env.sh` | Environment verification script |
| `scripts/ollama.service` | Systemd service file template |
| `docs/TROUBLESHOOTING.md` | Common issues and solutions |

## Commands

```bash
# Quick start (all-in-one)
./autorun.sh                           # Run full startup sequence

# Systemd service installation (requires root)
sudo ./autorun.sh --install-service    # Install for auto-start on boot

# Container management
./scripts/ollama.sh start              # Start container
./scripts/ollama.sh stop               # Stop container
./scripts/ollama.sh restart            # Restart container
./scripts/ollama.sh status             # Check status
./scripts/ollama.sh logs               # View logs

# Model management
./scripts/ollama.sh list               # List installed models
./scripts/ollama.sh pull <model>       # Pull a model

# OpenCode setup
./scripts/setup-opencode.sh            # Configure OpenCode

# Environment verification
./scripts/verify-env.sh                # Check all prerequisites
```

## Recommended Models by GPU

| GPU VRAM | Recommended Model | Size |
|----------|------------------|------|
| 4GB | `phi3:3.8b` | 2GB |
| 4GB | `gemma2:2b` | 2GB |
| 8GB | `llama3.2:3b` | 2GB |
| 8GB | `deepseek-coder:6.7b` | 4GB |
| 12GB+ | `llama2:7b` | 4GB |
| 12GB+ | `codellama:7b` | 4GB |

## Configuration Files

### OpenCode Config Location
```
~/.config/opencode/opencode.json
```

**Note**: Your existing MCP configurations have been preserved and merged with Ollama settings.

### Config Includes:
- ✅ All 17 MCP servers from your backup
- ✅ Ollama provider with 6 pre-configured models
- ✅ Default model: `phi3:3.8b`

## Current System Specs

- **GPU**: NVIDIA GeForce RTX 2050 (4GB VRAM)
- **CUDA**: Version 13.1
- **Driver**: 590.44.01
- **NVIDIA Container Toolkit**: 1.18.1
- **Docker**: Available and configured
- **Ollama Image**: `ollama/ollama:latest` (ready)

## Next Steps

1. ✅ Project files created
2. ✅ Documentation updated with NVIDIA Container Toolkit requirements
3. ✅ Run `./scripts/verify-env.sh` to verify prerequisites
4. ⬜ Quick start: `./autorun.sh` (all-in-one)
5. ⬜ Or manual: `./scripts/ollama.sh start`
6. ⬜ Pull model: `./scripts/ollama.sh pull phi3:3.8b`
7. ⬜ Configure OpenCode: `./scripts/setup-opencode.sh`
8. ⬜ Use with OpenCode: `opencode` then `/models`
9. ⬜ Install systemd (optional): `sudo ./autorun.sh --install-service`

## Documentation

- `README.md` - Full setup and usage guide with NVIDIA Container Toolkit prerequisites
- `MODEL.md` - Model recommendations by GPU
- `docs/TROUBLESHOOTING.md` - Comprehensive troubleshooting for GPU, VM, and container issues

## Support

- Run `./scripts/verify-env.sh` for quick diagnostics
- Check `./scripts/ollama.sh status` for container status
- See `docs/TROUBLESHOOTING.md` for detailed solutions
- OpenCode Discord: https://opencode.ai/discord
