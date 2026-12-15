# VODKA-LowEnd

Experimental CPU tuning build kit for [upstream VODKA v0.7.5](https://github.com/skuza-oss/vodka/tree/v0.7.5). No game content is included.

## Build

Open [Actions](https://github.com/takagiginjo/VODKA-LowEnd/actions), choose **VODKA 0.7.5 CPU Enhanced** and run the workflow if a push build is not already running. Select skylake for compatible Intel CPUs or x86-64-v3 for a generic comparison. The workflow fetches upstream, applies guarded source edits, runs focused tests, and packages the portable Windows runtime using the upstream packaging script and fat LTO.

## Test

Download the artifact of a successful run. Extract the nested vodka-win64.zip into a separate folder and copy CPU-Test.ps1 next to vodka-launcher.exe. Close the existing launcher and game.

```powershell
powershell -ExecutionPolicy Bypass -File .\CPU-Test.ps1 -Profile 5-3-2 -RequestedReserve
```

Set rendering threads to five manually. Compare against stock v0.7.5 on the same warmed route with frame generation off, and verify worker counts in runtime logs. Try 5-2-2 separately. No cache or save files are deleted by this script. Upstream may rebuild caches when needed.

The patch optionally retains the requested-only worker when background compilation is capped at one, preserves the admitted worker count and upstream memory-pressure handling, and refreshes worker priority after waking. The scheduler improvement targets compilation-related stalls; there is no guaranteed FPS gain. Skylake codegen can be neutral or worse. No PGO or streaming rewrite is included. Windows compilation and gameplay performance must be validated before use.
