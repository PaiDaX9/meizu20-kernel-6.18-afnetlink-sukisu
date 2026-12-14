#!/usr/bin/env bash
# Prepare a pinned ACK 6.18-lts tree for SukiSU-Nova and the AF_NETLINK repair.
set -euo pipefail

if [ "$#" -ne 3 ]; then
  echo "Usage: $0 <ack-dir> <sukisu-nova-dir> <patches-dir>" >&2
  exit 1
fi

ACK_DIR="$1"
SUKISU_DIR="$2"
PATCHES_DIR="$3"

test -d "$ACK_DIR/.git"
test -f "$ACK_DIR/drivers/Makefile"
test -f "$ACK_DIR/drivers/Kconfig"
test -d "$SUKISU_DIR/kernel"

grep -Fq 'obj-$(CONFIG_KSU) += kernelsu/' "$ACK_DIR/drivers/Makefile"
grep -Fq 'source "drivers/kernelsu/Kconfig"' "$ACK_DIR/drivers/Kconfig"

# BakaSU is wired in through BakaSU/kernel and a drivers/kernelsu symlink.
rm -rf "$ACK_DIR/drivers/kernelsu" "$ACK_DIR/BakaSU"

# Install SukiSU-Nova as the built-in KSU driver.  The ACK tree already has
# the drivers/Makefile and drivers/Kconfig entries that point at this path.
cp -a "$SUKISU_DIR/kernel" "$ACK_DIR/drivers/kernelsu"

# SukiSU-Nova's kernel/include/uapi is a symlink to the repository-level
# uapi/ directory.  The ACK tree stores the driver at drivers/kernelsu, so
# replace that link with a real copy of the UAPI headers.
rm -rf "$ACK_DIR/drivers/kernelsu/include/uapi"
mkdir -p "$ACK_DIR/drivers/kernelsu/include/uapi"
cp -a "$SUKISU_DIR/uapi/." "$ACK_DIR/drivers/kernelsu/include/uapi/"

for patch in "$PATCHES_DIR"/0*.patch; do
  test -f "$patch"
  echo "Applying $(basename "$patch")"
  git -C "$ACK_DIR" apply "$patch"
done

# The pinned ACK source carries host paths in these trace headers.  Make the
# build independent of the author's old local checkout path.
sed -i 's|#define TRACE_INCLUDE_PATH /root/meizu20/.*|#define TRACE_INCLUDE_PATH ../../kernel/sched/walt|' \
  "$ACK_DIR/kernel/sched/walt/trace.h" \
  "$ACK_DIR/kernel/sched/walt/perf_trace_counters.h"

test ! -e "$ACK_DIR/BakaSU"
test -d "$ACK_DIR/drivers/kernelsu"
test ! -L "$ACK_DIR/drivers/kernelsu"
test -f "$ACK_DIR/drivers/kernelsu/include/uapi/app_profile.h"
grep -Fq '"nlmsg_readpriv", "nlmsg_getneigh", "nlmsg"' \
  "$ACK_DIR/security/selinux/include/classmap.h"
grep -Fq 'selinux_nlmsg_init' "$ACK_DIR/security/selinux/nlmsgtab.c"
grep -Fq 'POLICYDB_CONFIG_ANDROID_NETLINK_ROUTE' \
  "$ACK_DIR/security/selinux/ss/policydb.h"

# Keep the generated kernel release free of "-dirty" and make the source
# snapshot identify the exact downstream changes used for the build.
git -C "$ACK_DIR" add -A
git -C "$ACK_DIR" add -f drivers/kernelsu
git -C "$ACK_DIR" -c user.name="M2381 Builder" \
  -c user.email="m2381-builder@users.noreply.github.com" \
  commit -q -m "M2381: restore Android netlink checks and use SukiSU-Nova"

test -z "$(git -C "$ACK_DIR" status --porcelain)"
echo "Prepared ACK commit: $(git -C "$ACK_DIR" rev-parse HEAD)"
