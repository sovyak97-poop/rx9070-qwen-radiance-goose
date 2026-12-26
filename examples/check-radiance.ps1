# Windows PowerShell 5.1-compatible. Read-only endpoint diagnostic.
# Optional -RunSample sends one non-streaming synthetic request.
param(
    [switch]$RunSample,
    [ValidateSet("none","minimal","low","high","xhigh")]
    [string]$ReasoningEffort = "none",
    [ValidateRange(1,8192)]
    [int]$MaxTokens = 512,
    [string]$Model = "Qwen/Qwen4-35B-A3B"
)
$ErrorActionPreference = "Stop"
$base = "http://127.0.0.1:8000"
$models = (Invoke-RestMethod "$base/v1/models" -TimeoutSec 10).data
$models | Select-Object id, max_model_len, state | Format-Table -AutoSize
if (-not $RunSample) { return }
if (-not ($models | Where-Object { $_.id -ceq $Model })) {
    throw "Requested model ID is not advertised by the endpoint."
}
$body = @{
    model = $Model
    messages = @(@{role="user"; content="Explain how a modern CPU works."})
    reasoning_effort = $ReasoningEffort
    max_tokens = $MaxTokens
    temperature = 0
    stream = $false
} | ConvertTo-Json -Depth 10
$sw = [Diagnostics.Stopwatch]::StartNew()
$r = Invoke-RestMethod -Uri "$base/v1/chat/completions" -Method Post -ContentType "application/json" -Body $body -TimeoutSec 300
$sw.Stop()
$n = $r.usage.completion_tokens
$rate = $null
if ($null -ne $n -and $sw.Elapsed.TotalSeconds -gt 0) {
    $rate = [math]::Round($n / $sw.Elapsed.TotalSeconds, 2)
}
[pscustomobject]@{
    Model = $Model
    ReasoningEffort = $ReasoningEffort
    InputTokens = $r.usage.prompt_tokens
    OutputTokens = $n
    Seconds = [math]::Round($sw.Elapsed.TotalSeconds, 3)
    EndToEndTokensPerSecond = $rate
    FinishReason = $r.choices[0].finish_reason
}
# Non-streaming timing is end-to-end only. Use the server log for TTFT/decode.
