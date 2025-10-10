# BokuLoader UDRL Compliance - Quick Summary

## ❌ COMPLIANCE STATUS: NOT COMPLIANT

---

## Critical Issues

### 1. Missing UDRL Entry Point ❌
```c
// REQUIRED:
DLLEXPORT ULONG_PTR WINAPI ReflectiveLoader( LPVOID lpParameter );

// CURRENT:
void * BokuLoader()  // Wrong name, no export, no WINAPI
```

### 2. Custom Assembly Entry ❌
```c
// Uses custom assembly stub instead of standard C entry:
__asm__("Setup:\n" ...);
```

### 3. Non-Standard Parameter Passing ⚠️
```c
// Expects beacon base in RDI register:
void * raw_beaconBase = returnRDI();

// Should accept via parameter:
LPVOID lpParameter
```

---

## What UDRL Format Expects

```
┌─────────────────────────────────────────────┐
│  Cobalt Strike UDRL Requirements            │
├─────────────────────────────────────────────┤
│  1. Function Name: ReflectiveLoader         │
│  2. Export: DLLEXPORT                       │
│  3. Calling Conv: WINAPI (__stdcall)        │
│  4. Return Type: ULONG_PTR (entry point)    │
│  5. Parameter: LPVOID lpParameter OR void   │
│  6. Size: < 5KB (or < 100KB with flag)      │
│  7. Position Independent: Yes               │
│  8. No External Deps: Yes                   │
└─────────────────────────────────────────────┘
```

## What BokuLoader Currently Does

```
┌─────────────────────────────────────────────┐
│  BokuLoader Current Implementation          │
├─────────────────────────────────────────────┤
│  1. Function Name: BokuLoader        ❌     │
│  2. Export: None                     ❌     │
│  3. Calling Conv: None               ❌     │
│  4. Return Type: void*               ⚠️     │
│  5. Parameter: Uses RDI register     ❌     │
│  6. Size: ~3KB                       ✅     │
│  7. Position Independent: Yes        ✅     │
│  8. No External Deps: Yes            ✅     │
└─────────────────────────────────────────────┘
```

---

## Quick Fix Required

### Step 1: Add UDRL Wrapper
```c
// Add to BokuLoader.c
DLLEXPORT ULONG_PTR WINAPI ReflectiveLoader( LPVOID lpParameter )
{
    SIZE_T size;
    void * base;
    BYTE xorkey = 0;
    DWORD oldprotect = 0;
    DWORD newprotect = 0;
    void* hMapFile = NULL;

    // Get Raw beacons base address
    // Use lpParameter if provided, otherwise calculate
    void * raw_beaconBase = lpParameter;
    if (!raw_beaconBase) {
        raw_beaconBase = get_beacon_base_from_caller();
    }

    // Call existing BokuLoader logic (rename to BokuLoader_Internal)
    return (ULONG_PTR)BokuLoader_Internal(raw_beaconBase);
}

// Rename existing function
static void * BokuLoader_Internal(void * raw_beaconBase)
{
    // Keep all existing BokuLoader code here
    // ...
}
```

### Step 2: Update Makefile
```makefile
CFLAGS := $(CFLAGS) -Os -fPIC -nostdlib -fno-asynchronous-unwind-tables
```

### Step 3: Test
```bash
make
objdump -t dist/BokuLoader.x64.o | grep ReflectiveLoader
# Should show exported symbol
```

---

## Feature Comparison Table

| Feature | Standard UDRL | BokuLoader |
|---------|---------------|------------|
| **ENTRY POINT** |
| Function name | `ReflectiveLoader` | `BokuLoader` ❌ |
| Export declaration | `DLLEXPORT` | None ❌ |
| Calling convention | `WINAPI` | None ❌ |
| Return type | `ULONG_PTR` | `void*` ⚠️ |
| **CORE FUNCTIONALITY** |
| Find own base address | ✅ | ✅ |
| Resolve APIs | ✅ | ✅ (enhanced) |
| Allocate memory | ✅ | ✅ (4 methods) |
| Copy sections | ✅ | ✅ |
| Process imports | ✅ | ✅ (with hooks) |
| Process relocations | ✅ | ✅ |
| Return entry point | ✅ | ✅ |
| **ADVANCED FEATURES** |
| Call stack spoofing | ❌ | ✅ |
| IAT hooking | ❌ | ✅ |
| Direct syscalls | ❌ | ✅ |
| XOR obfuscation | ❌ | ✅ |
| Multiple allocators | ❌ | ✅ |

---

## Why It Matters

### Cobalt Strike Integration Flow

```
┌──────────────┐
│ Cobalt Strike│
│   Server     │
└──────┬───────┘
       │ Generates beacon
       ▼
┌──────────────────────────────────────┐
│ Beacon DLL Structure                 │
├──────────────────────────────────────┤
│ Offset 0x0000: DOS Header            │
│ Offset 0x0040: Allocator Flag        │  ◄── C2 Profile setting
│ Offset 0x0044: DLL Name (if 0x4)     │
│ Offset ????: ReflectiveLoader code   │  ◄── YOUR UDRL CODE
│ ...                                  │
└──────────────────────────────────────┘
       │
       │ Injection/Staging
       ▼
┌──────────────────────────────────────┐
│ Target Process Memory                │
├──────────────────────────────────────┤
│ Beacon shellcode injected            │
│                                      │
│ Cobalt Strike calls:                 │
│   ReflectiveLoader()  ◄──────────────┼── Expects this function!
│                                      │
│ Loader maps beacon                   │
│ Returns entry point                  │
│                                      │
│ Cobalt Strike calls:                 │
│   DllMain(DLL_PROCESS_ATTACH)        │
│                                      │
│ Beacon starts C2                     │
└──────────────────────────────────────┘
```

**If `ReflectiveLoader` doesn't exist**: Cobalt Strike can't find the entry point and beacon fails to load.

---

## Impact on Malleable C2 Profile

BokuLoader reads these settings from the beacon:

```c
// From C2 profile stage block:
stage {
    set allocator "HeapAlloc";  // 0x3
    set userwx "true";          // Affects BeaconMemoryProtection
}

// BokuLoader checks at offset +0x40:
if ((*(WORD *)((BYTE*)raw_beacon->dllBase + 0x40)) == 0x4) {
    // Module stomping
} else if ((*(WORD *)((BYTE*)raw_beacon->dllBase + 0x40)) == 0x3) {
    // Heap allocation
}

// BokuLoader checks at offset +0x34:
if (raw_beacon->optional_header->Win32VersionValue == 0xBC) {
    // Use RWX
}
```

**This is good** - BokuLoader respects C2 profile settings. But it still needs the proper entry point.

---

## Bottom Line

### ✅ What's Good
- Core loader logic is solid
- Advanced features are valuable
- Size is within limits
- Position independent code works

### ❌ What's Missing
- Standard UDRL entry point
- Proper function exports
- WINAPI calling convention

### 🔧 What to Do
1. Add `ReflectiveLoader` wrapper function
2. Rename `BokuLoader` to `BokuLoader_Internal`
3. Update build flags
4. Test with Cobalt Strike

**Estimated time to fix**: 1-2 hours

---

## Testing Checklist

```
[ ] Build BokuLoader.x64.o
[ ] Check for ReflectiveLoader export:
    objdump -t dist/BokuLoader.x64.o | grep ReflectiveLoader
[ ] Load UDRL script in Cobalt Strike
[ ] Generate x64 beacon
[ ] Check Script Console for successful extraction
[ ] Test beacon functionality:
    [ ] Execute
    [ ] Sleep
    [ ] Execute commands
    [ ] Check memory protections
[ ] Test with different allocators:
    [ ] VirtualAlloc (default)
    [ ] HeapAlloc (0x3)
    [ ] MapViewOfFile (0x2)
    [ ] Module stomping (0x4)
[ ] Test call stack spoofing
[ ] Test IAT hooks
```

---

## References

- Standard UDRL: `/home/sclmain/SECARCLABS/cobalt-stike-arsenal-kit/kits/udrl/`
- BokuLoader: `/home/sclmain/SECARCLABS/sh-loaders/BokuLoader/`
- UDRL README: `cobalt-stike-arsenal-kit/kits/udrl/README.md`
- Full Analysis: `BokuLoader/UDRL_COMPLIANCE_ANALYSIS.md`

---

**Last Updated**: 2025-10-10
**Status**: Non-compliant, fixable with wrapper function
**Priority**: High (if using with Cobalt Strike UDRL framework)
