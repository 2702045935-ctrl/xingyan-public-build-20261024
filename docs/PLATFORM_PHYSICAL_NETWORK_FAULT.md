# Platform Physical Network Fault Drill

Round 8 validates a real cross-host network path failure without stopping any
process and without touching production service ports.

## Topology

- Host A: `43.242.194.89` (`ECS-MVEZV`)
- Host B: `192.140.179.176` (`ECS-CS6ZN`)
- Windows reaches Host A through Host B using the configured cluster SSH key.
- Preflight RTT from Host B to Host A averaged about 0.66ms with zero packet
  loss.

## Scoped Fault Injection

The drill uses a temporary port selected from the high range and verifies that
it is unused before proceeding. Production shard ports are explicitly rejected.

Steps:

1. Add a temporary Host A ingress rule allowing only Host B to the test port.
2. Start a temporary HTTP listener on Host A.
3. Verify 8/8 connections from Host B succeed.
4. Create a dedicated iptables chain on Host B matching only the test port and
   destination Host A.
5. Verify 0/8 connections succeed while the chain is active.
6. Delete the Host B chain.
7. Verify 8/8 connections recover.
8. Delete the Host A ingress rule and terminate the temporary listener.
9. Read back both hosts to verify no matching firewall rule or listener remains.

## Result

- baseline connectivity: 8/8
- blocked connectivity: 0/8
- recovered connectivity: 8/8
- production ports changed: none
- processes stopped as a substitute for network failure: none
- firewall and temporary-process cleanup verified

Raw report:

`diagnostics/physical-network-round8-fault-drill-20261204.json`

This proves the physical route can be interrupted and restored safely. It does
not by itself prove application-level Cell failover while carrying production
traffic; that remains part of the final long-connection and operator drill.
