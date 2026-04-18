const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const linkage = b.option(std.builtin.LinkMode, "linkage", "Linkage type for the library") orelse .static;
    const build_compression = b.option(bool, "ZSTD_BUILD_COMPRESSION", "BUILD COMPRESSION MODULE") orelse true;
    const build_decompression = b.option(bool, "ZSTD_BUILD_DECOMPRESSION", "BUILD DECOMPRESSION MODULE") orelse true;
    const build_dictbuilder = b.option(bool, "ZSTD_BUILD_DICTBUILDER", "BUILD DICTBUILDER MODULE") orelse true;
    const build_deprecated = b.option(bool, "ZSTD_BUILD_DEPRECATED", "BUILD DEPRECATED MODULE") orelse false;

    const zstd_dep = b.dependency("zstd", .{});

    const flags = .{""};

    const zstd_mod = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    zstd_mod.addCSourceFiles(.{
        .root = zstd_dep.path("lib/common"),
        .files = &common_sources,
        .flags = &flags,
    });
    if (build_compression) {
        zstd_mod.addCSourceFiles(.{
            .root = zstd_dep.path("lib/compress"),
            .files = &compress_sources,
            .flags = &flags,
        });
    }
    if (build_decompression) {
        zstd_mod.addCSourceFiles(.{
            .root = zstd_dep.path("lib/decompress"),
            .files = &decompress_sources,
            .flags = &flags,
        });
        if (target.result.cpu.arch == .x86_64) {
            zstd_mod.addCSourceFiles(.{
                .root = zstd_dep.path("lib/decompress"),
                .files = &.{"huf_decompress_amd64.S"},
                .flags = &flags,
            });
        } else {
            zstd_mod.addCMacro("ZSTD_DISABLE_ASM", "");
        }
    }
    if (build_dictbuilder) {
        zstd_mod.addCSourceFiles(.{
            .root = zstd_dep.path("lib/dictbuilder"),
            .files = &dictbuilder_sources,
            .flags = &flags,
        });
    }
    if (build_deprecated) {
        zstd_mod.addCSourceFiles(.{
            .root = zstd_dep.path("lib/deprecated"),
            .files = &deprecated_sources,
            .flags = &flags,
        });
    }

    const zstd = b.addLibrary(.{
        .name = "zstd",
        .root_module = zstd_mod,
        .linkage = linkage,
    });
    zstd.installHeader(zstd_dep.path("lib/zdict.h"), "zdict.h");
    zstd.installHeader(zstd_dep.path("lib/zstd_errors.h"), "zstd_errors.h");
    zstd.installHeader(zstd_dep.path("lib/zstd.h"), "zstd.h");
    b.installArtifact(zstd);
}

const common_sources = .{
    "debug.c",
    "entropy_common.c",
    "error_private.c",
    "fse_decompress.c",
    "pool.c",
    "threading.c",
    "xxhash.c",
    "zstd_common.c",
};

const compress_sources = .{
    "fse_compress.c",
    "hist.c",
    "huf_compress.c",
    "zstdmt_compress.c",
    "zstd_compress.c",
    "zstd_compress_literals.c",
    "zstd_compress_sequences.c",
    "zstd_compress_superblock.c",
    "zstd_double_fast.c",
    "zstd_fast.c",
    "zstd_lazy.c",
    "zstd_ldm.c",
    "zstd_opt.c",
    "zstd_preSplit.c",
};

const decompress_sources = .{
    "huf_decompress.c",
    "zstd_ddict.c",
    "zstd_decompress.c",
    "zstd_decompress_block.c",
};

const dictbuilder_sources = .{
    "cover.c",
    "divsufsort.c",
    "fastcover.c",
    "zdict.c",
};

const deprecated_sources = .{
    "zbuff_common.c",
    "zbuff_compress.c",
    "zbuff_decompress.c",
};
