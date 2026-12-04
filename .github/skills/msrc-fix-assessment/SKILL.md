---
name: msrc-fix-assessment
description: "Assess an MSRC security case or IcM against ama-logs / Container Insights and recommend the smallest correct fix. Verifies MSRC claims against code, traces the real attack path, decides ownership (us vs mdsd/AMA), checks git history for previously tried alternatives, and checks platform impact (Ubuntu, Azure Linux, Windows, Arc). Use when: MSRC case, security IcM, vulnerability report, 'who owns this fix', 'does mdsd need to fix this', hostPort/listener exposure, spoofing/injection report, assessing an MSRC fix recommendation."
argument-hint: "Provide the IcM ID or MSRC case text (summary, repro, fix recommendation)"
---

# MSRC Fix Assessment

Turn an MSRC report into a verified, minimal fix recommendation. MSRC fix notes are a starting point, not ground truth: past assessments cited the wrong commit, named ports that were not exposed the way described, and suggested fixes that would break the feature.

## Guardrails

- Never post to, transfer, or change the IcM. Produce draft notes for the owner to post.
- Docker-Provider is a **public** repo. Keep exploit detail out of commit messages, PR titles/bodies, and branch names until the fix ships. Describe the change, not the attack.
- Label every claim **verified** (read the code/ran the command) or **inferred**. Never present inference as fact.
- Verify against the release branch (`origin/ci_prod`), not the local working tree.

## Workflow

### 1. Extract and verify every MSRC claim

List each factual claim in the report and fix recommendation (commit IDs, ports, bind addresses, defaults, "opt-in", "fixed elsewhere") and check each one:

- Commits: `git show <sha> --stat` and read the diff. Does it actually do what MSRC says it did?
- Ports/exposure: list **every** `hostPort`, `containerPort`, `hostNetwork`, and `hostIP` across all manifests (`charts/azuremonitor-containerinsights`, `charts/azuremonitor-containers` (Arc), `kubernetes/ama-logs.yaml`, Windows daemonsets). Distinguish "reachable via node IP" (hostPort) from "reachable via pod IP" (listener bind).
- Defaults: is the feature on by default, behind a values flag, or behind a DCR/CLI opt-in? Check `values-template.yaml` and the startup scripts (`kubernetes/linux/main.sh`, `kubernetes/windows/main.ps1`).

Report each claim as confirmed, wrong, or partially right, with file:line evidence.

### 2. Trace the full attack path

- Which path did the **reporter** actually use (node IP, pod IP, loopback, VNet)? Scope the fix to that, then list other reachable paths as residual risk.
- Follow the data end to end: sender -> transport (TCP/UDP/Unix socket) -> any NAT (hostPort DNATs node traffic to the **pod IP**) -> listener bind address -> consumer.
- Who can reach each path: any pod in the cluster, only node processes, only hostPath/privileged pods, VNet peers (depends on CNI: kubenet, Azure CNI, Overlay, Cilium)?
- Do not assume a fix that works for one hop works for the whole chain. Example: binding mdsd to loopback breaks hostPort delivery because forwarded traffic arrives on the pod IP, not the pod's loopback.

### 3. Decide ownership with source, not assumptions

Before saying "mdsd/AMA must fix this", read the component's source (mdsd: ADO `msazure/One`, repo `Compute-Runtime-Tux`, folder `mdsd/`; a sparse/partial clone is enough).

- Find the component's **default** behavior, then find the flags/env vars **we** pass (`main.sh` mdsd command line, `envmdsd`, chart env). If our flags cause the exposure, the fix is ours.
- If an upstream change is truly needed, note we still own the package bump (`kubernetes/linux/setup.sh`, Windows install scripts), any new flags, and the image release.

### 4. Research alternatives in history

For every alternative fix (including MSRC's suggestions):

- Check whether we used it before: `git log origin/ci_prod --follow -- <file>`, `git log -S "<token>"`, `gh pr view <n>` for the PR body and review comments.
- If we moved away from it, find the stated reason. If none is stated, infer from the diff (e.g., what reliability settings were added) and label it inferred. Name the original author to confirm with.
- Check whether the alternative's mechanism is already used elsewhere in the product (it lowers risk) and whether it reintroduces the problem we originally fixed.

### 5. Find the smallest fix

- Prefer the smallest diff that closes the reported path. Do not restrict unrelated ports, and check whether an exposed port is **intentionally** reachable (e.g., OTLP ingestion ports that app pods send to) before touching it.
- Check whether each proposed change works **alone and in combination**. State which combinations break the feature.
- Classify the result: full fix, or partial/tactical mitigation with residual risk listed.

### 6. Check unintended effects and platform coverage

Fill in this matrix for the proposed fix; mark each cell verified, inferred, or n/a:

| Dimension | Check |
|---|---|
| AKS chart | `charts/azuremonitor-containerinsights` templates and values |
| Arc chart | `charts/azuremonitor-containers` (often separate values flags) |
| Static manifest | `kubernetes/ama-logs.yaml` |
| Ubuntu nodes | packages/modules available (e.g., rsyslog modules), AppArmor profiles |
| Azure Linux nodes | same checks, SELinux, tdnf package availability |
| Windows | different agent stack (`kubernetes/windows/main.ps1`, Windows daemonset); is the feature even present? |
| Modes | MSI vs legacy auth, Geneva, multi-tenancy, ReplicaSet vs DaemonSet |
| Networking | CNIs; hostPort with `hostIP: 127.0.0.1` relies on portmap localhost support |
| Other consumers | `grep` for every user of the port/socket/flag; config overrides (e.g., `SYSLOG_HOST_PORT`) |
| Reliability | restarts, queuing/retry, message size limits, upgrade and rollback |

### 7. Validate

- Run `helm template` and `helm lint` on changed charts.
- For behavior changes, validate on a real cluster (see the `backdoor-deployment` skill) and confirm data still lands in Log Analytics. Say plainly what was not tested.

## Output

1. **Ownership verdict** (ours / upstream / both) with the deciding evidence.
2. **MSRC claim check**: each claim and whether it holds.
3. **Recommended fix**: minimal diff, what it closes, and what remains open.
4. **Alternatives table**: option, closes what, breaks what, history (tried before? why dropped?).
5. **Platform matrix** from step 6.
6. **Draft IcM note** for the owner to post, including mitigation status (full vs partial/tactical) and residual risk.
