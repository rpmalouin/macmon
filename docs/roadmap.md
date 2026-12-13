# Roadmap

Work on one item at a time, on `main`. When an item is taken, its plan goes to
`docs/plans/yyyymmdd-<name>.md` and is linked here. Tick an item in the commit that finishes it.

Process data beyond CPU% and memory comes from libproc, which reads only the user's own processes
without root (all of them under sudo). Other users' processes show `-` there, as POWER does today.

Items 1–15 are this fork's. From 16 on they come from upstream's backlog, numbered here so a plan
can name one, with what upstream has already finished marked done.

- [x] **1. Kill the selected process** (#89). `k` → popup: Terminate / Force kill / Cancel; the
      start time is checked before the signal; launchd and macmon are refused.
      Plan: [docs/plans/completed/20261010-kill-process.md](plans/completed/20261010-kill-process.md).
- [x] **2. Show in Finder.** `e` on the selected process runs `open -R` on its executable.
      Works for every process (the path is readable for all users).
      Plan: [docs/plans/completed/20261011-process-info.md](plans/completed/20261011-process-info.md).
- [x] **3. Open files and sockets of a process.** `i` on a process opens its list, as Activity
      Monitor's "Open Files and Ports" and Sloth show it: working directory, files and sockets
      (`local → remote` address), read as `lsof` does: the working directory with
      `proc_pidinfo(PROC_PIDVNODEPATHINFO)`, the descriptors with `PROC_PIDLISTFDS` and each one with
      `proc_pidfdinfo`. The list has a filter; `e` on a file reveals it in Finder (`open -R`), Esc
      goes back to the processes.
      Plan: [docs/plans/completed/20261011-process-info.md](plans/completed/20261011-process-info.md).
- [ ] **4. A C library for other UIs.** Ship macmon as a dylib with a C header, so Swift, Python
      or C apps sample metrics without parsing `macmon pipe`. Upstream closed its own attempts
      (#59, #96) without merging. Decided here: the JSON ABI, in a `ffi/` workspace member, which
      the app consumes (item 13). Open: the dylib, the header and an `XCFramework` for release,
      with the bindings outside this repository.
- [ ] **5. More process columns.** Candidates: CPU TIME (total, all processes: already sampled
      from `rusage` and `ps`), THREADS (`proc_taskinfo`), IDLE WAKE/s (`rusage`
      `ri_pkg_idle_wkups`), FDS (open file descriptors), DISK R/W/s (`rusage` disk bytes), PEAK
      MEM (`ri_lifetime_max_phys_footprint`). Fixed set, no configuration: new columns go into
      `DROP_ORDER`, so a narrow window drops them first.
      Done: CPU TIME (`TIME`, before `CPU%`) —
      [plan](plans/completed/20261014-cpu-time.md). Open: the rest, and the decision point stands:
      which of them earn a place in an 80-column window.
- [ ] **6. Column picker.** Only if item 5 leaves too many columns: an overlay with checkboxes
      (like htop's F2) saved in `~/.config/macmon.json` under a new field. Released versions
      ignore the field but drop it when they save, so a missing field means the default columns.
- [ ] **7. A clearer info overlay.** Two parts. Done: the files list — `exe` and `cwd` first, then
      files sorted by directory, a type and open mode (`r-`, `-w`, `rw`) on every row, duplicates
      as `×N`, devices, pipes, kqueues and unnamed sockets left out of the list and counted in a
      line above it (`116 fds  8 files  3 dev  96 pipes …`) —
      [plan](plans/completed/20261011-grouped-files.md). Open: a process summary line above the
      counts (cpu, mem, power, threads, uptime, parent) and presets on `s` / `S` (`all`, `files`,
      `network`, `home`, `not home`) saved in `~/.config/macmon.json`.
- [x] **8. macmon's own cost, before the release.** Measure what the TUI, `pipe` and `serve` cost
      at 1000 ms and 250 ms: CPU time per minute and power, with the process list shown and hidden,
      then profile the hot paths and fix what is cheap to fix.
      Plan: [docs/plans/completed/20261014-own-cost.md](plans/completed/20261014-own-cost.md).
- [x] **9. Scrolling in the lists.** A scrollbar on the right border of the process list and the
      info overlay (ratatui's `Scrollbar`: `↑` / `↓` at the ends, a thumb between, as btop
      draws it), ↑ / ↓ wrapping around at the ends (not the wheel, PgUp / PgDn, Home / End), and
      `c` copying the selected path (the executable in the list, the row's full text in the info
      overlay); `? | q back` on the overlay's bottom border.
      Plan: [docs/plans/completed/20261012-list-scroll.md](plans/completed/20261012-list-scroll.md).
- [x] **10. Pause and filter off.** A key that freezes the process list and the info overlay, so
      a row can be read and selected without the list jumping, with the title showing that the
      list is paused; and turning the filter off and on again without retyping it.
      Plan: [docs/plans/completed/20261017-pause-and-filter.md](plans/completed/20261017-pause-and-filter.md).
- [ ] **11. Who has a file open.** A view of the open files of all processes with the filter,
      to find who reads or writes a file or holds a port (Sloth's main window, `lsof <path>`).
      Without root libproc reads only the user's own processes; other users' processes are
      counted as not readable. Decision point before the plan: a separate tab or a mode of the
      process list.
- [x] **12. Run in a VM.** macmon in a macOS VM (Apple Virtualization, UTM), where IOReport,
      the SMC and the frequency tables are missing: start without IOReport hardware counters,
      with CPU usage from `host_processor_info`; hide unavailable power, with availability flags
      in the JSON and the Prometheus gauges left out; and the VM's own power sources.
      Plans: [start](plans/completed/20261012-vm-start.md),
      [power](plans/completed/20261012-vm-power.md).
- [x] **13. A menu bar app.** A macOS app in `macos/` on the sampler: a status item and a panel
      with the metrics the TUI shows, fed by the C ABI of item 4, so the app, the TUI, `pipe` and
      `serve` cannot drift apart. No privileged helper and no sudo: ad-hoc signed, assembled from
      `swift build` output, started from a LaunchAgent. `make macapp`, `macapp-run`, `macapp-test`,
      `macapp-install`.
      Plan: [docs/plans/completed/20261012-macos-app.md](plans/completed/20261012-macos-app.md).
- [x] **14. Memory pressure in the sampler.** `MemMetrics` carries `ram_available` — free, inactive,
      purgeable and speculative pages — because `ram_usage` counts reclaimable memory and so cannot
      tell pressure from a resident model. `libc_memory` reports it (`libc_ram` stays for its older
      callers), `macmon pipe` and the C ABI carry it, and the app's menu bar dot is judged on it:
      under 5% available is heavy and under 10% moderate. Decided 2026-12-13: the dot is judged on the
      kernel's own `pressure_percent` instead — yellow at 70%, red at 90%, measured at 14–18% at this
      machine's normal operating point — with available memory as the fallback where the kernel reports
      no pressure figure (a macOS VM). The panel shows a `Pressure` row, so the colour can be read off
      the numbers beside it. `ram_available` stays in the JSON and the panel: it is the figure people
      ask for, not the one the dot uses.
- [x] **15. Open the system monitor from the panel.** A button in the panel's bottom row that brings
      Activity Monitor to the front (`NSWorkspace`, no child process), in the menu bar app only.
      Plan: [docs/plans/completed/20261213-open-system-monitor.md](plans/completed/20261213-open-system-monitor.md).

- [ ] **16. Social preview card.** The repository still shows a v0.3.0 screenshot. A 1280×640
      card from a real TUI screenshot of the current release, uploaded by hand in the repository
      settings.
- [ ] **17. Disk and network in the TUI.** Disk read / write and network in / out, system-wide,
      are data only — in JSON, Prometheus and `macmon debug`. The TUI shows neither.
- [ ] **18. Memory power in the TUI.** `ram_power` (DRAM) and `dcs_power` (the memory controller)
      are data only. The TUI shows one memory number, their sum.
- [ ] **19. Where a process works.** With agents building and testing in several projects at once,
      the busiest process is often just `rustc`, `cargo` or `node`, and the name doesn't say which
      project it belongs to. Done: `dir:` in the filter (#123) and `cwd` in the `i` overlay. Open:
      the project visible in the list itself — a column, or the NAME cell cut from the left, `~`
      for home — so it can be read without opening `i`. Other users' processes show no directory.
- [ ] **20. Who is busy lately.** CPU% is one sample and jumps; TIME covers the whole life of a
      process. Show CPU used over a recent window (15 s or 1 min) from the CPU time already
      sampled, and sort by it. Decision point: a new column, or TIME switching between "total" and
      "recent", and the window length.
- [ ] **21. Processes in `pipe`.** The process list reaches `serve` (#149), so Prometheus can carry
      it with `serve --processes "<query>"`; `pipe` and the library JSON carry no processes, so a
      script or an agent can't read the list. Decision point: a new subcommand or a field of
      `pipe`, and what sampling the processes costs there.

Later, only on request: per-process network (only `nettop` has it without root), history graphs per
process, automatic grouping of an app's processes (filter queries cover the known-app case),
Activity Monitor's Memory and Statistics tabs (context switches, faults, Mach messages and system
calls, virtual and shared/private memory), Mach port counts and recent hangs (need a task port or
private API).

Cleanup, no hurry: the Mach calls (`mach_host_self`, `mach_task_self`) come from `libc`, which
deprecates them in favor of the `mach2` crate, so they sit under `#[allow(deprecated)]`
(JohnTitor/mach2#34). Declare them with our own `extern "C"`, or move to `mach2` once it has what
we need.

Breaking, for a later release: remove the deprecated `all_power` (use `chip_power`) and
`gpu_ram_power` (no source on macOS 27, part of `gpu_power`) from JSON, Prometheus and the library.
