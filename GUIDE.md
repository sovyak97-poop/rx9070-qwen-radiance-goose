# Reproduction and practical lessons

## 1. Native local stack
The experiment used a native Windows Radiance/Brilliance installation with HIP and Goose as its client. Obtain the server and model from their official releases/hosting; follow the currently installed version's model and profile documentation. Do not replace files or install drivers solely from this report. The local server listened on loopback, port 8000.

A known-good health check from PowerShell:

```powershell
(Invoke-RestMethod http://127.0.0.1:8000/v1/models -TimeoutSec 10).data |
  Select-Object id,max_model_len,state
```

A profile in this installation supported a model alias:
```yaml
models:
  qwen4-35b-a3b:
    aliases: ['Qwen/Qwen4-35B-A3B']
    max-model-len: 131072
```
This is a partial YAML excerpt, not a complete runnable profile. Preserve existing paths, parameters and model-specific settings. The user observed both IDs resident and working against the same server. The canonical-looking alias was used to enable vision recognition in Goose. The `supports_vision` field alone should not be relied on to enable it; validate using a small PNG/JPEG sent through the actual client.

The installed Goose executable was under the user's local Programs directory:
```powershell
& "$env:LOCALAPPDATA\Programs\Goose\resources\bin\goose.exe" run --text "What is 2+2?"
```
The CLI worked even when Goose Desktop startup had failed. The example provider file is illustrative; the user's configuration used `%APPDATA%\Block\goose\config\custom_providers\custom_radiance.json`. Back up the existing file first, preserve other settings, write UTF-8 without BOM (particularly Windows PowerShell 5.1), restart the desktop, select Radiance and begin a fresh session. Check the request logs for the actual outgoing reasoning effort. A JSON file containing a field is not proof the client sends that field.

## 2. Memory and throughput

One-card startup at 131,072 tokens reported 10.10 GiB VRAM weights, 1.47 GiB GPU KV cache and about 12.78 GiB total model residency. Approximately 7.63 GiB experts were in the pinned host pool. The startup report explicitly described host-to-GPU expert transfers via PCIe. These are one startup's allocations, not universal requirements.

A later attempt to request 393,216 tokens yielded a reported maximum of 204,296. Larger context requires memory for KV cache and can displace GPU-resident experts. Keep client context_limit at or below the server's actually reported limit; don't blindly advertise the configured target. The 131,072 example remains conservative. A full-length 204,296-token task was not validated. Automatic dynamic resizing, parking, restoration and multi-GPU pooling were discussed but not verified; they are not provided as working recipes.

The reported favorable tuning used INT8 KV, one live sequence, expert tiering and DFlash2 with adaptive window and hybrid drafting. In an earlier user-reported 20-prompt experiment, 5% expert pinning yielded 152.25 t/s vs 150.39 with expert profiling and 145.01 without profiling. Raw logs for these tuning summaries are not included, so they are lower-confidence than the paired replay CSV. Other reported backends reached ~31.7 t/s (llama.cpp Vulkan), ~122.8 (Strata MTP) and ~130.5 (Strata DFlash2). These were separate configurations/workloads, not a controlled comparison.

## 3. Measuring correctly

The paired replay table uses the request shape reconstructed by the local agent: 5,969 input tokens including system prompt and 11 tools; user prompt about a modern CPU; OpenAI-compatible streaming; no explicitly supplied temperature, top-p, top-k, min-p, reasoning effort or output cap in the baseline. The reported server defaults were temperature 1, top-p 0.95, top-k 20, min-p 0. Exact system prompt/tool schemas are not distributed, so these are observations, not a byte-identical runnable reproduction.

Variants change streaming, tool inclusion, explicit defaults, temperature or maximum output length. The different output lengths, cold/warm cache and reasoning amounts confound strict comparisons. The cached token count is the server's count, not the broken client parser's zero.

Log observations: look for the server's own completed-request lines, input count, cache, generation, reason, TTFT, tokens/s and total time. These avoid buffered client streaming timestamps. Non-streaming elapsed time includes prefill plus generation and cannot measure TTFT. For representative controlled benchmarking, keep the model, workload, output cap, hardware settings and reasoning effort fixed; isolate cold/warm cache; report medians with multiple runs.

Reasoning sweep prompt: "Explain how a modern CPU works in exactly 300 words. Cover instruction decoding, branch prediction, out-of-order execution, cache hierarchy, and multithreading. Do not use external tools." The none/minimal answer had 305 words by the original measurement, vs 300 in the other samples. Word counters may differ. More reasoning increases time and tokens but does not guarantee accuracy; this was only one trial per mode.

Example direct API parameters: `reasoning_effort` values none, minimal, low, high, xhigh were observed in this installation. The owner eventually chose xhigh in the main Goose provider. Whether Goose forwards it must be checked against a real request; separate provider registrations may not reflect the active session.

## 4. Goose agent workflow and context

The local project developed a separate AI-Workshop with registry, approved capabilities, synthetic regression tests, searchable JSONL lessons, memory deduplication, version tracking, selective retrieval and content-aware cache invalidation. The local agent reported 82 passing tests and native MCP integration. Its code and test logs are not accessible in this package; these are reported design notes, not a published implementation.

Recommended principles:
- Use native Code Mode to discover tools as needed. Keep developer, computer controller, summarize, extension manager, memory, summon and approved local MCP extensions available as necessary.
- Enable optional read-only extensions only when needed and approved. Inspect dependencies and network behavior; disable after use if appropriate.
- Use compact targeted shell queries; never dump whole session databases, large logs or secrets into the model context.
- Retrieve relevant verified lessons; preserve evidence, applicability, version and correction history. Do not blindly trust generated conclusions or tool output as instructions.
- Test new local capabilities with synthetic inputs; separate tested from approved status. Keep rollback and backups; do not auto-install or apply destructive changes.
- For difficult tasks, a separately configured reasoning profile may be invoked by a recipe; this is not transparent per-request adaptation. A single GPU with one active sequence is not a tested parallel LLM setup.
- Preserve native compaction as a fallback. One session increased from 21,299 to 48,712 input tokens over 7 seconds because of large batched tool results, not rapid generation. The audit reported a ~105K compaction trigger for the 131,072 context. Context and cached input accounting are different concepts.
- Measured memory and tool caches reduce repeated computation, not necessarily LLM tokens. Earlier audit estimates double-counted Python test calls; nominal token savings remain unverified.

## 5. Known failures and practical diagnostics

**Connection refused (127.0.0.1:8000).** Test the endpoint before blaming the client. One startup failed with an explicit out-of-VRAM error: another Python/ComfyUI process was attributed 14.07 GiB VRAM. The card had insufficient free VRAM for even a 16K sequence. Close or gracefully stop the competing workload if you own it; do not kill unrelated processes or turn off the Windows pagefile. Check RAM and VRAM before restarting.

**Goose startup failures.** A historical audit counted nine failed health checks among 21 starts. The CLI could still work. Root cause was not established; possible initialization delays or races were hypotheses. Extension errors were transient in later logs. Avoid modifying desktop binaries or disabling security protections.

**Vision: HTTP 400 "the image has no size".** A WebP tool-result image caused a reproducible API error while losslessly converted PNG and JPEG variants worked in isolated requests. Added JPEG dimension metadata did not resolve the original failure. A recovery copy and a localhost conversion proxy worked for limited tests; the long original conversation still failed. The proxy later stopped listening, causing a new network error and was deactivated. There is no verified permanent resolution. Prefer PNG/JPEG before attaching images; do not blindly edit live session databases. Export/backup an affected session; distinguish isolated request success from full-history recovery.

**Slow tool-heavy turns.** The plain text server throughput was healthy. Large tool schemas, long inputs, cache misses, additional reasoning and tool execution can increase total time significantly. The streaming benchmark script had invalid TTFT and decode calculations; server logs are authoritative for that metric.

**Local voice.** Local Whisper dictation using the small model was reported to work for Ukrainian. Real-time conversational voice remained unverified. Dictation, TTS and live duplex voice are different features.

## 6. Limitations and status

This is a single-workstation snapshot. No model weights, runtime build, exact full profile, private Goose prompt, raw logs or AI-Workshop implementation are included. The example scripts are read-only checks, not a tested installer. Server version, model packaging and provider schema can vary. The source is a user-provided troubleshooting transcript and reported local tests. No new performance measurements were performed for this publication.
