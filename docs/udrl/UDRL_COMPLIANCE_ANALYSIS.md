# BokuLoader UDRL Format Compliance Analysis

## Executive Summary

**Status**: ❌ **NOT FULLY COMPLIANT** - BokuLoader does not follow the standard Cobalt Strike UDRL format

**Critical Issues**:
1. Missing UDRL entry point function signature
2. Non-standard function naming and structure
3. Custom assembly entry point instead of standard C function
4. Different parameter handling approach

---

## 1. Entry Point Comparison

### ✅ Standard UDRL Format (Stephen Fewer Style)
```c
// From Cobalt Strike UDRL Kit
#ifdef REFLECTIVEDLLINJECTION_VIA_LOADREMOTELIBRARYR
DLLEXPORT ULONG_PTR WINAPI ReflectiveLoader( LPVOID lpParameter )
#else
DLLEXPORT ULONG_PTR WINAPI ReflectiveLoader( VOID )
#endif
{
    // Standard entry point
    // Returns entry point address
}
```

### ❌ BokuLoader Format
```c
// BokuLoader uses custom assembly entry
__asm__(
"Setup:\n"              
"    push rsi\n"
"    mov  rsi, rsp\n"
"    and  rsp, 0x0FFFFFFFFFFFFFFF0\n"
"    sub  rsp, 0x20\n"
"    call BokuLoader\n"
    // ... etc
);

void * BokuLoader() {
    // Main loader function
    // Called from assembly stub
}
```

**Issue**: BokuLoader does not export a function named `ReflectiveLoader` with the standard WINAPI signature.

---

## 2. Function Signature Requirements

### ✅ Required UDRL Signature
```c
DLLEXPORT ULONG_PTR WINAPI ReflectiveLoader( LPVOID lpParameter );
// OR
DLLEXPORT ULONG_PTR WINAPI ReflectiveLoader( VOID );
```

**Requirements**:
- Must be exported (`DLLEXPORT`)
- Must use `WINAPI` calling convention
- Must be named `ReflectiveLoader`
- Must return `ULONG_PTR` (entry point address)
- Must accept either `LPVOID lpParameter` or `VOID`

### ❌ BokuLoader Implementation
```c
void * BokuLoader()  // Not exported, not WINAPI, wrong name
```

---

## 3. Parameter Handling

### Standard UDRL Approach
```c
DLLEXPORT ULONG_PTR WINAPI ReflectiveLoader( LPVOID lpParameter )
{
    // lpParameter can be used for custom data
    // Function is called directly
    return entryPoint;
}
```

### BokuLoader Approach
```c
// Uses RDI register to get base address
void * raw_beaconBase = returnRDI();

// Assembly function to return RDI
__asm__(
"returnRDI: \n"
    "mov rax, rdi \n"
    "ret \n"
);
```

**Issue**: BokuLoader relies on the beacon base being in RDI register, which is a convention but not guaranteed by UDRL specification.

---

## 4. Cobalt Strike Integration Points

### How Cobalt Strike Loads UDRL

1. **Extract Loader**: Cobalt Strike extracts `.text` section from compiled `.o` file
2. **Insert Loader**: Injects loader code at offset in beacon DLL
3. **Call Loader**: Calls `ReflectiveLoader` function at specific offset
4. **Expects Return**: Expects function to return beacon entry point address

### BokuLoader Issues

| Requirement | Standard UDRL | BokuLoader | Status |
|-------------|---------------|------------|--------|
| Export function `ReflectiveLoader` | ✅ Yes | ❌ No | FAIL |
| Use WINAPI calling convention | ✅ Yes | ❌ No | FAIL |
| Accept lpParameter or VOID | ✅ Yes | ⚠️ Assumes RDI | PARTIAL |
| Return ULONG_PTR entry point | ✅ Yes | ✅ Yes | PASS |
| No external dependencies | ✅ Yes | ✅ Yes | PASS |
| Position independent code | ✅ Yes | ✅ Yes | PASS |

---

## 5. Code Structure Comparison

### Standard UDRL Structure
```
ReflectiveLoader.c
├── ReflectiveLoader()           // Main entry point
│   ├── caller()                 // Get own address
│   ├── Find kernel32.dll
│   ├── Resolve APIs
│   ├── Allocate memory
│   ├── Copy sections
│   ├── Process imports
│   ├── Process relocations
│   └── Return DllMain address
└── (optional) DllMain()
```

### BokuLoader Structure
```
BokuLoader.c
├── Setup (Assembly)             // Custom entry
│   └── calls BokuLoader()
├── BokuLoader()                 // Main function (not exported)
│   ├── returnRDI()              // Get base from RDI
│   ├── getHeapApis()
│   ├── getApis()
│   ├── checkUseRWX()
│   ├── doSections()
│   ├── doImportTable()
│   ├── doRelocations()
│   └── Call DllMain
└── Helper functions
    ├── xLoadLibrary()
    ├── xGetProcAddress_hash()
    ├── spoof_synthetic_callstack()
    └── Various hooks
```

---

## 6. Key Functional Differences

### Memory Allocation

**Standard UDRL**:
```c
uiBaseAddress = pVirtualAlloc(NULL, 
                              ((PIMAGE_NT_HEADERS)uiHeaderValue)->OptionalHeader.SizeOfImage,
                              MEM_RESERVE|MEM_COMMIT, 
                              PAGE_EXECUTE_READWRITE);
```

**BokuLoader**:
```c
// Supports multiple allocation methods
if (allocator_code == 0x4) {
    // DLL Module Stomping
} else if (allocator_code == 0x3) {
    // Heap Allocation
} else if (allocator_code == 0x2) {
    // File Mapping
} else {
    // Standard VirtualAlloc
}
```

### API Resolution

**Standard UDRL**:
```c
// Uses hash-based API resolution with standard hashing
dwHashValue = hash(pModuleName);
```

**BokuLoader**:
```c
// Uses custom hash with different algorithm
DWORD api_hash = hash_ascii_string(api_name);
// Includes forwarded API handling
// Uses LdrGetProcedureAddress for forwarded APIs
```

---

## 7. Advanced Features in BokuLoader (Not in Standard UDRL)

### ✅ Additional Capabilities
1. **Call Stack Spoofing**: `spoof_synthetic_callstack()`
2. **IAT Hooking**: Hooks for WinINet APIs, Sleep
3. **Multiple Allocators**: VirtualAlloc, Heap, MapViewOfFile, Module Stomping
4. **Syscalls**: Direct syscalls via HellsGate/HalosGate
5. **XOR Obfuscation**: Optional XOR encoding of sections
6. **Memory Protection**: Configurable RWX vs RW+RX
7. **Anti-Analysis**: Stack alignment, secure zero memory

### ❌ Missing from UDRL Perspective
- Standard `ReflectiveLoader` export
- WINAPI calling convention
- Standard parameter handling

---

## 8. Compilation Differences

### Standard UDRL Build
```bash
x86_64-w64-mingw32-gcc \
    -c ReflectiveLoader.c \
    -o ReflectiveLoader.x64.o \
    -Os \
    -fno-asynchronous-unwind-tables \
    -nostdlib \
    -fno-ident \
    -fpack-struct=8 \
    -falign-functions=1 \
    -s \
    -ffunction-sections \
    -falign-jumps=1 \
    -w \
    -falign-labels=1 \
    -fPIC
```

### BokuLoader Build
```makefile
CC_x64 := x86_64-w64-mingw32-gcc
CFLAGS := -O0 -masm=intel -Wall -Wno-pointer-arith -w
$(CC_x64) $(CFLAGS) -c src/BokuLoader.c -o dist/BokuLoader.x64.o
```

**Issues**:
- BokuLoader uses `-O0` (no optimization) vs `-Os` (size optimization)
- Missing many size reduction flags
- Different alignment settings

---

## 9. What Needs to Change for UDRL Compliance

### Critical Changes

1. **Add UDRL Entry Point**:
```c
// Add to BokuLoader.c
DLLEXPORT ULONG_PTR WINAPI ReflectiveLoader( LPVOID lpParameter )
{
    // Get beacon base from lpParameter or calculate it
    void * beaconBase = lpParameter ? lpParameter : calculate_base();
    
    // Call existing BokuLoader logic
    return (ULONG_PTR)BokuLoader_Internal(beaconBase);
}
```

2. **Rename and Restructure**:
```c
// Rename BokuLoader to BokuLoader_Internal
static void * BokuLoader_Internal(void * beaconBase) {
    // Keep existing logic
}
```

3. **Remove Assembly Entry Point**:
```c
// Remove the Setup assembly stub, or move it to internal function
// The UDRL framework will handle calling ReflectiveLoader
```

4. **Update Makefile**:
```makefile
CFLAGS := -Os -fno-asynchronous-unwind-tables -nostdlib -fno-ident \
          -fpack-struct=8 -falign-functions=1 -s -ffunction-sections \
          -falign-jumps=1 -w -falign-labels=1 -fPIC -masm=intel
```

5. **Add Required Definitions**:
```c
// Add to header
#define REFLECTIVEDLLINJECTION_VIA_LOADREMOTELIBRARYR
#define REFLECTIVEDLLINJECTION_CUSTOM_DLLMAIN
```

---

## 10. Testing UDRL Compliance

### Steps to Verify

1. **Build Object File**:
```bash
make
```

2. **Check Exports**:
```bash
objdump -t dist/BokuLoader.x64.o | grep ReflectiveLoader
# Should show: ReflectiveLoader in .text section
```

3. **Load in Cobalt Strike**:
```
load udrl_script.cna
generate beacon
# Check Script Console for successful loader extraction
```

4. **Test Beacon**:
```
# Verify beacon executes correctly
# Check memory protections
# Test C2 communication
```

---

## 11. Recommendations

### Short-term (Quick Fix)
1. Add `ReflectiveLoader` wrapper function with WINAPI signature
2. Keep existing BokuLoader logic as internal function
3. Test with Cobalt Strike UDRL framework

### Medium-term (Better Integration)
1. Restructure code to fully align with UDRL conventions
2. Implement proper lpParameter handling
3. Add Aggressor script for proper integration
4. Update build flags for size optimization

### Long-term (Full Compliance)
1. Create separate builds for standalone vs UDRL usage
2. Implement conditional compilation for different deployment methods
3. Full documentation of configuration options
4. Automated testing with Cobalt Strike

---

## 12. Compatibility Matrix

| Feature | Standard UDRL | BokuLoader | Compatible? |
|---------|---------------|------------|-------------|
| Entry point name | ReflectiveLoader | BokuLoader | ❌ No |
| Calling convention | WINAPI | None | ❌ No |
| Export macro | DLLEXPORT | None | ❌ No |
| Return type | ULONG_PTR | void* | ⚠️ Similar |
| Position independent | Yes | Yes | ✅ Yes |
| No dependencies | Yes | Yes | ✅ Yes |
| Size < 5KB | Yes | ~3KB | ✅ Yes |
| Hash-based API resolution | Yes | Yes | ✅ Yes |
| Process relocations | Yes | Yes | ✅ Yes |
| Process imports | Yes | Yes | ✅ Yes |
| Section copying | Yes | Yes | ✅ Yes |

---

## Conclusion

**BokuLoader is NOT currently UDRL compliant** because it:
1. Does not export a function named `ReflectiveLoader`
2. Does not use the WINAPI calling convention
3. Uses a custom assembly entry point instead of standard C function
4. Assumes beacon base in RDI register rather than via parameter

**However**, BokuLoader's internal logic is sophisticated and could be adapted to UDRL format with the wrapper changes outlined above. The core functionality is compatible; only the entry point interface needs modification.

**Effort Level**: **Medium** - Requires code restructuring but preserves advanced features.

**Recommended Action**: Create a UDRL-compliant wrapper while keeping advanced features as optional internal functions.
