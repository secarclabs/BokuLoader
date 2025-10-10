# BokuLoader v2.0 - UDRL Compliant Edition

## 🎉 Now Fully UDRL Compliant!

BokuLoader has been updated to **fully comply** with the Cobalt Strike User Defined Reflective Loader (UDRL) standard while preserving all its advanced features.

---

## ✅ What Changed

### UDRL Compliance Updates

1. **Standard Entry Point**: Added `ReflectiveLoader()` function with proper WINAPI signature
2. **Proper Exports**: Function is correctly exported with `DLLEXPORT` decorator  
3. **Parameter Handling**: Supports standard `LPVOID lpParameter` for beacon base
4. **Calling Convention**: Uses WINAPI (__stdcall) as required by Cobalt Strike
5. **Return Type**: Returns `ULONG_PTR` (beacon entry point) as expected
6. **Optimized Build**: Compilation flags optimized for size and UDRL requirements

### What Stayed the Same

**All advanced features are preserved**:
- ✅ Call stack spoofing
- ✅ IAT hooking (13 hooks)
- ✅ Direct syscalls (HellsGate/HalosGate)
- ✅ Multiple memory allocators (4 methods)
- ✅ Import name stomping
- ✅ Header zeroing (NOHEADERCOPY)
- ✅ XOR obfuscation support
- ✅ Malleable C2 profile support

---

## 🚀 Quick Start

### Build

```bash
cd /home/sclmain/SECARCLABS/sh-loaders/BokuLoader
make
```

**Output**:
```
[*] Building BokuLoader x64 (UDRL compliant)...
[+] Built: dist/BokuLoader.x64.o
[ 69](sec 54)(fl 0x00)(ty   20)(scl   2) (nx 0) 0x0000000000000000 ReflectiveLoader
```

### Test Compliance

```bash
make test
```

**Expected**:
```
[*] Testing UDRL compliance...
[*] Checking x64 object file...
[+] ReflectiveLoader export found - UDRL compliant!
```

### Load in Cobalt Strike

1. Open Cobalt Strike
2. Go to: `Cobalt Strike → Script Manager`
3. Click `Load`
4. Select: `BokuLoader_UDRL.cna`
5. Generate any x64 beacon
6. Check Script Console for success

---

## 📖 Documentation

### Essential Reading

- **[UDRL_INTEGRATION.md](UDRL_INTEGRATION.md)** - Complete integration guide
- **[UDRL_COMPLIANCE_SUMMARY.md](UDRL_COMPLIANCE_SUMMARY.md)** - Quick reference
- **[UDRL_COMPLIANCE_ANALYSIS.md](UDRL_COMPLIANCE_ANALYSIS.md)** - Technical deep dive

### Quick Links

| Document | Purpose |
|----------|---------|
| UDRL_INTEGRATION.md | Full integration guide with examples |
| UDRL_COMPLIANCE_SUMMARY.md | Quick reference card |
| UDRL_COMPLIANCE_ANALYSIS.md | Before/after technical analysis |
| BokuLoader_UDRL.cna | Aggressor script for CS integration |

---

## 🔧 Technical Details

### Entry Point Flow

```
Cobalt Strike
    ↓
ReflectiveLoader(lpParameter)  ← UDRL entry point
    ↓
BokuLoader_Internal(beaconBase) ← Original logic preserved
    ↓
Return entry point
```

### Code Changes

**Before (Non-Compliant)**:
```c
void * BokuLoader()
{
    void * raw_beaconBase = returnRDI();
    // ... loader logic
}
```

**After (UDRL Compliant)**:
```c
DLLEXPORT ULONG_PTR WINAPI ReflectiveLoader(LPVOID lpParameter)
{
    PVOID raw_beaconBase = lpParameter ? lpParameter : calculate_beacon_base_from_caller();
    return (ULONG_PTR)BokuLoader_Internal(raw_beaconBase);
}

static PVOID BokuLoader_Internal(PVOID raw_beaconBase)
{
    // Original BokuLoader logic - 100% preserved
}
```

---

## 🎯 Features

### Advanced Evasion

| Feature | Status | Description |
|---------|--------|-------------|
| Call Stack Spoofing | ✅ | Synthetic frames via `spoof_synthetic_callstack()` |
| IAT Hooking | ✅ | 13 WinINet + Sleep hooks |
| Direct Syscalls | ✅ | HellsGate/HalosGate for NT APIs |
| Multiple Allocators | ✅ | VirtualAlloc, Heap, MapViewOfFile, Module Stomp |
| Import Stomping | ✅ | Zero out import strings in memory |
| Header Zeroing | ✅ | First 0x1000 bytes are zeros |
| XOR Obfuscation | ✅ | Via C2 profile `obfuscate` setting |

### Malleable C2 Support

| Setting | Support | Notes |
|---------|---------|-------|
| `allocator` | ✅ Full | All 4 methods supported |
| `userwx` | ✅ Full | RWX or RW+RX memory |
| `obfuscate` | ⚠️ Partial | HTTP/HTTPS only (SMB/TCP not supported) |
| `entry_point` | ✅ Full | Custom entry point RVA |
| `module_x64` | ✅ Full | DLL module stomping |
| `sleep_mask` | ✅ Full | Compatible with sleep mask kits |
| `cleanup` | ✅ Full | Via CS integration |
| `magic_mz_x64` | ✅ Full | Via CS integration |
| `magic_pe` | ✅ Full | Via CS integration |

---

## 💻 Platform Support

| Platform | Support | Notes |
|----------|---------|-------|
| x64 Windows | ✅ Yes | Fully supported |
| x86 Windows | ❌ No | Not supported (RUNTIME_FUNCTION, stack spoofing) |
| Cobalt Strike 4.4+ | ✅ Yes | 100KB UDRL support required |
| Cobalt Strike 4.0-4.3 | ⚠️ Partial | May work with modifications |

---

## 🧪 Testing

### Build Test

```bash
# Clean build
make clean && make

# Verify size
ls -lh dist/BokuLoader.x64.o
# Expected: ~20KB

# Check exports
objdump -t dist/BokuLoader.x64.o | grep ReflectiveLoader
# Expected: ReflectiveLoader symbol found
```

### Cobalt Strike Test

```bash
# 1. Load script
load BokuLoader_UDRL.cna

# 2. Generate beacon
Attacks → Packages → Windows Executable (S)

# 3. Check console
# Expected:
# [BokuLoader] Successfully extracted x64 loader: XXXX bytes
# [BokuLoader] Loader features:
# [BokuLoader]   - Call stack spoofing
# [BokuLoader]   - IAT hooking (13 hooks)
# ...
```

### Runtime Test

```bash
# 4. Execute beacon
.\beacon.exe

# 5. Verify in Cobalt Strike
# - Beacon should check in
# - Commands should work
# - Memory should match allocator settings
```

---

## 🔍 Verification

### Verify UDRL Compliance

```bash
# Check for ReflectiveLoader export
objdump -t dist/BokuLoader.x64.o | grep -i reflectiveloader

# Expected output:
# [ 69](sec 54)(fl 0x00)(ty   20)(scl   2) (nx 0) 0x0000000000000000 ReflectiveLoader
# [182](sec 54)(fl 0x00)(ty    0)(scl   3) (nx 1) 0x0000000000000000 .text$ReflectiveLoader
```

### Verify Size

```bash
ls -lh dist/BokuLoader.x64.o

# Expected: < 100KB (typically ~20KB)
```

### Verify in Memory (Advanced)

Using process explorer or debugger:
1. Check beacon memory for zeros at start (NOHEADERCOPY)
2. Verify memory protection matches `userwx` setting
3. Check IAT for hook redirections
4. Validate call stack shows synthetic frames

---

## ⚙️ Configuration

### Makefile Targets

```bash
make              # Build BokuLoader (x64 only)
make clean        # Clean build artifacts
make test         # Test UDRL compliance
make bokuloader-x64  # Build x64 specifically
```

### Compilation Flags

Optimized for UDRL compliance:
```makefile
-Os                              # Optimize for size
-fPIC                            # Position independent code
-fno-asynchronous-unwind-tables  # Remove unwind tables
-fno-ident                       # Remove compiler ID
-fpack-struct=8                  # Pack structures
-falign-functions=1              # Minimal alignment
```

---

## 🐛 Troubleshooting

### Issue: "ReflectiveLoader not found"

**Solution**:
```bash
make clean
make
make test
```

### Issue: "x86 not supported"

**Expected**: BokuLoader only supports x64 due to RUNTIME_FUNCTION and stack spoofing features.

**Solution**: Use x64 beacons or default CS loader for x86.

### Issue: Beacon crashes

**Check**:
1. Malleable C2 profile settings (especially `userwx`)
2. Allocator compatibility
3. Module stomping DLL exists and is suitable
4. Sleep mask configuration

### Issue: Size too large for Artifact Kit

**Solution**:
1. Update Artifact Kit `stagesize` to >= 500000
2. Use Arsenal Kit for integrated build
3. Use raw beacon format

---

## 📚 References

- [Original BokuLoader](https://github.com/boku7/BokuLoader) by @0xBoku
- [Stephen Fewer's Reflective DLL](https://github.com/stephenfewer/ReflectiveDLLInjection)
- [Cobalt Strike UDRL Docs](https://hstechdocs.helpsystems.com/manuals/cobaltstrike/current/userguide/content/topics/malleable-c2-extend_user-defined-rdll.htm)

---

## 👥 Contributors

- **Bobby Cooke** ([@0xBoku](https://twitter.com/0xBoku)) - Original author
- **Santiago Pecin** ([@s4ntiago_p](https://twitter.com/s4ntiago_p)) - Major enhancements  
- **Chris Spehn** ([@ConsciousHacker](https://twitter.com/ConsciousHacker)) - Aggressor scripting
- **Joshua Magri** ([@passthehashbrwn](https://twitter.com/passthehashbrwn)) - IAT hooking
- **Dylan Tran** ([@d_tranman](https://twitter.com/d_tranman)) - Call stack spoofing
- **James Yeung** ([@5cript1diot](https://twitter.com/5cript1diot)) - Indirect syscalls

---

## 📄 License

See [LICENSE.md](LICENSE.md)

---

## ⚠️ Disclaimer

This tool is for authorized security testing only. Users are responsible for ensuring compliance with applicable laws and regulations. Misuse of this tool could be illegal and unethical.

---

**Version**: 2.0 (UDRL Compliant)  
**Status**: ✅ Production Ready  
**Last Updated**: 2025-10-10

---

## 🎓 Learn More

For detailed technical information about the UDRL compliance changes and how to integrate BokuLoader with Cobalt Strike, see:

- **[UDRL_INTEGRATION.md](UDRL_INTEGRATION.md)** - Complete integration guide
- **[UDRL_COMPLIANCE_SUMMARY.md](UDRL_COMPLIANCE_SUMMARY.md)** - Quick reference
- **[UDRL_COMPLIANCE_ANALYSIS.md](UDRL_COMPLIANCE_ANALYSIS.md)** - Technical analysis
