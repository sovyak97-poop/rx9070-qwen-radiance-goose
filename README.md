# RX 9070 · Qwen · Radiance · Goose

Native Windows local LLM experiment using AMD RX 9070 (16 GB), 32 GB system RAM, Radiance HIP, DFlash2 and Goose Desktop.

## Reported results

- Earlier 20-prompt tuning experiment: 152.25 tokens/s mean generation with 5% expert pinning (reported summary, raw logs not included).
- Paired baseline replay: 134.1–141.9 tokens/s server decode; 127.14–136.30 tokens/s client end-to-end.
- Warm-cache baseline TTFT: 0.46–0.48 seconds.
- Server-advertised context: 204,296 tokens after requesting 393,216; full-length inference not validated. Goose example retains 131,072.
- Main provider configured for xhigh reasoning; actual forwarding still requires verification.

## Resources

- [Setup, optimization and troubleshooting guide](GUIDE.md)
- [Goose provider configuration example](examples/custom_radiance.json)
- [PowerShell endpoint and sample timing diagnostic](examples/check-radiance.ps1)
- [Hugging Face benchmark dataset](https://huggingface.co/datasets/xXxlangoxXx/rx9070-qwen-radiance-goose-benchmarks) — replay, reasoning and temperature CSVs, methodology and caveats.

## Quick check

```powershell
(Invoke-RestMethod http://127.0.0.1:8000/v1/models -TimeoutSec 10).data | Select-Object id,max_model_len,state
```

Use the guide with an existing compatible installation. Examples are not a complete installer. Benchmark numbers are reported single-workstation observations, not independently reproduced results or controlled cross-backend rankings. No model weights, private session histories, credentials or uninspected local agent implementation are included. Third-party assets remain subject to their own licenses.
