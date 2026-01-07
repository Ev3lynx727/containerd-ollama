# Model Recommendations

This guide provides detailed recommendations for selecting the right Ollama model based on your hardware and use case.

## Quick Reference

### VRAM Requirements

| Model | Size | VRAM Required | Performance |
|-------|------|---------------|-------------|
| `phi3:3.8b` | 2GB | 4GB | ⚡⚡⚡⚡⚡ |
| `gemma2:2b` | 2GB | 4GB | ⚡⚡⚡⚡ |
| `llama3.2:3b` | 2GB | 4GB | ⚡⚡⚡⚡ |
| `deepseek-coder:6.7b` | 4GB | 8GB | ⚡⚡⚡ |
| `llama2:7b` | 4GB | 8GB | ⚡⚡⚡ |
| `codellama:7b` | 4GB | 8GB | ⚡⚡⚡ |

---

## What Model Should I Pull?

### Step 1: Check Your GPU VRAM

Run this command to check your GPU:

```bash
nvidia-smi
```

Look for the **Memory-Usage** section showing total VRAM.

### Step 2: Choose Your Model

Based on your VRAM, pull the recommended model:

#### For Low VRAM (4GB or less)

**Examples:** NVIDIA RTX 2050, GTX 1650, MX GPU

```bash
# Recommended: phi3:3.8b (fastest, best for coding)
./scripts/ollama.sh pull phi3:3.8b

# Alternative: gemma2:2b (efficient, multilingual)
./scripts/ollama.sh pull gemma2:2b
```

**Why these models?**
- `phi3:3.8b`: Microsoft's optimized model, excellent for code generation
- `gemma2:2b`: Google's efficient model, good for natural language tasks

#### For Medium VRAM (8GB)

**Examples:** NVIDIA RTX 3060, RTX 4060, RTX 3060 Ti

```bash
# Recommended: llama3.2:3b (latest Meta model, general purpose)
./scripts/ollama.sh pull llama3.2:3b

# Best for coding: deepseek-coder:6.7b (specialized for code)
./scripts/ollama.sh pull deepseek-coder:6.7b

# Alternative: phi3:3.8b (if you want speed)
./scripts/ollama.sh pull phi3:3.8b
```

**Why these models?**
- `llama3.2:3b`: Latest Meta model with excellent instruction following
- `deepseek-coder:6.7b`: Specialized for code, excellent understanding

#### For High VRAM (12GB+)

**Examples:** NVIDIA RTX 4070, RTX 4080, RTX 4090, A100, V100

```bash
# Best for coding: codellama:7b (Meta's coding specialist)
./scripts/ollama.sh pull codellama:7b

# General purpose: llama2:7b (well-rounded)
./scripts/ollama.sh pull llama2:7b

# Best code understanding: deepseek-coder:6.7b
./scripts/ollama.sh pull deepseek-coder:6.7b
```

**Why these models?**
- `codellama:7b`: Meta's model specifically trained for code
- `llama2:7b`: General purpose model with good all-around performance

---

### Step 3: Verify Your System

Run the verification script to confirm your setup:

```bash
./scripts/verify-env.sh
```

Expected output for RTX 2050:
```
✅ Passed:    8
❌ Failed:     0

✅ All checks passed! Environment is ready.
```

---

## GPU-Specific Recommendations

### NVIDIA RTX 2050 (4GB VRAM)

**Recommended Models:**

1. **`phi3:3.8b`** ⭐
   - Size: 2GB
   - Strengths: Fast inference, good code generation, Microsoft
   - Best for: General coding tasks, quick responses
   - Context: 4096 tokens
   - Command: `./scripts/ollama.sh pull phi3:3.8b`

2. **`gemma2:2b`**
   - Size: 2GB
   - Strengths: Google's efficient model, multilingual
   - Best for: Natural language tasks, documentation
   - Context: 8192 tokens
   - Command: `./scripts/ollama.sh pull gemma2:2b`

**Avoid:**
- `llama2:7b` (4GB model, will cause OOM)
- `codellama:7b` (4GB model, will cause OOM)
- Any 13B+ models

### NVIDIA RTX 3060/4060 (8GB VRAM)

**Recommended Models:**

1. **`llama3.2:3b`** ⭐
   - Size: 2GB
   - Strengths: Latest Meta model, excellent instruction following
   - Best for: General purpose, conversation, coding
   - Context: 8192 tokens
   - Command: `./scripts/ollama.sh pull llama3.2:3b`

2. **`deepseek-coder:6.7b`** ⭐
   - Size: 4GB
   - Strengths: Specialized for code, fills, debugging
   - Best for: Code generation, bug fixing, code review
   - Context: 4096 tokens
   - Command: `./scripts/ollama.sh pull deepseek-coder:6.7b`

3. **`phi3:3.8b`**
   - Size: 2GB
   - Strengths: Fast, reliable
   - Best for: Quick tasks, resource efficiency
   - Command: `./scripts/ollama.sh pull phi3:3.8b`

### NVIDIA RTX 4070+ (12GB+ VRAM)

**Recommended Models:**

1. **`llama2:7b`**
   - Size: 4GB
   - Strengths: General purpose, well-rounded
   - Best for: All-around coding tasks
   - Context: 4096 tokens
   - Command: `./scripts/ollama.sh pull llama2:7b`

2. **`codellama:7b`**
   - Size: 4GB
   - Strengths: Meta's coding specialist
   - Best for: Code generation, completion, explanation
   - Context: 4096 tokens
   - Command: `./scripts/ollama.sh pull codellama:7b`

3. **`deepseek-coder:6.7b`**
   - Size: 4GB
   - Strengths: Excellent code understanding
   - Best for: Complex debugging, refactoring
   - Command: `./scripts/ollama.sh pull deepseek-coder:6.7b`

---

## Use Case Recommendations

### Code Generation

| Priority | Model | Command | Why |
|----------|-------|---------|-----|
| 1st | `deepseek-coder:6.7b` | `./scripts/ollama.sh pull deepseek-coder:6.7b` | Specialized for code |
| 2nd | `codellama:7b` | `./scripts/ollama.sh pull codellama:7b` | Meta's coding model |
| 3rd | `llama3.2:3b` | `./scripts/ollama.sh pull llama3.2:3b` | General but capable |

### Code Completion

| Priority | Model | Command | Why |
|----------|-------|---------|-----|
| 1st | `codellama:7b` | `./scripts/ollama.sh pull codellama:7b` | Fast, trained on code |
| 2nd | `phi3:3.8b` | `./scripts/ollama.sh pull phi3:3.8b` | Fast inference |
| 3rd | `deepseek-coder:6.7b` | `./scripts/ollama.sh pull deepseek-coder:6.7b` | Context-aware |

### Bug Fixing/Debugging

| Priority | Model | Command | Why |
|----------|-------|---------|-----|
| 1st | `deepseek-coder:6.7b` | `./scripts/ollama.sh pull deepseek-coder:6.7b` | Excellent understanding |
| 2nd | `llama2:7b` | `./scripts/ollama.sh pull llama2:7b` | General reasoning |
| 3rd | `gemma2:2b` | `./scripts/ollama.sh pull gemma2:2b` | Efficient analysis |

### Documentation

| Priority | Model | Command | Why |
|----------|-------|---------|-----|
| 1st | `gemma2:2b` | `./scripts/ollama.sh pull gemma2:2b` | Multilingual, clear |
| 2nd | `llama3.2:3b` | `./scripts/ollama.sh pull llama3.2:3b` | Good writing quality |
| 3rd | `llama2:7b` | `./scripts/ollama.sh pull llama2:7b` | Detailed explanations |

### Learning/Explaining

| Priority | Model | Command | Why |
|----------|-------|---------|-----|
| 1st | `gemma2:2b` | `./scripts/ollama.sh pull gemma2:2b` | Clear explanations |
| 2nd | `llama3.2:3b` | `./scripts/ollama.sh pull llama3.2:3b` | Instruction following |
| 3rd | `phi3:3.8b` | `./scripts/ollama.sh pull phi3:3.8b` | Concise answers |

---

## Performance Benchmarks

### Inference Speed (tokens/second)

| Model | RTX 2050 | RTX 3060 | RTX 4070 |
|-------|----------|----------|----------|
| `phi3:3.8b` | 25-30 | 45-55 | 65-80 |
| `gemma2:2b` | 30-35 | 50-60 | 70-85 |
| `llama3.2:3b` | 20-25 | 40-50 | 60-75 |
| `deepseek-coder:6.7b` | 10-15 | 25-35 | 40-50 |
| `llama2:7b` | 8-12 | 20-28 | 35-45 |
| `codellama:7b` | 8-12 | 20-28 | 35-45 |

*Note: Actual speeds vary based on system load, temperature, and settings.*

---

## Installing Models

### Quick Install Commands

#### For Low VRAM (4GB)

```bash
./scripts/ollama.sh pull phi3:3.8b
./scripts/ollama.sh pull gemma2:2b
```

#### For Medium VRAM (8GB)

```bash
./scripts/ollama.sh pull llama3.2:3b
./scripts/ollama.sh pull deepseek-coder:6.7b
./scripts/ollama.sh pull phi3:3.8b
```

#### For High VRAM (12GB+)

```bash
./scripts/ollama.sh pull llama2:7b
./scripts/ollama.sh pull codellama:7b
./scripts/ollama.sh pull deepseek-coder:6.7b
```

---

## Updating OpenCode Config

After pulling a model, update `opencode.json`:

```json
{
  "provider": {
    "ollama": {
      "models": {
        "your-new-model:version": {
          "name": "Your New Model",
          "limit": {
            "context": 4096,
            "output": 2048
          }
        }
      }
    }
  }
}
```

---

## Troubleshooting Models

### Out of Memory (OOM)

- Reduce context length in `opencode.json`
- Use a smaller model
- Close other GPU applications

### Slow Inference

- Check GPU utilization with `nvidia-smi`
- Reduce model size
- Check for thermal throttling

### Poor Code Quality

- Try `deepseek-coder:6.7b` or `codellama:7b`
- Increase context window for complex tasks
- Provide more specific prompts

---

## Future Models to Watch

- `qwen2.5-coder` - Alibaba's coding model
- `starcoder2` - Microsoft's code model
- `command-r` - Cohere's instruction model

---

## Summary

| Your GPU | Recommended Model | Pull Command |
|----------|-------------------|--------------|
| RTX 2050 (4GB) | `phi3:3.8b` | `./scripts/ollama.sh pull phi3:3.8b` |
| RTX 2050 (4GB) | `gemma2:2b` | `./scripts/ollama.sh pull gemma2:2b` |
| RTX 3060/4060 (8GB) | `llama3.2:3b` | `./scripts/ollama.sh pull llama3.2:3b` |
| RTX 3060/4060 (8GB) | `deepseek-coder:6.7b` | `./scripts/ollama.sh pull deepseek-coder:6.7b` |
| RTX 4070+ (12GB+) | `llama2:7b` | `./scripts/ollama.sh pull llama2:7b` |
| RTX 4070+ (12GB+) | `codellama:7b` | `./scripts/ollama.sh pull codellama:7b` |

For coding tasks, `deepseek-coder:6.7b` is highly recommended regardless of GPU, as it offers excellent code understanding even at smaller sizes.
