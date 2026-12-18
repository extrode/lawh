# 018 — On-device LLM research

Date: 2026-12-18. Scope: A) OS built-in model vs B) our own small model via llama.cpp in a helper process.
No GUI work was done. Facts carry a URL. "unverified (from memory)" = not fetched (knowledge cutoff June 2026, so may be stale).

## 1. A — OS built-in models

### macOS: Apple Foundation Models framework

| Item | Finding | Source |
|---|---|---|
| Model | ~3B params, KV-cache sharing, 2-bit QAT, tuned for Apple silicon | https://machinelearning.apple.com/research/apple-foundation-models-tech-report-2025 (2026-12-18) |
| Context | Pretrained on sequences up to 65K tokens. API window: 4,096 tokens (OS 26.0), unverified (from memory) | https://machinelearning.apple.com/research/apple-foundation-models-2025-updates (2026-12-18) |
| Languages | "designed to support 15 languages". Arabic not confirmed in fetched text; unverified (from memory: Arabic was added in 2026 releases) | same |
| Features | Swift-centric API with guided generation (`@Generable`), constrained tool calling, LoRA adapter fine-tuning; image+text input | tech-report URL above |
| Framework summary | "language understanding, structured output, and tool calling" | https://developer.apple.com/tutorials/data/documentation/foundationmodels.json (2026-12-18) |
| Hardware / OS | Apple Intelligence-capable devices (M-series Mac, A17 Pro+ iPhone) on macOS 26+; Apple Intelligence must be enabled; off in some regions (e.g. mainland China); user must opt in. unverified (from memory) | https://developer.apple.com/documentation/foundationmodels (not fetched) |
| Swift only? | Yes, Swift API. No C API. We need a Swift/ObjC shim (`@objc` wrapper exposing C functions), unverified (from memory) | — |
| Weak spots | Not a world-knowledge or code model. Apple says use it for summarizing, extraction, classification, short generation. Safety guardrails refuse some prompts (`guardrailViolation`). Small window. unverified (from memory) | — |
| Adapters | Rank-32 LoRA, trained with Apple's adapter toolkit, must be retrained per OS model version. unverified (from memory) | — |
| Cost | Free, no download by us, OS-managed. Model shared across apps | — |

### Windows

| Item | Finding | Source |
|---|---|---|
| Phi Silica | Local model via Windows AI APIs in Windows App SDK. NPU on Copilot+ PCs; also GPU (NVIDIA RTX 30+, AMD RX 9060+, 6+ GB VRAM) on non-Copilot+ Windows 11, but the GPU path needs an Insider build and Developer Mode | https://learn.microsoft.com/en-us/windows/ai/apis/phi-silica (2026-12-18) |
| Status | **Being replaced by "Aion Instruct"**; sideload package for testing and LoRA retraining. Not available in China. Downloads several GB via Windows Update | same |
| NPU only | Prompt compression and speculative decoding work on NPU, not GPU. LoRA must be trained in the cloud (Fine-Tuning Kit) | same |
| CPU | Phi Silica unsupported on CPU | https://learn.microsoft.com/en-us/windows/ai/apis/ (2026-12-18) |
| API shape | C#/C++ WinRT (Windows App SDK). Reachable from C via COM/WinRT shim | same |
| Languages / context | Not found in fetched text. unverified (from memory: English-first, small window) | — |
| Windows ML, Foundry Local | Windows ML runs our own ONNX models. Foundry Local is a separate local runtime, unverified (from memory); not fetched. Both mean shipping a model, so they are B-like | https://github.com/microsoft/Foundry-Local (fetch failed) |

### Linux and Chrome

- Linux: no OS model. Falls to B.
- Chrome Prompt API (Gemini Nano): Windows 10/11, macOS 13+, Linux, ChromeOS Chromebook Plus. Needs 22 GB free disk, >4 GB VRAM or 16 GB RAM + 4 cores. Offline after download; no data sent. Browser-only, so not usable from a native app. Reference only. https://developer.chrome.com/docs/ai/prompt-api (2026-12-18)

**Verdict on A:** three different APIs, three availability rules, Windows model in flux, no Linux. Quality is unspecified and varies by OS. Fine as an optional "free" backend on macOS; cannot be the only path.

## 2. B — our own model through llama.cpp

### Models ≤ 4B

GGUF Q4_K_M size from HF API (2026-12-18), URL `https://huggingface.co/api/models/<repo>?blobs=true`. Where Q4_K_M was missing from the listing, Q8_0 is shown and marked.

| Model | License | GGUF | Context | Arabic / langs | Source |
|---|---|---|---|---|---|
| Qwen3-0.6B | Apache-2.0 | Q8_0 639 MB (Q4 ≈ 400 MB, est.) | 32K | 100+ langs | Qwen/Qwen3-0.6B-GGUF |
| Qwen3-1.7B | Apache-2.0 | Q8_0 1,834 MB (Q4 ≈ 1.1 GB, est.) | 32K | 100+ langs | Qwen/Qwen3-1.7B-GGUF |
| Qwen3-4B | Apache-2.0 | **2,497 MB** | 32K native, 131K YaRN | 100+ langs and dialects; strong translation claim | Qwen/Qwen3-4B(-GGUF) |
| Qwen2.5-Coder-0.5B | Apache-2.0 | 491 MB | 32K | code; weak Arabic | Qwen/Qwen2.5-Coder-0.5B-Instruct-GGUF |
| Qwen2.5-Coder-1.5B | Apache-2.0 | 1,117 MB | 32K | code; weak Arabic | Qwen/Qwen2.5-Coder-1.5B(-Instruct-GGUF) |
| Gemma 3 270M | Gemma terms | 253 MB | 32K, unverified (from memory) | English-first | unsloth/gemma-3-270m-it-GGUF |
| Gemma 3 1B | Gemma terms | 806 MB | 32K, unverified | 140+ langs for 4B+; 1B is weaker, unverified | unsloth/gemma-3-1b-it-GGUF |
| Gemma 3 4B | Gemma terms | 2,490 MB (+851 MB mmproj for vision) | 128K, unverified | 140+ langs, unverified | unsloth/gemma-3-4b-it-GGUF |
| Gemma 3n E2B | Gemma terms | 3,027 MB | 32K, unverified | multilingual, unverified | unsloth/gemma-3n-E2B-it-GGUF |
| Phi-4-mini (3.8B) | **MIT** | 2,492 MB | 128K, unverified | trained "primarily on English"; other languages worse | microsoft/Phi-4-mini-instruct |
| SmolLM3-3B | Apache-2.0 | 1,915 MB | 64K trained, 128K YaRN | 6 langs (no Arabic in the core 6); Arabic seen with fewer tokens, Belebele Arabic ≈ 40 | HuggingFaceTB/SmolLM3-3B |
| Llama 3.2 1B | Llama 3.2 community (not OSI) | 808 MB | 128K, unverified | official langs exclude Arabic, unverified | bartowski/Llama-3.2-1B-Instruct-GGUF |
| Llama 3.2 3B | Llama 3.2 community | 2,019 MB | 128K, unverified | same | bartowski/Llama-3.2-3B-Instruct-GGUF |
| Granite 4.0 Micro (3B) | **Apache-2.0** | 2,100 MB | not checked | **Arabic listed** (12 langs) | ibm-granite/granite-4.0-micro |
| LFM2-1.2B | LFM 1.0 (custom, "other") | 731 MB | 32K | **Arabic listed** (8 langs) | LiquidAI/LFM2-1.2B |

Fetched model cards: huggingface.co/<repo>/raw/main/README.md (2026-12-18). Gemma card is gated (fetch failed), so Gemma context/languages are from memory.

FIM: Qwen2.5-Coder uses `<|fim_prefix|> <|fim_suffix|> <|fim_middle|>`; llama.cpp exposes it as `/infill`. Base model (not Instruct) is best for FIM. unverified (from memory; the README fetched did not list the tokens). Nothing else ≤4B above is a documented FIM model, except Gemma-family CodeGemma 2B (unverified).

### Speed (llama.cpp)

Source: ggml-org/llama.cpp discussion 4167, Llama-2 7B Q4_0, build 8e672ef (Nov 2023, old): https://github.com/ggml-org/llama.cpp/discussions/4167 (2026-12-18). t/s:

| Chip (GPU cores) | PP 512 | TG 128 |
|---|---|---|
| M1 (7–8) | 108–117 | 14 |
| M2 (10) | 180 | 22 |
| M3 (10) | 187 | 21 |
| M4 (10) | 222 | 24 |
| M1 Pro (16) | 266 | 36 |
| M4 Pro (20) | 440 | 51 |
| M4 Max (40) | 886 | 83 |

Estimate (ours, not measured): a 4B Q4_K_M is ~0.55× the bytes of 7B Q4_0, and TG is memory-bound, so about 1.6–1.8× faster: ~35–40 t/s on base M1–M4, 60–80 t/s on Pro. A 1.5B model: ~70–110 t/s on base chips. 4B first token for a 500-token prompt: ~1.5–3 s on a base chip. Newer llama.cpp builds are faster (M2 Ultra TG 94→125 across later builds, same page).

x86 CPU-only laptops: **no fetched data.** unverified (from memory): 4B Q4_K_M ≈ 5–12 t/s TG on 8-core AVX2; PP 30–100 t/s. 1.5B ≈ 15–30 t/s. Plan to benchmark with `llama-bench` on our own reference machines before promising anything.

### Embeddings and vision

| Model | License | GGUF | Notes |
|---|---|---|---|
| multilingual-e5-small | MIT, unverified | ~120 MB (est.) | multilingual (~100 langs), 512 tokens; needs "query:/passage:" prefixes. https://huggingface.co/intfloat/multilingual-e5-small |
| EmbeddingGemma-300M | Gemma terms (gated) | Q8_0 334 MB | https://huggingface.co/api/models/google/embeddinggemma-300m; 100+ langs, 2K ctx, unverified |
| bge-m3 | MIT | ~1.2 GB (not listed in fetch; est.) | 568M, 8K ctx, strong multilingual, heavier. CompendiumLabs/bge-m3-gguf |
| SmolVLM-256M | Apache-2.0 | Q8_0 175 MB + mmproj 104 MB | ggml-org/SmolVLM-256M-Instruct-GGUF |
| SmolVLM-500M | Apache-2.0 | Q8_0 437 MB + mmproj 109 MB | ggml-org/SmolVLM-500M-Instruct-GGUF. English-centric captions, unverified |

## 3. Capability table

| Capability | A: OS model | B: llama.cpp + our model |
|---|---|---|
| Offline | Yes (after OS download) | Yes (after our download) |
| Privacy | On-device | On-device |
| Download size | 0 for us (OS-managed; several GB on Windows) | 0.5–2.5 GB per model, ours to host |
| RAM | Shared, OS-managed, ~1–2 GB (unverified) | 1.5–3.5 GB for 1.5–4B Q4 + KV; unloadable on idle |
| First-token latency | Good on Apple silicon/NPU; no numbers | 0.3–3 s depending on prompt/chip (est. above) |
| Structured output | Apple: `@Generable` guided generation (constrained decoding). Windows: none confirmed | GBNF grammar and JSON schema → grammar (llama.cpp `grammar`, `json_schema`) |
| FIM completion | No | Yes with Qwen2.5-Coder base (`/infill`) |
| Embeddings | Apple NLEmbedding (sentence embeddings), unverified; none on Windows | Yes (e5-small, EmbeddingGemma, bge-m3) |
| Vision | Apple model takes images (tech report); Windows OCR API only | SmolVLM / Gemma 3 4B + mmproj |
| Arabic quality | Unclear; Apple lists 15 langs (Arabic unconfirmed); Windows unknown | Qwen3, Granite 4, LFM2 list Arabic; verify with our own eval |
| Fine-tuning / adapters | Apple LoRA per OS version; Windows cloud-trained LoRA, model being replaced | Any LoRA via llama.cpp (`--lora`); we control versions |
| Platform coverage | macOS 26 w/ Apple Intelligence only; Windows Copilot+/RTX; no Linux | All three, same behavior |
| Behavior stability | Changes with OS updates; guardrails refuse some prompts | Pinned by file hash |
| License fit | N/A (OS terms) | Prefer Apache/MIT: Qwen3, Qwen2.5-Coder, Granite 4, SmolLM3, Phi-4-mini(MIT), SmolVLM, bge-m3(MIT). Avoid Gemma terms, Llama community, LFM custom |

## 4. Recommendations

Default: **B** as the baseline (same on all OSes, FIM, grammar-constrained, Arabic-capable). **A** as an optional backend on macOS for chat/structured tasks when available, behind the same interface.

Model picks: FIM → Qwen2.5-Coder-1.5B base (0.5B for slow CPUs). Chat and structured → Qwen3-4B (or 1.7B on weak machines) or Granite 4.0 Micro (Apache, Arabic listed). Embeddings → multilingual-e5-small first; bge-m3 if quality demands. Vision → SmolVLM-500M.

### Midad

| Feature | Pick | Why |
|---|---|---|
| Inline completion | **B** | Only FIM option; 1.5B Coder, cancel on keystroke |
| Explain selection | B (A optional on macOS) | Needs code knowledge; 4B better than 3B Apple model on code (unverified) |
| Commit message | A or B | Short summarization of a diff; Apple model fits; 1.7B enough |
| Regex from words | **B** | Grammar-constrain output to one regex string, user previews matches |
| Translate comments | B (Qwen3-4B) | Arabic coverage; A uncertain |
| Summarize a log | A or B | Window limits: Apple small; chunk and map-reduce on either |
| Re-rank LSP completions | **B** | Embeddings or short scoring prompt; must be under ~100 ms, so use e5-small, not chat |

### Dalil

| Feature | Pick | Why |
|---|---|---|
| Plain-language filter/sort → typed query | B (A optional via `@Generable`) | Grammar from the column schema; output is a typed query AST, validated before use |
| Column type detection | **None first**: rules on sampled values. LLM/embeddings only for ambiguous ones | 1M rows; deterministic is faster and testable |
| Summaries | A or B | Send stats and a sample, never raw rows |

### Lawh in general

| Feature | Pick | Why |
|---|---|---|
| Command palette with intent | **B** embeddings (e5-small) + optional LLM reranker | Fast, offline, works on all OSes; multilingual |
| Translation drafts | B (Qwen3-4B) | Arabic; user edits |
| Image descriptions | B (SmolVLM-500M) | Alt-text drafts; mark as machine-generated; A where macOS supports images |

## 5. Design notes

- **One interface per capability**, backend-agnostic, in the C API: `chat` (messages → text, optional schema/grammar, streaming, cancel), `infill` (prefix, suffix → text), `embed` (texts → vectors), `vision` (image + prompt → text). Each reports `available()`, model id, and languages. Apple/Windows backends implement only what they can.
- **llama.cpp in a helper process** (`llama-server` or our own thin binary): crash isolation, memory freed on exit, UI never blocks, no GPL/ABI issues in the main binary (llama.cpp is MIT). Talk over a local socket or stdio with a version handshake. Start lazily; kill after idle timeout. Budget RAM and refuse to load if low.
- **Model proposes, the user applies.** Output is a suggestion: diff, ghost text, preview of the filter. Nothing is run or written without an explicit user action. Structured results are validated against the schema/column list before display. Mark machine-generated text.
- Model files: optional download, hash-pinned, per-feature opt-in, shown size and license before download. Cache in the user data dir.
- Evaluate before shipping: Arabic prompts per feature, `llama-bench` on a reference x86 laptop, FIM accept-rate.
- Open: Apple Arabic support, API window size, Windows Aion Instruct details, x86 CPU numbers — all need verification.
