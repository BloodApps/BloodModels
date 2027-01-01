import json
import os
import re
import subprocess
import modal

# The models are listed in models.json next to this file. MODEL_ID picks one, else "active":
# MODEL_ID=<id> modal deploy serve.py   (one Modal app per model)
CONFIG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "models.json")
FIELDS = {"id": str, "name": str, "app": str, "repo": str, "revision": str,
          "files": list, "gpu": str, "context": int, "scaledown": int}

def fail(problem):
    raise SystemExit(f"{CONFIG}: {problem}")

def selected_model():
    try:
        with open(CONFIG, encoding="utf-8") as file:
            config = json.load(file)
    except OSError as error:
        fail(f"cannot read the file ({error.strerror})")
    except ValueError as error:
        fail(f"invalid JSON ({error})")
    if not isinstance(config, dict) or not isinstance(config.get("active"), str):
        fail('expected an object with a string "active"')
    entries = config.get("models")
    if not isinstance(entries, list) or not entries:
        fail('"models" must be a non-empty list')
    by_id, apps, sources = {}, set(), {}
    for number, entry in enumerate(entries, 1):
        if not isinstance(entry, dict):
            fail(f"model {number} is not an object")
        for key, kind in FIELDS.items():
            value = entry.get(key)
            # type(), not isinstance(): true/false must not pass as an integer.
            if type(value) is not kind or value == "":
                fail(f'model {number}: "{key}" is missing or not a valid {kind.__name__}')
        if not entry["files"] or not all(isinstance(f, str) and f for f in entry["files"]):
            fail(f'model {number}: "files" must be a non-empty list of file paths')
        if entry["id"] in by_id:
            fail(f"duplicate id {entry['id']!r}")
        by_id[entry["id"]] = entry
        if entry["app"] in apps:
            fail(f"duplicate app {entry['app']!r}")
        apps.add(entry["app"])
        if entry["context"] <= 0:
            fail(f'model {number}: "context" must be greater than 0')
        if not 2 <= entry["scaledown"] <= 3600:  # Modal's limits
            fail(f'model {number}: "scaledown" must be between 2 and 3600')
        source = (entry["repo"], entry["revision"])
        for path in entry["files"]:
            # download() takes these as patterns, so they must be plain repo-relative paths.
            if {"", ".", ".."} & set(path.split("/")) or set("*?[]") & set(path):
                fail(f"model {number}: not a plain relative file path: {path!r}")
            # All models share the volume, so one path must always mean one file.
            if sources.setdefault(path, source) != source:
                fail(f"models with different repo or revision share the file {path!r}")
    if config["active"] not in by_id:
        fail(f'"active" names an unknown id {config["active"]!r}')
    wanted = os.environ.get("MODEL_ID") or config["active"]
    if wanted not in by_id:
        fail(f"MODEL_ID names an unknown id {wanted!r} (known: {', '.join(map(repr, by_id))})")
    return by_id[wanted]

# Modal imports this file again in the container, without models.json and MODEL_ID,
# so the selected settings travel there in an image variable.
if modal.is_local():
    model = selected_model()
    settings = {key: model[key] for key in FIELDS if key not in ("id", "name")}
    # Context size in tokens, shared by the four server slots. Coding agents need a lot of it.
    # Override when deploying: LLM_CONTEXT=65536 modal deploy serve.py
    settings["context"] = os.environ.get("LLM_CONTEXT") or str(settings["context"])
else:
    settings = json.loads(os.environ["SERVE_SETTINGS"])
IMAGE_ENV = {"SERVE_SETTINGS": json.dumps(settings)}

models = modal.Volume.from_name("modelle", create_if_missing=True)
# The llama.cpp image has no finished GPU code for some GPUs (T4, A100, H100, H200, B200, B300). The
# driver then compiles it on first use, which took minutes after every start. Kept here, it is
# compiled again only for a new GPU type, driver or llama.cpp version. Safe to delete: it fills again.
cuda_cache = modal.Volume.from_name("cuda-cache", create_if_missing=True)
CUDA_CACHE = "/cuda-cache"
app = modal.App(settings["app"])

download_image = modal.Image.debian_slim().uv_pip_install("huggingface_hub").env({
    "HF_HUB_DISABLE_PROGRESS_BARS": "1",
    **IMAGE_ENV,
})
# For models that need a Hugging Face account: MODEL_HF_TOKEN=... modal run serve.py::download
# The name is not HF_TOKEN, so that a token set for other tools does not get attached on deploy.
# Always one secret that is never empty: Modal wants as many in the container as here.
download_secret = modal.Secret.from_dict({
    "MODEL_DOWNLOAD": "1",
    "HF_TOKEN": os.environ.get("MODEL_HF_TOKEN") or None,  # None is left out
})
server_image = (
    modal.Image.from_registry("ghcr.io/ggml-org/llama.cpp:server-cuda", add_python="3.12")
    .entrypoint([])
    .env({
        "LD_LIBRARY_PATH": "/app:/usr/local/nvidia/lib64:/usr/local/nvidia/lib",
        **IMAGE_ENV,
    })
)

@app.function(image=download_image, volumes={"/models": models}, secrets=[download_secret], timeout=3600)
def download():
    from huggingface_hub import snapshot_download
    snapshot_download(settings["repo"], revision=settings["revision"], local_dir="/models",
                      allow_patterns=settings["files"])
    models.commit()

def cuda_cache_dir():
    # One folder per GPU type and driver, because another driver makes the compiled code invalid.
    try:
        gpu = subprocess.run(
            ["nvidia-smi", "--query-gpu=name,driver_version", "--format=csv,noheader"],
            capture_output=True, text=True, timeout=30, check=True).stdout.splitlines()[0]
    except (OSError, subprocess.SubprocessError, IndexError):
        gpu = "unknown"
    return os.path.join(CUDA_CACHE, re.sub(r"[^A-Za-z0-9.]+", "-", gpu).strip("-"))

def log_cuda_cache(when, path):
    # The driver keeps compiled code in .bin files: more at the stop than at the start means that it
    # compiled in between. Its index files appear even without that.
    files = [os.path.join(folder, name) for folder, _, names in os.walk(path)
             for name in names if name.endswith(".bin")]
    size = sum(os.path.getsize(file) for file in files if os.path.exists(file))
    print(f"CUDA cache at {when}: {path}, {len(files)} compiled files, {size / 2**20:.1f} MiB", flush=True)

@app.server(
    image=server_image,
    gpu=settings["gpu"],
    memory=32768,
    volumes={"/models": models, CUDA_CACHE: cuda_cache},
    secrets=[modal.Secret.from_name("vllm-key")],
    port=8000,
    routing_region="us-east",
    scaledown_window=settings["scaledown"],
    startup_timeout=900,
    target_concurrency=4,
    # Modal's proxy asks every request for a proxy token before it starts a container (the default
    # for servers). Never turn that off: anyone who knows the address could start the GPU.
    # The API key of llama-server is that same token, because clients send one Authorization header.
)
class Server:
    @modal.enter()
    def start(self):
        self.cache = cuda_cache_dir()
        log_cuda_cache("start", self.cache)
        self.process = subprocess.Popen([
            "/app/llama-server",
            "-m", f"/models/{settings['files'][0]}",
            "--host", "0.0.0.0", "--port", "8000",
            "--api-key", os.environ["VLLM_API_KEY"],
            "-ngl", "999", "-c", settings["context"], "--jinja",
        ], env={**os.environ, "CUDA_CACHE_PATH": self.cache})

    @modal.exit()
    def stop(self):
        self.process.terminate()
        log_cuda_cache("stop", self.cache)
