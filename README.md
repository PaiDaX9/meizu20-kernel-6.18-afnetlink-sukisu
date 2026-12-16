# Meizu 20 (M2381) LTS AK3: SukiSU-Nova + AF_NETLINK

Downstream of
[`meizu20-m2381/android_kernel_meizu_m2381-gki-build`](https://github.com/meizu20-m2381/android_kernel_meizu_m2381-gki-build)
that builds only the ACK 6.18-lts AnyKernel3 package for the Meizu 20 (M2381).
This repository is scoped to **SukiSU-Nova and the AF_NETLINK SELinux repair
only**.  It keeps the Meizu 20 partition layout, device modules, fastmod loader
and runtime payload layout of the baseline package.

## Latest release

- Release:
  [sukisu-afnetlink-6.18.67-4k-g75ebc8115ac5](https://github.com/PaiDaX9/meizu20-kernel-6.18-afnetlink-sukisu/releases/tag/sukisu-afnetlink-6.18.67-4k-g75ebc8115ac5)
- Built by GitHub Actions run
  [49403519018](https://github.com/PaiDaX9/meizu20-kernel-6.18-afnetlink-sukisu/actions/runs/49403519018)
  (workflow commit `057a8199f027e83ecfe792bb892a1167ff6475a8`).
- Kernel release: `6.18.67-4k-g75ebc8115ac5`.
- AK3 SHA-256:
  `475cbc779564b3d92de7718f8027efc938b466dee6ef6175f43d3b3d9640c22b`.
- SukiSU-Nova manager APK:
  `SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk`, SHA-256
  `1202adb835a64d8b3df703da7884a2966f8728c131cffb29fb5f48d31d81ac85`.
- The device owner has confirmed that this package boots normally on a
  Meizu 20.

Release assets:

- `meizu20-ak3-lts-sukisu-afnetlink.zip` - the exact Actions artifact bundle
  (complete AK3, manager APK, `BUILD-INFO.txt` and `SHA256SUMS.txt`).
- `meizu20-ak3-lts-6.18.67-4k-g75ebc8115ac5-sukisu-afnetlink-full.zip` - the
  standalone flashable AK3 from that artifact.
- `SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk` - the matching manager APK.

## Changes in this downstream

- **Root manager**: BakaSU is removed from the kernel tree and replaced with
  SukiSU-Nova `v3.0.0` (commit
  `c60f21b9e00e35e898f8d21e0612465b76b9beec`), built into the kernel.
- **Manager userspace**: the workflow bundles the official SukiSU-Nova
  `v3.0.0` arm64 manager APK and its matching `ksud`.  The AK3 installer
  always replaces `/data/adb/ksud` instead of keeping an older UAPI-6 binary.
- **SELinux / AF_NETLINK**: the ACK tree receives the Android 16 SELinux
  netlink permission behavior for `RTM_GETLINK` and `RTM_GETNEIGH`:
  `nlmsg_readpriv` and `nlmsg_getneigh` are restored, the policy config bits
  are read and preserved when a policy is written, and the route socket
  permission map is updated when the policy is loaded.
- **Module BTF**: `CONFIG_DEBUG_INFO_BTF_MODULES` is disabled to fit the
  memory-constrained 2-core/8 GB GitHub-hosted runner used for validation.
  `CONFIG_DEBUG_INFO_BTF=y` (vmlinux BTF) is retained, and the SukiSU BTF
  lookup only reads vmlinux BTF.
- **Module ABI check**: the optional full-DWARF `pahole` comparison of
  `cfg80211.ko` and `kiwi_v2.ko` is skipped on that runner; the modules are
  still built from the same pinned source and kernel headers.  Run
  `scripts/check-cfg80211-abi.sh` on a larger runner when full layout
  confirmation is required.

Pinned inputs:

| Input | Revision |
| --- | --- |
| ACK 6.18-lts | `0acdc4db7584e1c5090d35e600c1101bef2f4a82` |
| Out-of-tree modules | `b858dff4067627ce596551b78de7c3795ae8dc0a` |
| SukiSU-Nova | `c60f21b9e00e35e898f8d21e0612465b76b9beec` (`v3.0.0`) |
| AOSP SELinux reference | `android16-6.12` / `105b5745f1d771060aa9fb7f75821f69bb2298fd` |

The SELinux patch preserves the Android 16 permission ordering
(`nlmsg_read`, `nlmsg_write`, `nlmsg_readpriv`, `nlmsg_getneigh`) and keeps
the Android 17 xperm `nlmsg` permission after it for this Android 16 (API 36)
userspace.  It is intentionally not a blind copy of a newer AOSP classmap.

## Building

The repository is built with GitHub Actions:

1. Open **Actions -> Build Meizu 20 LTS AK3 (SukiSU-Nova + AF_NETLINK)**.
2. Run the workflow with its pinned defaults.
3. Download the `meizu20-ak3-lts-sukisu-afnetlink` artifact.

The artifact contains:

- the complete AK3 zip;
- the matching SukiSU-Nova manager APK;
- `BUILD-INFO.txt` with the exact source revisions and hashes;
- `SHA256SUMS.txt` for the two files.

The workflow:

- applies `patches/0001-selinux-restore-android-netlink-permissions.patch`
  to the pinned ACK tree;
- removes `BakaSU/` and installs the SukiSU-Nova kernel under
  `ack-6.18-lts/drivers/kernelsu`;
- builds the kernel, in-tree modules and all out-of-tree Meizu 20 modules;
- repacks boot, vendor_boot and init_boot, regenerates the runtime module
  payload and validates the resulting AnyKernel3 zip.

The ACK tree is committed inside the job so the generated kernel release does
not carry a `-dirty` suffix.  The resulting release string is therefore the
new downstream commit, not the upstream `0acdc4db7584` string.

## Flashing and migration

This package requires a currently rooted, booted Android system for
installation, just like the baseline AK3 package.

Before flashing:

1. Install the accompanying SukiSU-Nova manager APK
   (`com.sukisu.nova`).
2. Back up `/data/adb/ksu`, `/data/adb/modules` and any existing manager
   data.
3. Keep the manager APK and a fastboot-capable recovery path available.

The AK3 updater backs up `boot`, `init_boot`, `vendor_boot` and `dtbo` to
`/sdcard/m2381-ak3-backup-<timestamp>/`.  After rebooting, open the
SukiSU-Nova manager, grant root, and check the runtime payload log at
`/data/adb/m2381_kernel_6.18lts/load.log`.

The installer warns if `com.sukisu.nova` is not installed, because a kernel
compiled for SukiSU-Nova is not managed by the BakaSU manager.

## Verification

The authoritative build is the GitHub Actions run recorded above.  The
workflow checks the kernel image, package labels, the `ksud` hash and the
module dependency/CRC data.  The owner additionally confirmed that this build
boots on a Meizu 20.

Real-device checks still worth running after root is granted:

```sh
adb shell getenforce
adb shell uname -r
adb shell su -c 'id'
adb shell su -c 'tail /data/adb/m2381_kernel_6.18lts/load.log'
```

Re-run Duck Detector after boot and then again after granting root, so the
policy-reload path is exercised.  Replacing BakaSU with SukiSU-Nova is not,
by itself, a guarantee that the app will stop reporting a native-root trace.

## Updating

Keep the workflow inputs pinned.  When upstream changes are needed:

1. update one input at a time;
2. rebase the small patch in `patches/`;
3. run the workflow and retain the last known-good artifact;
4. only then move the pins and update this README.

The upstream repository is not modified by this workflow.

## Upstream

- Build engine:
  <https://github.com/meizu20-m2381/android_kernel_meizu_m2381-gki-build>
- ACK 6.18-lts:
  <https://github.com/meizu20-m2381/android_kernel_meizu_m2381-ack-6.18-lts>
- Out-of-tree modules:
  <https://github.com/meizu20-m2381/android_kernel_meizu_m2381-modules>
- SukiSU-Nova:
  <https://github.com/SukiSU-Nova/SukiSU-Nova>
