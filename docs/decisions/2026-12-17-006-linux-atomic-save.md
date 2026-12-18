# 006 — Which Linux file systems count as atomic for `kit.io` save

Date: 2026-12-17. Status: accepted (agent call; the owner may overturn).

`save` reports `saved` only where `rename(2)` over an existing file is atomic and survives a crash after the
`fsync` of file and directory. On Linux that is the local journaled or copy-on-write file systems: ext2/3/4 (one
magic number), xfs, btrfs, f2fs, zfs, bcachefs, and tmpfs (atomic, though not durable). Everything else — NFS, CIFS/SMB,
FUSE, overlayfs, vfat/exFAT/NTFS — saves the same way and reports `savedNotAtomic`. Linux has no `F_FULLFSYNC`; its
`fsync` already flushes the drive cache, so `fullSync` is false there. Layouts were measured with `zig cc` on x86-64
glibc; arm64 uses the generic `struct stat` layout (unmeasured).
