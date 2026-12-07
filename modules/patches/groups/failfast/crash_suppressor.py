"""
crash_suppressor.py - Bypasses preinit CPU feature check and preinit atomic flag initialization for ARMv8.0-A CPUs.
"""
import re
from typing import Tuple, Dict, Any, List, Union

# Position-independent ARMv8 CPU feature check (go/sigill-fail-fast):
#   adrp x19, <page> ; mov w10, #0x8300 ; ldr x8, [x19, #imm] ; mov w9, w8 ;
#   ands xzr, x9, x10 ; b.ne +0x5c ; tbz w8, #7, ... ; tbz w8, #10, ...
CPU_CHECK_RE = re.compile(
    rb'....\x0a\x60\x90\x52....\xe9\x03\x28\x2a\x3f\x01\x0a\xea\xe1\x02\x00\x54\xe8\x03\x38\x36\xe8\x04\x50\x36',
    re.DOTALL,
)
REPLACEMENT_CPU = bytes.fromhex("190000141f2003d51f2003d51f2003d51f2003d51f2003d51f2003d51f2003d5")

# Position-independent preinit LSE atomic once-flag check:
#   mov w9, #1 ; ldaddal x9, x8, [x8] ; cbz x8, +8 ; ret
TARGET_ATOMIC = bytes.fromhex("290080520801e9f8480000b4c0035fd6")
REPLACEMENT_ATOMIC = bytes.fromhex("090140f9080100f9490000b4c0035fd6")


def find_all(data: Union[bytes, bytearray, memoryview], pattern: bytes) -> List[int]:
    matches = []
    pos = 0
    while True:
        pos = data.find(pattern, pos)
        if pos == -1:
            break
        matches.append(pos)
        pos += len(pattern)
    return matches


def find_cpu_checks(data: Union[bytes, bytearray, memoryview]) -> List[int]:
    matches = []
    buf = memoryview(data)
    for m in CPU_CHECK_RE.finditer(buf):
        pos = m.start()
        if pos % 4 != 0:
            continue
        # Validate adrp x19 (Rd=19=0x13, bit31=1, bits28:24=10000) and ldr x8 (64-bit unsigned offset = 0xf9)
        if (buf[pos + 3] & 0x9f) != 0x90 or (buf[pos] & 0x1f) != 0x13:
            continue
        if buf[pos + 11] != 0xf9:
            continue
        matches.append(pos)
    return matches


def find_atomic_checks(data: Union[bytes, bytearray, memoryview], pattern: bytes) -> List[int]:
    matches = []
    for pos in find_all(data, pattern):
        if pos % 4 != 0 or pos < 8:
            continue
        # Preceded by ADD X8, X8, #imm (bits 31:22 == 1001000100 -> byte3 == 0x91)
        if data[pos - 1] != 0x91:
            continue
        matches.append(pos)
    return matches


def apply(data: bytearray, verify: bool = False, dry_run: bool = False, allow_missing: bool = False) -> Tuple[bool, Dict[str, Any]]:
    raw_cpu = find_cpu_checks(data)
    repl_cpu = find_all(data, REPLACEMENT_CPU)
    raw_atomic = find_atomic_checks(data, TARGET_ATOMIC)
    repl_atomic = find_atomic_checks(data, REPLACEMENT_ATOMIC)

    info = {
        "name": "failfast_cpu_and_atomic",
        "cpu_raw": [hex(x) for x in raw_cpu],
        "cpu_patched": [hex(x) for x in repl_cpu],
        "atomic_raw": [hex(x) for x in raw_atomic],
        "atomic_patched": [hex(x) for x in repl_atomic]
    }

    cpu_total = len(raw_cpu) + len(repl_cpu)
    atomic_total = len(raw_atomic) + len(repl_atomic)

    if cpu_total == 0 or atomic_total == 0:
        if allow_missing:
            info["status"] = "skipped_missing"
            return True, info
        info["status"] = "missing_signature"
        return False, info

    if verify:
        v_ok = (len(raw_cpu) == 0 and len(repl_cpu) >= 1 and len(raw_atomic) == 0 and len(repl_atomic) >= 1)
        info["status"] = "verified" if v_ok else "unverified"
        return v_ok, info

    if len(raw_cpu) == 0 and len(raw_atomic) == 0:
        info["status"] = "already_patched"
        return True, info

    if not dry_run:
        for pos in raw_cpu:
            data[pos:pos + len(REPLACEMENT_CPU)] = REPLACEMENT_CPU
        for pos in raw_atomic:
            data[pos:pos + len(REPLACEMENT_ATOMIC)] = REPLACEMENT_ATOMIC
        info["status"] = "patched"
    else:
        info["status"] = "dry_run"

    return True, info
