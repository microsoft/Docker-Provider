"""Run with python test\\unit-tests\\test_eol_annotations.py [public-index.json].

Requires Bash, jq, and PowerShell. ORAS calls are mocked; nothing is published.
"""

import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile


pipeline = (Path(__file__).resolve().parents[2] / ".pipelines" /
            "azure_pipeline_mergedbranches.yaml").read_text()
repo = "example.invalid/agent"
artifact_type = "application/vnd.microsoft.artifact.lifecycle"
annotation = "vnd.microsoft.artifact.lifecycle.end-of-life.date="
manifest = (json.loads(Path(sys.argv[1]).read_text()) if len(sys.argv) > 1 else
            {"manifests": [{"digest": "sha256:" + c * 64} for c in "ab"]})
assert manifest["manifests"], "The test requires a multi-platform index"

bash_mock = """
oras() {
  if [ "$1" = manifest ]; then
    printf '%s\\n' "$EOL_MANIFEST"
    return "$EOL_FETCH_EXIT"
  fi
  printf 'ATTACH:%s\\n' "$*"
  [ "$2" != "$EOL_FAIL_TARGET" ]
}
"""
if os.name == "nt":
    bash_mock += 'jq() { command jq --binary "$@"; }\n'
powershell_mock = """
$ErrorActionPreference = 'Stop'
function oras {
  if ($args[0] -eq 'manifest') {
    $env:EOL_MANIFEST
    $global:LASTEXITCODE = [int]$env:EOL_FETCH_EXIT
  } else {
    Write-Output "ATTACH:$($args -join ' ')"
    $global:LASTEXITCODE = 0
    if ($args[1] -eq $env:EOL_FAIL_TARGET) { $global:LASTEXITCODE = 7 }
  }
}
"""

tested = []
for shell, block in re.findall(
        r"        - (bash|powershell): \|\n(.*?)(?=\n        - )",
        pipeline, re.S):
    if artifact_type not in block:
        continue
    tested.append(shell)
    script, metadata = block.split("\n          workingDirectory:", 1)
    assert "condition: and(eq(variables.IS_RELEASE, false), eq(variables.IS_PR, false))" in metadata
    script = "\n".join(line[12:] for line in script.splitlines())
    tag = "linux" if shell == "bash" else "windows"
    image = f"{repo}:{tag}"
    script = script.replace("${{ variables.repoImageName }}", repo)
    script = script.replace("$(linuxImagetag)", tag).replace("$(windowsImageTag)", tag)
    targets = [image] + [f'{repo}@{m["digest"]}' for m in manifest["manifests"]]
    executable = shutil.which("bash" if shell == "bash" else "powershell")
    assert executable, f"{shell} is required"
    cases = [
        (json.dumps(manifest), "0", "", targets),
        (json.dumps(manifest), "7", "", []),
        ("invalid json", "0", "", []),
        ('{"manifests":[]}', "0", "", []),
    ]
    cases += [(json.dumps(manifest), "0", target, targets[:i + 1])
              for i, target in enumerate(targets)]
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / ("check.sh" if shell == "bash" else "check.ps1")
        path.write_text((bash_mock if shell == "bash" else powershell_mock) + script)
        if shell == "bash":
            subprocess.run([executable, "-n", str(path)], check=True)
        for payload, fetch_exit, fail_target, expected in cases:
            env = dict(os.environ, EOL_MANIFEST=payload, EOL_FETCH_EXIT=fetch_exit,
                       EOL_FAIL_TARGET=fail_target)
            command = ([executable, str(path)] if shell == "bash" else
                       [executable, "-NoProfile", "-NonInteractive", "-File", str(path)])
            result = subprocess.run(command, env=env, capture_output=True, text=True)
            calls = [line.removeprefix("ATTACH:") for line in result.stdout.splitlines()
                     if line.startswith("ATTACH:")]
            actual = [call.split()[1] for call in calls]
            assert actual == expected, (shell, actual, expected, result.stderr)
            assert (result.returncode == 0) == (len(expected) == len(targets) and not fail_target), (
                shell, result.returncode, result.stderr)
            for call in calls:
                assert f"--artifact-type {artifact_type}" in call, call
                assert f"--annotation {annotation}" in call, call
            dates = [call.split(annotation)[1] for call in calls]
            assert len(set(dates)) <= 1, dates
    print(f"{shell}: index + {len(targets) - 1} children; fetch/parse/attach failures stop")

assert tested == ["bash", "powershell"], "Expected both EOL steps"
