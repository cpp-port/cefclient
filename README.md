# Windows CEF redistributable

`build_external cefclient` installs the pinned CEF 109.1.13 SDK for x64
Release and Debug. Pass `--preset windows-release` or
`--preset windows-debug` to select one. CEF and Chromium come from the
official prebuilt SDK. The build compiles the C++ wrapper against that SDK.

The installer verifies the published archive checksum, reuses the sibling
`operating_system/external_build/cefclient` cache, and stages files in
`../operating_system/storage-windows/<architecture>/<configuration>`.

- `binary/` contains the DLLs, snapshots, resource packs, locale files, and license.
- `library/` contains `libcef.lib` and `libcef_dll_wrapper.lib`.
- `include/` contains the SDK headers. Add the configuration directory to
  the include search path for CEF's `include/cef_*.h` spelling.

The standalone `cefclient_build` CMake target supports MSVC x64 and ARM64.
Configure using a single-configuration generator with `CMAKE_BUILD_TYPE`
set to `Debug` or `Release`. Override `CEF_SDK_ROOT` to use a matching
extracted SDK, `CEF_CACHE_ROOT` for the download and wrapper cache,
`CEF_STORAGE_ROOT` for deployment, or `CEF_PLATFORM_TOOLSET` for the
wrapper compiler toolset. XP/ReactOS presets skip CEF.

The Windows cefclient project calls the same [existing installer](setup.ps1) and stages
CEF runtime assets beside the application before linking.

## Standalone port layout

Repository: `cpp-port/cefclient`; submodule: `port/common/cefclient`.
The root contains `external_build.txt`, standalone presets, phase driver
`configure.cmake` and `stage-outputs.cmake`. No sibling formula files are needed.
The migration preserves the existing CEF 109.1.13 pin and published SHA-1
archive verification in the unchanged installer. The prebuilt `libcef.dll`
and its import library retain their upstream ABI names; the wrapper is static
because it is CEF's required C++ adapter. CEF itself is not rebuilt here.

Use `cmake --preset windows-debug` and `cmake --build --preset windows-debug`
from an MSVC developer environment. Release uses `windows-release`. XP presets
retain the explicit unsupported-platform skip. `EXTERNAL_BUILD_ROOT` selects
the shared source/cache and `.build/cefclient/msvc/<arch>/<config>` workspace.
`EXTERNAL_BUILD_HEADER_STORAGE_ROOT` can select the consumer's storage root.

Consumers declare this package in `_port.txt`:

```text
externalize_build common/cefclient
```

Preparation uses `--install port/common/cefclient` by default and `--build`
when the sibling `operating_system/build_storage_windows.txt` marker exists.

Migration validation: native MSVC x64 configure/generation and isolated SDK
staging checks passed. OpenSSL and FFmpeg XP/MinGW32 MSVCRT profiles configured;
CEF's XP skip was exercised. Upstream libraries and the CEF wrapper were not
rebuilt as part of this repository-layout migration. ARM64 and actual
ReactOS/Windows XP runtime execution remain unverified.
