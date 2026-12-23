# UltraVNC #443 regression checks

This isolated QA branch starts at [PR head d410a66](https://github.com/ultravnc/UltraVNC/pull/443). It does not alter the Viewer or Server. All data is synthetic.

From a full Git checkout at the repository root, run the following in a Visual Studio x64 developer shell with Python 3 and both PowerShell versions available.

    python tests/pr443/dispatch.py
    powershell.exe -NoProfile -File tests/pr443/SelfTest.ps1
    pwsh.exe -NoProfile -File tests/pr443/SelfTest.ps1

The first check verifies both source blob IDs and compiles the two file reply cases from each revision with stub handlers. The negative control expects the first missed reply at 14 on the baseline with simulated refusals. Each success-only run and each patched mixed run must handle all 10,000 replies in each direction. Zero in the output means no missed reply.

The PowerShell tests generate 90 MiB in 1,024 individual files plus a nested tree, check local copies and exercise negative cases. On Windows they also verify the lock mechanisms locally. An expected MISMATCH during a negative test is checked by the script. Use the final exit status.

See [the Windows test procedure](README-zh-TW.md) and [the live results template](RESULTS-EN.md). LOCAL-CHECKS.txt records the initial standalone PowerShell kit validation only. The dispatch test was independently rerun later with GCC on Linux and reproduced the expected results in both directions. These checks do not start UltraVNC or verify a live connection.
