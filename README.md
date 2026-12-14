# Meizu 20 (M2381) LTS AK3: SukiSU-Nova + AF_NETLINK repair

Private downstream of
[`meizu20-m2381/android_kernel_meizu_m2381-gki-build`](https://github.com/meizu20-m2381/android_kernel_meizu_m2381-gki-build).
This branch builds only the ACK 6.18-lts AK3 package.  It is based on the
`meizu20-ak3-lts-6.18.67-4k-g0acdc4db7584-full.zip` package and keeps its
Meizu 20 partition layout, device modules, fastmod loader and runtime payload
layout.

## Latest validated build

- Successful GitHub Actions run:
  <https://github.com/z17520/meizu20-kernel-6.18-afnetlink-sukisu/actions/runs/49403519018>
  (workflow commit `057a8199f027e83ecfe792bb892a1167ff6475a8`).
- Kernel release: `6.18.67-4k-g75ebc8115ac5`.
- AK3 SHA256:
  `475cbc779564b3d92de7718f8027efc938b466dee6ef6175f43d3b3d9640c22b`.
- Actions build and checks passed; the downloaded package was independently
  checked with Python scripts on the originating workstation.  It has **not**
  been flashed or booted on a device.

## Changes in this downstream

- **Root manager**: BakaSU is removed from the kernel tree and replaced with
  SukiSU-Nova `v3.0.0` (commit
  `c60f21b9e00e35e898f8d21e0612465b76b9beec`), built into the kernel.
- **Manager userspace**: the workflow bundles the official SukiSU-Nova
  `v3.0.0` arm64 manager APK and its matching `ksud`.  The AK3 installer now
  always replaces `/data/adb/ksud` instead of keeping an older UAPI-6 binary.
- **SELinux / AF_NETLINK**: the ACK tree receives the Android 16 SELinux
  netlink permission behavior for `RTM_GETLINK` and `RTM_GETNEIGH`:
  `nlmsg_readpriv` and `nlmsg_getneigh` are restored, the policy config bits
  are read and preserved when a policy is written, and the route socket
  permission map is updated when the policy is loaded.
- **Out of scope in this build**: KPM, SUSFS and root-hiding options are not
  enabled.  `CONFIG_KPM=y` and the SukiSU SUSFS layer must be added in a
  separate, individually validated change.
- **Module BTF**: `CONFIG_DEBUG_INFO_BTF_MODULES` is disabled so the private
  two-core/8 GB GitHub-hosted runner does not run out of memory while
  generating BTF for the large WLAN module.  `CONFIG_DEBUG_INFO_BTF=y`
  (vmlinux BTF) is retained, and the SukiSU BTF lookup only reads vmlinux
  BTF.
- **Private-runner ABI check**: the optional full-DWARF `pahole` comparison
  of `cfg80211.ko` and `kiwi_v2.ko` is skipped on the two-core/8 GB private
  runner; the modules are still built from the same pinned source and
  kernel headers.  Run `scripts/check-cfg80211-abi.sh` on a larger runner
  when full layout confirmation is required.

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

The private repository is built only by GitHub Actions:

1. Open **Actions → Build Meizu 20 LTS AK3 (SukiSU-Nova + AF_NETLINK)**.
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

This package still requires a currently rooted, booted Android system for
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

There is no local Linux build environment in the originating workspace; the
authoritative build is the GitHub Actions run recorded in `BUILD-INFO.txt`.
The workflow performs static checks on the kernel image, the package labels,
the `ksud` hash and the module dependency/CRC data.  Real-device boot and
Duck Detector checks still have to be performed by the device owner.

Useful device checks:

```sh
adb shell getenforce
adb shell uname -r
adb shell su -c 'id'
adb shell su -c 'tail /data/adb/m2381_kernel_6.18lts/load.log'
```

Re-run Duck Detector after boot and then again after granting root, so the
policy-reload path is exercised.  The expected improvement is in the
AF_NETLINK permission-boundary check.  Replacing BakaSU with SukiSU-Nova is
not, by itself, a guarantee that the app will stop reporting a native-root
trace.

## Updating

Keep the workflow inputs pinned.  When upstream changes are needed:

1. update one input at a time;
2. rebase the small patch in `patches/`;
3. run the workflow and retain the last known-good artifact;
4. only then move the pins and update this README.

The upstream repository is not modified by this workflow.
