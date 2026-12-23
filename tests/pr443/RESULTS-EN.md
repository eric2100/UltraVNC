# UltraVNC #443 | Windows file transfer regression report

**Live status: NOT RUN.** Replace only fields supported by observations. Keep skipped cases visible.

[Pull request](https://github.com/ultravnc/UltraVNC/pull/443) · Evidence date and time zone ____ · Tester ____

## Environment

| Component | Actual version, commit, architecture and SHA-256 |
|---|---|
| Before Viewer (target 0437b5fc804c6eb93f8c570a3090710e573c07f8) | ____ |
| After Viewer (target d410a66ec725605682a27ae4978960cf9092af80) | ____ |
| Fixed Server build used for both | ____ |
| Viewer and Server Windows builds, locale, code page, PowerShell versions, file systems | ____ |
| Connection, latency, compression, encryption, transfer settings and any deviations | ____ |

Source integrity on both endpoints ____ · Local fault preflight ____ · Selection order ____

Flat consists of 1,024 individual files totaling 94,371,840 bytes. Folder adds five nested files for a total of 94,461,953 bytes. These are synthetic fixtures. The original incident had no confirmed size or file-count threshold.

## Live matrix

Enter PASS, FAIL, BLOCKED, INCONCLUSIVE or NOT RUN with successful runs / attempts. U means Viewer to Server. D means Server to Viewer. Use the same Server throughout. For each fault case, include a separate unblocked control run in the evidence.

| Scenario and expected result | Before U | After U | Before D | After D |
|---|---|---|---|---|
| Flat, all 1,024 selected individually, no faults | NOT RUN | NOT RUN | NOT RUN | NOT RUN |
| One, reject 0002, check 0001 and 0003 | NOT RUN | NOT RUN | NOT RUN | NOT RUN |
| Many, reject 0002–0009, check 0001 and 0010 | NOT RUN | NOT RUN | NOT RUN | NOT RUN |
| Middle90, reject 0512, check 0513 and all 1,023 expected files | NOT RUN | NOT RUN | NOT RUN | NOT RUN |
| Many, Viewer local source open failures, check 0010 | NOT RUN | NOT RUN | N/A | N/A |
| Read, Viewer read error in 1022, check abort and intact 1023 | NOT RUN | NOT RUN | N/A | N/A |
| Empty, both zero-byte files and neighbors intact | NOT RUN | NOT RUN | NOT RUN | NOT RUN |
| Cancel, ordinary Stop during 1022, only 1021 complete | NOT RUN | NOT RUN | NOT RUN | NOT RUN |
| Cancel control, same-session retry of all four to a fresh destination | NOT RUN | NOT RUN | NOT RUN | NOT RUN |
| Folder, transfer Payload as one folder, verify extracted paths and all 1,029 files | NOT RUN | NOT RUN | NOT RUN | NOT RUN |

## Evidence for each run

Copy this block for every build, direction, case and repetition. Redact hostnames, addresses, usernames and private data before sharing.

- Run ID, UTC start, duration, build, direction, case, control or fault, repetition ____
- Selected range, count, sort order, bytes, fresh destination confirmed ____
- Fault location, lock preflight, trigger observed, first affected file, next and last file ____
- Reply type and size if observed, or unconfirmed ____
- For Read, observed ReadFile result, byte count, OS error and abort/EOF evidence, or unconfirmed ____
- For Cancel, exact button, file, progress at click, later files, residual partial names and sizes ____
- UI messages, progress count, stall duration, disconnect, crash or manual reconnect ____
- Verify exit, JSON filename, matching/expected files, received/expected bytes, differences ____
- Same desktop responsive, list refresh, same-session Probe SHA-256 result ____
- Verdict, rationale, sanitized evidence and remaining uncertainty ____

A MATCH describes the inventory only. A live pass also requires the intended operation, a usable desktop and a successful follow-up transfer without reconnection. Record unconfirmed triggers separately. A forced socket close does not test ordinary Stop.

## Summary for review

- Original multi-select disconnect reproduced on baseline ____ / ____ and patched Viewer ____ / ____.
- Confirmed middle refusals followed by intact successors ____ / ____ before and ____ / ____ after.
- Data integrity, cancellation, recovery and folder observations ____
- Known limitations, remaining failures and evidence links ____

The PR separately reports 10,000 simulated dispatch replies per direction on the patched code. The simulation used no network I/O. Do not count those replies as live runs. If neither build reproduces the original disconnect, report “not reproduced under these conditions.”
