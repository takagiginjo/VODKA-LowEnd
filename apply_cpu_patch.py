#!/usr/bin/env python3
"""Apply the CPU patch only to matching VODKA v0.7.5 sources."""
from pathlib import Path
import sys

root = Path(sys.argv[1]).resolve()
changes = {
    'crates/larp-gpu/src/pipeline/make.rs': [
        ('fn worker_count() -> WorkerPlan {', '''// Keep the upstream requested-only lane alive when background work is capped.
fn retain_requested_workers(mut plan: WorkerPlan, requested: usize) -> WorkerPlan {
    plan.steady = plan.steady.max(requested.min(plan.initial));
    plan
}

fn worker_count() -> WorkerPlan {'''),
        ('    let plan = worker_plan(logical, ram_gib, asked, larp_shader::emit::host_is_amd(), avail_phys, in_world, recover);', '''    let plan = worker_plan(logical, ram_gib, asked, larp_shader::emit::host_is_amd(), avail_phys, in_world, recover);
    let plan = if std::env::var_os("LARP_REQUESTED_RESERVE").is_some_and(|v| v == "1") {
        retain_requested_workers(plan, in_world_requested_cap())
    } else {
        plan
    };'''),
        ('                        worker_makes(&p, asked, |p| p.make(prebind_on_worker));', '''                        // A worker can sleep across a loading/gameplay transition.
                        let bulk = bulk_building();
                        sync_worker_priority(bulk, &mut current_bulk);
                        if !bulk {
                            sync_driver_compiler_priority(false);
                        }
                        worker_makes(&p, asked, |p| p.make(prebind_on_worker));'''),
        ('    #[test]\n    fn worker_counts_scale_with_cpu_and_ram() {', '''    #[test]
    fn cpu_beta_requested_reserve_preserves_admission_limit() {
        let plan = WorkerPlan { steady: 1, initial: 2, spawn: 2 };
        assert_eq!(retain_requested_workers(plan, 2), WorkerPlan { steady: 2, initial: 2, spawn: 2 });
        assert_eq!(retain_requested_workers(plan, 3), WorkerPlan { steady: 2, initial: 2, spawn: 2 });
        let one = WorkerPlan { steady: 1, initial: 1, spawn: 1 };
        assert_eq!(retain_requested_workers(one, 2), one);
        let larger = WorkerPlan { steady: 4, initial: 8, spawn: 8 };
        assert_eq!(retain_requested_workers(larger, 2), larger);
    }

    #[test]
    fn worker_counts_scale_with_cpu_and_ram() {'''),
    ],
    'crates/larp-gpu/src/pipeline/manifest.rs': [
        ('    "LARP_IN_WORLD_PIPELINE_WORKERS",\n    "LARP_HITCH_MS",', '    "LARP_IN_WORLD_PIPELINE_WORKERS",\n    "LARP_REQUESTED_RESERVE",\n    "LARP_HITCH_MS",'),
        ('"LARP_PIPELINE_WORKERS", "LARP_IN_WORLD_PIPELINE_WORKERS", "LARP_PRELOAD_THREADS", "LARP_PRELOAD_CPU",', '"LARP_PIPELINE_WORKERS", "LARP_IN_WORLD_PIPELINE_WORKERS", "LARP_REQUESTED_RESERVE", "LARP_PRELOAD_THREADS", "LARP_PRELOAD_CPU",'),
    ],
    'scripts/build-release.ps1': [
        ('    [string]$TargetDir = $env:CARGO_TARGET_DIR,', '    [string]$TargetDir = $env:CARGO_TARGET_DIR,\n    [ValidateSet("x86-64-v3", "skylake")]\n    [string]$TargetCpu = "x86-64-v3",'),
        ("RUSTFLAGS = '-C target-cpu=x86-64-v3'", 'RUSTFLAGS = "-C target-cpu=$TargetCpu"'),
    ],
}
pending = {}
for name, replacements in changes.items():
    path = root / name
    raw = path.read_bytes()
    source = raw.decode('utf-8').replace('\r\n', '\n')
    for old, new in replacements:
        if source.count(old) != 1 or new in source:
            raise SystemExit(f'Unexpected source or already patched: {name}: {old[:90]}')
        source = source.replace(old, new, 1)
    pending[path] = source.replace('\n', '\r\n').encode('utf-8') if b'\r\n' in raw else source.encode('utf-8')
for path, data in pending.items():
    path.write_bytes(data)
    print('Patched', path.relative_to(root))
