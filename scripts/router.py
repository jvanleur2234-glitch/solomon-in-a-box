#!/usr/bin/env python3
"""
Solomon Model Router — Decides which model to use based on task type.
Uses NVIDIA NIM for cloud models, Ollama for local fallback.

Usage:
    python3 router.py "your task here"
    python3 router.py --model gemma-3-12b-it "quick task"
"""
import os, json, subprocess, sys

NVIDIA_API_KEY = None
NIM_BASE = "https://integrate.api.nvidia.com/v1"

def get_nim_key():
    global NVIDIA_API_KEY
    if NVIDIA_API_KEY:
        return NVIDIA_API_KEY
    key_file = os.path.expanduser("~/.solomon/config/nvidia_nim.key")
    if os.path.exists(key_file):
        with open(key_file) as f:
            NVIDIA_API_KEY = f.read().strip()
        return NVIDIA_API_KEY
    # Try env var
    NVIDIA_API_KEY = os.environ.get("NVIDIA_API_KEY", "")
    return NVIDIA_API_KEY

MODEL_MAP = {
    # Fast / daily tasks
    "quick":      "google/gemma-3-12b-it",
    "simple":     "google/gemma-3-12b-it",
    "fast":       "google/gemma-3-12b-it",
    "remind":     "google/gemma-3-12b-it",
    "schedule":   "google/gemma-3-12b-it",
    "todo":       "google/gemma-3-12b-it",
    "list":       "google/gemma-3-12b-it",
    "summary":    "google/gemma-3-12b-it",
    # Research / deep thinking
    "research":   "meta/llama-3.3-70b-instruct",
    "analyze":    "meta/llama-3.3-70b-instruct",
    "deep":       "meta/llama-3.3-70b-instruct",
    "report":     "meta/llama-3.3-70b-instruct",
    "write":      "meta/llama-3.3-70b-instruct",
    "essay":      "meta/llama-3.3-70b-instruct",
    # Coding
    "code":       "qwen/qwen2.5-coder-32b-instruct",
    "coding":     "qwen/qwen2.5-coder-32b-instruct",
    "program":    "qwen/qwen2.5-coder-32b-instruct",
    "debug":      "qwen/qwen2.5-coder-32b-instruct",
    "fix":        "qwen/qwen2.5-coder-32b-instruct",
    # Vision
    "vision":     "meta/llama-3.2-11b-vision-instruct",
    "image":      "meta/llama-3.2-11b-vision-instruct",
    "photo":      "meta/llama-3.2-11b-vision-instruct",
    "screenshot": "meta/llama-3.2-11b-vision-instruct",
    "see":        "meta/llama-3.2-11b-vision-instruct",
    # Default
    "default":    "minimaxai/minimax-m2.7",
}

def route(task: str) -> str:
    """Route a task to the best model based on keywords."""
    t = task.lower()
    for keyword, model in MODEL_MAP.items():
        if keyword in t:
            return model
    return MODEL_MAP["default"]

def nim_call(model: str, messages: list, max_tokens: int = 1024) -> str:
    """Call NVIDIA NIM API."""
    key = get_nim_key()
    if not key:
        raise Exception("No NVIDIA API key found")
    payload = {"model": model, "messages": messages, "max_tokens": max_tokens}
    result = subprocess.run(
        ["curl", "-s", "-X", "POST", f"{NIM_BASE}/chat/completions",
         "-H", f"Authorization: Bearer {key}",
         "-H", "Content-Type: application/json",
         "-d", json.dumps(payload)],
        capture_output=True, text=True, timeout=120
    )
    try:
        data = json.loads(result.stdout)
        if "choices" in data:
            return data["choices"][0]["message"]["content"]
        elif "error" in data:
            raise Exception(data["error"].get("message", json.dumps(data["error"])))
    except json.JSONDecodeError:
        raise Exception(f"Invalid JSON from NIM: {result.stdout[:200]}")
    return result.stdout

def ollama_call(model: str, prompt: str) -> str:
    """Call local Ollama model as fallback."""
    # Map NIM models to Ollama equivalents
    ollama_map = {
        "meta/llama-3.3-70b-instruct": "llama3.2",
        "minimaxai/minimax-m2.7": "llama3.2",
        "google/gemma-3-12b-it": "gemma3",
        "qwen/qwen2.5-coder-32b-instruct": "qwen2.5-coder:32b",
        "meta/llama-3.2-11b-vision-instruct": "llama3.2-vision",
    }
    ollama_model = ollama_map.get(model, "llama3.2")
    result = subprocess.run(
        ["ollama", "run", ollama_model, prompt],
        capture_output=True, text=True, timeout=180
    )
    return result.stdout.strip()

def complete(task: str, model: str = None, system: str = None) -> str:
    """Main entry point — get AI response for a task."""
    if model is None:
        model = route(task)
    
    if system is None:
        system = (
            "You are Solomon, a relentless AI worker. "
            "Be concise, direct, and helpful. "
            "Execute the task and report results clearly."
        )
    
    messages = [
        {"role": "system", "content": system},
        {"role": "user", "content": task}
    ]
    
    # Try NIM
    try:
        return nim_call(model, messages)
    except Exception as e:
        print(f"[router] NIM failed: {e}", file=sys.stderr)
        print(f"[router] Falling back to Ollama...", file=sys.stderr)
        try:
            return ollama_call(model, task)
        except Exception as e2:
            return f"Error: NIM failed ({e}) and Ollama fallback also failed ({e2})"

def main():
    if len(sys.argv) < 2:
        print("Solomon Router — AI task router for NVIDIA NIM + Ollama")
        print("Usage: python3 router.py <task>")
        print("Usage: python3 router.py --model <model> <task>")
        print("\nModels available:")
        for cat, m in sorted(set((k, v) for d in [MODEL_MAP] for k, v in d.items() if k != "default")):
            print(f"  {m}")
        print(f"\nDefault: {MODEL_MAP['default']}")
        sys.exit(1)
    
    if sys.argv[1] == "--model":
        model = sys.argv[2]
        task = " ".join(sys.argv[3:]) if len(sys.argv) > 3 else "Hello"
    else:
        model = None
        task = " ".join(sys.argv[1:])
    
    response = complete(task, model=model)
    print(response)

if __name__ == "__main__":
    main()
