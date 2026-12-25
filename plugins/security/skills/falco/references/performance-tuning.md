# Falco Performance and Tuning

### Driver Ring Buffer

The ring buffer is shared memory between the kernel driver and Falco userspace:
```yaml
# falco.yaml: tune buffer size for the active driver (defaults shown)
engine:
  kind: modern_ebpf
  modern_ebpf:
    buf_size_preset: 4          # higher = larger buffer
    cpus_for_each_buffer: 2
  kmod:
    buf_size_preset: 4

syscall_event_drops:
  threshold: 0.1
  actions:
    - log
    - alert
  rate: 0.03333
  max_burst: 1
```
With the Helm chart, use `driver.modernEbpf.bufSizePreset` and `driver.modernEbpf.cpusForEachBuffer`.

**Event drops:**
If Falco can't process events fast enough, the ring buffer fills and events are dropped. Indicators:
```
Falco log: "10 system call event drops in last second"
```
Response: raise `buf_size_preset` (the Falco docs suggest trying 6 or 7 with `cpus_for_each_buffer` 4 or 6 for modern eBPF), add CPU, or filter more aggressively. Since 0.45, `scap.n_drops_auxmap_reentrancy` and `scap.n_drops_auxmap_pool_full` separate drops while building an event from full-buffer drops; a larger ring buffer does not fix the former.

### Rule Performance

Expensive conditions (check these if CPU is high):
- `glob` pattern matching on `proc.cmdline` (full string match on command lines)
- `regex` on fields
- Multiple `or` clauses in one condition

**Optimize with macros:**
```yaml
# Slow: evaluated per event
condition: >
  evt.type in (execve, execveat) and container.id != host
  and not proc.name in (thousands_of_allowed_processes)

# Fast: filter with cheap conditions first
condition: >
  spawned_process    # macro: evt.type in (execve, execveat)
  and container      # macro: container.id != host
  and interesting_process   # only then check the expensive list
```

**Priority filtering:**
```yaml
# falco.yaml: rules below this priority are not loaded.
# A stricter value lowers CPU use and drops the lower-priority detections.
priority: notice
```

Sources: https://falco.org/docs/troubleshooting/dropping/, https://github.com/falcosecurity/falco/blob/master/falco.yaml
