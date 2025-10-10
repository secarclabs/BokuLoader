# BokuLoader UDRL - Quick Start Guide

## ✅ Now UDRL Compliant!

This guide gets you up and running with the UDRL-compliant BokuLoader in 5 minutes.

---

## Prerequisites

- [x] Linux build environment
- [x] MinGW-w64 cross compiler (`x86_64-w64-mingw32-gcc`)
- [x] Cobalt Strike 4.4+
- [x] Git

---

## Step 1: Build (30 seconds)

```bash
cd /home/sclmain/SECARCLABS/sh-loaders/BokuLoader
make
```

**Expected Output**:
```
[*] Building BokuLoader x64 (UDRL compliant)...
[+] Built: dist/BokuLoader.x64.o
[ 69](sec 54)(fl 0x00)(ty   20)(scl   2) (nx 0) 0x0000000000000000 ReflectiveLoader
```

✅ **If you see `ReflectiveLoader` symbol, you're good!**

---

## Step 2: Verify (10 seconds)

```bash
make test
```

**Expected Output**:
```
[*] Testing UDRL compliance...
[*] Checking x64 object file...
[+] ReflectiveLoader export found - UDRL compliant!
```

✅ **UDRL compliant confirmed!**

---

## Step 3: Load in Cobalt Strike (1 minute)

### Method A: GUI
1. Open Cobalt Strike
2. Click: `Cobalt Strike` → `Script Manager`
3. Click: `Load`
4. Navigate to: `/home/sclmain/SECARCLABS/sh-loaders/BokuLoader/`
5. Select: `BokuLoader_UDRL.cna`
6. Click: `Open`

### Method B: Console
```
load /home/sclmain/SECARCLABS/sh-loaders/BokuLoader/BokuLoader_UDRL.cna
```

**Expected in Script Console**:
```
[BokuLoader] Loading UDRL-compliant BokuLoader...
[BokuLoader] Setting RDLL size to 100K
[BokuLoader] UDRL integration complete
[BokuLoader] 
[BokuLoader] ╔══════════════════════════════════════════════════════════════╗
[BokuLoader] ║  BokuLoader v2.0 - UDRL Compliant                            ║
[BokuLoader] ╠══════════════════════════════════════════════════════════════╣
[BokuLoader] ║  Features:                                                   ║
[BokuLoader] ║  ✓ Call Stack Spoofing                                       ║
[BokuLoader] ║  ✓ IAT Hooking (WinINet, Sleep)                             ║
[BokuLoader] ║  ✓ Direct Syscalls (HellsGate/HalosGate)                    ║
[BokuLoader] ║  ✓ Multiple Allocators (4 methods)                          ║
[BokuLoader] ║  ✓ Import Stomping & Header Zeroing                         ║
[BokuLoader] ╚══════════════════════════════════════════════════════════════╝
```

✅ **Script loaded successfully!**

---

## Step 4: Generate Beacon (30 seconds)

### GUI Method
1. Click: `Attacks` → `Packages` → `Windows Executable (S)`
2. Select listener
3. Select output path
4. Click: `Generate`

### Script Console Method
```
generate-beacon x64 /tmp/beacon.exe
```

**Check Script Console for**:
```
[BokuLoader] BEACON_RDLL_GENERATE hook called for architecture: x64
[BokuLoader] Read object file: XXXXX bytes
[BokuLoader] Successfully extracted x64 loader: YYYY bytes
[BokuLoader] Loader features:
[BokuLoader]   - Call stack spoofing
[BokuLoader]   - IAT hooking (13 hooks)
[BokuLoader]   - Direct syscalls (HellsGate/HalosGate)
[BokuLoader]   - Multiple allocators (VirtualAlloc/Heap/MapViewOfFile/ModuleStomp)
[BokuLoader]   - Import name stomping
[BokuLoader]   - Header zeroing (NOHEADERCOPY)
```

✅ **Beacon generated with BokuLoader!**

---

## Step 5: Test (2 minutes)

### Execute Beacon
```bash
# On target Windows machine
.\beacon.exe
```

### Verify in Cobalt Strike
1. Beacon should check in
2. Try commands:
   ```
   sleep 5
   pwd
   getuid
   ps
   ```

✅ **Beacon working!**

---

## Common Issues

### Issue: "BokuLoader.x64.o not found"

**Solution**:
```bash
cd /home/sclmain/SECARCLABS/sh-loaders/BokuLoader
make clean
make
```

### Issue: "ReflectiveLoader not found"

**Solution**:
```bash
objdump -t dist/BokuLoader.x64.o | grep ReflectiveLoader
# Should show the symbol
# If not, rebuild:
make clean && make
```

### Issue: Beacon crashes immediately

**Check**:
1. Malleable C2 profile `userwx` setting
2. Allocator compatibility
3. Test with default profile first

**Solution**:
```
# In your C2 profile
stage {
    set userwx "true";      # For default sleepmask
    set allocator "VirtualAlloc";  # Start with default
}
```

---

## Features Overview

### What You Get

| Feature | Description |
|---------|-------------|
| **Call Stack Spoofing** | Hides real call origins in stack traces |
| **IAT Hooking** | Hooks WinINet APIs and Sleep for evasion |
| **Direct Syscalls** | Bypasses userland hooks via HellsGate/HalosGate |
| **Multiple Allocators** | Choose VirtualAlloc, Heap, MapViewOfFile, or Module Stomping |
| **Import Stomping** | Removes readable import strings from memory |
| **Header Zeroing** | First 0x1000 bytes are zeros (NOHEADERCOPY) |
| **XOR Obfuscation** | Optional XOR encoding via C2 profile |

### Architecture Support

- ✅ **x64**: Fully supported
- ❌ **x86**: Not supported

---

## Malleable C2 Profile Examples

### Example 1: Default (VirtualAlloc, RWX)
```
stage {
    set userwx "true";
    set allocator "VirtualAlloc";
}
```

### Example 2: Heap Allocation
```
stage {
    set userwx "true";
    set allocator "HeapAlloc";
}
```

### Example 3: Module Stomping
```
stage {
    set userwx "true";
    set allocator "HeapAlloc";
    set module_x64 "mshtml.dll";  # Requires specific setup
}
```

### Example 4: With Sleep Mask
```
stage {
    set userwx "false";       # RW+RX with Ekko sleepmask
    set sleep_mask "true";
    set allocator "VirtualAlloc";
}
```

---

## Quick Commands Reference

```bash
# Build
make

# Test
make test

# Clean and rebuild
make clean && make

# Check size
ls -lh dist/BokuLoader.x64.o

# Verify export
objdump -t dist/BokuLoader.x64.o | grep ReflectiveLoader

# Check symbols
objdump -t dist/BokuLoader.x64.o | head -20
```

---

## File Locations

| File | Path |
|------|------|
| Source Code | `src/BokuLoader.c`, `src/BokuLoader.h` |
| Compiled Object | `dist/BokuLoader.x64.o` |
| Aggressor Script | `BokuLoader_UDRL.cna` |
| Build System | `Makefile` |
| Documentation | `*.md` files in root |

---

## Documentation

| Document | When to Read |
|----------|--------------|
| **QUICK_START.md** | This file - getting started |
| **UDRL_COMPLIANT_README.md** | Overview and features |
| **UDRL_INTEGRATION.md** | Detailed integration guide |
| **UDRL_COMPLIANCE_SUMMARY.md** | Quick reference card |
| **UDRL_COMPLIANCE_ANALYSIS.md** | Technical deep dive |
| **CHANGES_SUMMARY.md** | What changed for UDRL compliance |

---

## Next Steps

1. ✅ **Built**: You've built BokuLoader
2. ✅ **Tested**: You've verified UDRL compliance
3. ✅ **Loaded**: Script is loaded in Cobalt Strike
4. ✅ **Generated**: Beacon created with BokuLoader
5. ⏳ **Deploy**: Use in your red team operations

### Advanced Usage

For advanced configuration and features, see:
- `UDRL_INTEGRATION.md` - Complete integration guide
- Malleable C2 profile configuration
- Custom allocator testing
- Memory protection configuration

---

## Support

### Getting Help

1. **Documentation**: Check the docs in this directory
2. **Troubleshooting**: See `UDRL_INTEGRATION.md` 
3. **Build Issues**: Review `Makefile` and build output
4. **Runtime Issues**: Check Cobalt Strike Script Console

### Verification Checklist

```
[ ] Built successfully (make)
[ ] Test passes (make test)
[ ] ReflectiveLoader symbol present
[ ] Size under 100KB (~20KB expected)
[ ] Aggressor script loads without errors
[ ] Beacon generates successfully
[ ] BokuLoader extraction logged in Script Console
[ ] Beacon executes and checks in
[ ] Commands work correctly
```

---

## That's It!

You now have a fully functional UDRL-compliant BokuLoader integrated with Cobalt Strike.

**Enjoy your enhanced beacon evasion! 🎉**

---

**Quick Start Guide**  
**Version**: 2.0 (UDRL Compliant)  
**Last Updated**: 2025-10-10  
**Time to Complete**: ~5 minutes
