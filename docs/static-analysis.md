# MISRA C:2012 check with cppcheck

Every image in this repository contains [cppcheck](https://github.com/danmar/cppcheck) built
from a pinned release (`cppcheck --version`) together with its MISRA addon. This page shows how
to run it on a Zephyr application with the `zephyr` image.

## What it covers, and what it does not

The free addon (`misra.py`) checks only **part** of MISRA C:2012 and its amendments. It does not
cover MISRA C:2023 completely, and most directives need a manual review. A clean report is
**not** evidence of MISRA compliance. For full coverage, or for a compliance claim, use a
qualified tool (Cppcheck Premium or another commercial analyser) with a documented deviation
process.

System headers are not passed to cppcheck, and a `misra-config` message means it could not
resolve something, so some findings can be missed.

MISRA rule texts are copyrighted and are not shipped. Findings show the rule number only
(`misra-c2012-17.7`); look it up in your own copy of the standard, or see
[Rule texts](#rule-texts).

## Run it on a Zephyr application

Run these from the west workspace root (the directory that contains `zephyr/` and `modules/`).
The example assumes the application is in `app/` and you build for NUCLEO-F411RE.

### 1. Build

The build writes `compile_commands.json` and the generated headers that cppcheck needs.

```bash
west build -p -b nucleo_f411re -d build app
```

With `--sysbuild`, the application's build directory is `build/<app name>`; use that as `B` below.

### 2. Hide third-party findings

Zephyr's headers would bury your own findings, so generate a suppression list for them in the
build directory:

```bash
B=build
# Everything below "error" severity is hidden in Zephyr, module and generated code. Parse
# errors (syntaxError, preprocessorErrorDirective) stay visible on purpose: they stop the
# analysis of the whole source file.
cppcheck --errorlist | python3 -c 'import sys, xml.etree.ElementTree as ET
ids = {e.get("id") for e in ET.parse(sys.stdin).iter("error") if e.get("severity") != "error"}
dirs = ["zephyr/" + d for d in ("include", "arch", "soc", "lib", "drivers", "subsys", "modules")]
for i in sorted(ids) + ["misra-*"]:
    for d in dirs + ["modules", "build"]:
        print(f"{i}:{d}/*")
' >"$B/third-party-suppressions.txt"
```

Do not replace this with `*:zephyr/include/*`. That also hides parse errors, and the report then
looks clean although nothing was checked.

### 3. Compiler macros

cppcheck does not know the cross compiler's built-in macros, and Zephyr's headers fail to parse
without them. Ask the compiler used by the build:

```bash
read -ra cc <<<"$(python3 -c 'import json, sys
db = json.load(open(sys.argv[1]))
cmd = next(e["command"] for e in db if e["file"].endswith(".c")).split()
print(cmd[0], *[a for a in cmd[1:] if a.startswith(("-m", "-std=", "-specs=", "--sysroot="))])
' "$B/compile_commands.json")"
printf '#include <stdint.h>\n#include <limits.h>\n' | "${cc[@]}" -dM -E -xc - >"$B/cppcheck-compiler.h"
# cppcheck cannot parse GCC register bindings such as: register int r __asm__("r4")
echo '#define __asm__(...)' >>"$B/cppcheck-compiler.h"
```

### 4. Check

```bash
mkdir -p "$B/cppcheck"
cppcheck \
    --project="$B/compile_commands.json" \
    --file-filter='*/app/src/*' \
    --cppcheck-build-dir="$B/cppcheck" \
    --platform=arm32-wchar_t4 \
    --include="$B/cppcheck-compiler.h" \
    --include="$B/zephyr/include/generated/zephyr/autoconf.h" \
    --addon=misra --enable=style \
    --inline-suppr \
    --suppressions-list="$B/third-party-suppressions.txt" \
    --suppress=missingIncludeSystem \
    --error-exitcode=2
```

| Option | Why |
|---|---|
| `--file-filter` | check only your own sources (matched against the paths in `compile_commands.json`) |
| `--enable=style` | **required**: MISRA findings have severity `style` and are silently dropped without it |
| `--include=.../autoconf.h` | cppcheck ignores the build's `-imacros`, so the `CONFIG_*` options must be passed again |
| `--platform` | 32-bit ARM type sizes, for the essential type rules |
| `--cppcheck-build-dir` | keeps cppcheck's dump files out of the source tree |
| `--error-exitcode=2` | exit code 2 on any finding or parse error, so CI fails; leave it out to only report |

If you only report, still fail the job when the output contains `syntaxError`,
`preprocessorErrorDirective`, `internalError` or `unknownMacro`.

For another architecture, change `--platform` (for example `unix32` for ESP32) and check for
parse errors: the steps above are tested on Cortex-M4 only.

## Suppress a finding in the code

Put the comment on the line before the finding and always give the reason after `;`:

```c
/* cppcheck-suppress misra-c2012-15.5 ; early return keeps the init error path flat */
return ret;
```

This needs `--inline-suppr`. For a rule you deviate from in many places, commit a suppression
file, for example `app/misra-suppressions.txt`, and pass it with a second
`--suppressions-list=app/misra-suppressions.txt`:

```text
# Why the project deviates from the rule.
misra-c2012-15.5:app/src/*
```

## SARIF or XML for CI

Add these options to the command in step 4:

```bash
    --output-format=sarif --output-file=misra.sarif    # SARIF 2.1.0
    --output-format=xmlv3 --output-file=misra.xml      # XML
```

On GitHub, upload the SARIF file with `github/codeql-action/upload-sarif` (with `if: always()`,
so it also runs after exit code 2). The paths in it are relative to the workspace root, while code
scanning expects them relative to the repository root. If your repository is checked out as `app/`
in the workspace, strip that prefix before the upload:

```bash
# cppcheck writes "/" as "\/" in JSON, hence the pattern.
sed -i 's|\("uri": *"\)app\\/|\1|' misra.sarif
```

## Rule texts

If you own the MISRA C:2012 document, you can have the findings include the headline of each rule.
Create a text file in the format the addon expects:

```text
Appendix A Summary of guidelines
Rule 17.7 Required
<headline copied from your licensed document>
```

and an addon configuration, for example `misra.json`:

```json
{ "script": "misra.py", "args": ["--rule-texts=/absolute/path/to/misra_rules.txt"] }
```

Then use `--addon=misra.json` instead of `--addon=misra`. **Never commit the rule texts file**
(add it to `.gitignore`): the text is copyrighted. In CI, provide it from a private source.
