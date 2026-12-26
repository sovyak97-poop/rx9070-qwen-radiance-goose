# Historical backend experiments — December 2026

Single RX 9070 16 GB, 32 GB RAM, native Windows. These are recovered historical observations, not a controlled comparison. Model artifacts and workloads differ. Summary-only figures are explicitly labeled; original logs are not bundled.

## llama.cpp Vulkan
Build b13579, 512 generated tokens, 8 threads in the reported benchmark configuration. Initial run: 30.0806 generation t/s, 16.9877 seconds, 10 prompt tokens, 1.1434 prompt t/s. Three subsequent runs: generation 31.82, 31.61, 31.56 t/s; prompt 54.50, 69.24, 66.88 t/s respectively. Mean generation 31.6633 t/s. HIP ~41 and HIP+MoE cache ~52 t/s were discussed but matching local measurements have not been recovered; do not treat them as measured results.

## Strata HIP
Heretic UD-IQ4_XS model; engine 0.1.89 Windows HIP. Historical configuration: context 131072, INT8 KV, resident 32768, prefill 4096, PCIe fraction 0.20, VRAM reserve 1536 MiB. MTP spec 2, reported five-run mean 119.782 t/s (113.40–124.15). Later tuning summaries: stock 118.302, 2670 MHz MTP 122.76, DFlash2 spec 6 mean 130.534 (125.13–132.68), spec 8 mean 122.454. Requested spec 10 was capped at 8 in launch output. These later aggregates are historical summaries, not independently rechecked raw runs.

DFlash2 observed flags (partial, not a complete command):
```
--max-context 131072 --kv int8 --kv-resident 32768 --prefill 4096 --pcie-frac 0.20 --draft dflash2 --spec 6 --draft-conf 0.35 --vram-reserve-mib 1536
```
Reported pinned arena cap 10 GiB. One startup reported 5,396/10,240 ranked expert pairs GPU-resident, 7.69 GiB pinned, 1.29 GiB KV pinned RAM, 16.25 GiB loaded at 2.27 GiB/s. A DFlash2 startup reported 507 MiB drafter VRAM, 2048 MiB conversation cache and SSD spill limit 32768 MiB; 1432 MiB VRAM free at load and 2030 MiB after expert cache. Earlier startup logs show 492 MiB free at request start and warn of possible WDDM paging. One earlier tool-heavy request logged 9783 prompt tokens at 756.3 t/s, 1461 generated at 39.1 t/s, 8/65 drafts accepted. This illustrates workload sensitivity, not a controlled MTP comparison.

## Radiance HIP
Historical 20-prompt tuning summaries (generation t/s): no expert profile 145.011; profile pin 0% 150.393; pin 5% 152.2495; pin 10% 151.9445; pin 20% 148.545. Other reported experiments: adaptive VRAM 512 MiB 147.2945; hybrid drafting off 151.8235; draft depth 0 148.147; fixed window 132.7635. Original Radiance baseline ~118.29. Exact raw trial series not recovered for these aggregates. No statistically significant advantage claimed for small differences. Expert profile training and evaluation prompts were not independently held out.

Reported favorable configuration: INT8 KV, expert tiered placement, one active sequence, host pool 8960 MiB, adaptive draft window, hybrid on, auto speculative tokens, expert pin top 0.05, vision tower RAM, ngram disk. At 131072 context, reported GPU KV 1.47 GiB; at requested 393216, actual API maximum 204296 and GPU KV 2.22 GiB. Later startup reported static 2.54 GiB, experts 6.46 GiB, host pool 9.68 GiB, ngram mapped disk 19.07 GiB, startup 13.4 s. Full context stress testing not established. Earlier reported host-to-card ~24 GB/s and reverse ~23.7 GB/s are runtime observations, not independent PCIe link validation.

## Unresolved
No validated equivalence of model quality across quantizations/backends; no full-context stress test at 204296; no verified dynamic resizing or multi-GPU pooling; no confirmed end-to-end automatic reasoning switching. The Heretic-to-Radiance conversion was not completed. Keep these separate from working configurations.

See the main GUIDE and Hugging Face replay, reasoning and temperature datasets for the later Goose experiments. No private logs, credentials, model weights or personal paths are included.
