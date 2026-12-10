## Called by R CMD INSTALL through configure or configure.win.
args <- commandArgs(TRUE)
windows <- args[1L] == "windows"
args <- args[-1L]
version <- read.dcf("DESCRIPTION", fields = "Version")[1L]
major <- as.character(package_version(version)$major)
fail <- function(...) stop(..., call. = FALSE)

option <- function(name, env, default = "") {
    key <- paste0("--with-jags-", name, "=")
    value <- args[substr(args, 1L, nchar(key)) == key]
    if (length(value)) substring(tail(value, 1L), nchar(key) + 1L)
    else Sys.getenv(env, default)
}

header.version <- function(include) {
    path <- file.path(include, "version.h")
    if (!file.exists(path)) return(NA_character_)
    lines <- readLines(path, warn = FALSE)
    component <- function(name) {
        pattern <- paste0("^\\s*#\\s*define\\s+JAGS_", name, "\\s+([0-9]+).*")
        match <- grep(pattern, lines, value = TRUE)
        if (length(match) != 1L) return(NA_character_)
        sub(pattern, "\\1", match)
    }
    parts <- vapply(c("MAJOR", "MINOR", "PATCH"), component, "")
    if (anyNA(parts)) NA_character_ else paste(parts, collapse = ".")
}

unix.config <- function() {
    prefix <- option("prefix", "JAGS_PREFIX")
    explicit <- nzchar(prefix) || nzchar(option("includedir", "JAGS_INCLUDEDIR")) ||
        nzchar(option("libdir", "JAGS_LIBDIR"))
    pkg <- Sys.getenv("PKG_CONFIG", "pkg-config")
    mac <- Sys.info()[["sysname"]] == "Darwin"
    if (mac && !nzchar(Sys.which(pkg)) && pkg == "pkg-config") {
        pkg <- "/opt/jags/versions/pkgconf-lite/current/bin/pkg-config"
    }
    pc <- function(arg) {
        result <- suppressWarnings(system2(pkg, c(arg, "jags"), stdout = TRUE,
                                           stderr = FALSE))
        if (is.null(attr(result, "status"))) paste(result, collapse = " ") else ""
    }
    found <- ""
    if (!explicit && nzchar(Sys.which(pkg))) {
        original <- Sys.getenv("PKG_CONFIG_PATH")
        paths <- original
        if (mac && !nzchar(Sys.getenv("PKG_CONFIG_SYSROOT_DIR"))) {
            paths <- c(paths, paste(c(original, "/usr/local/lib/pkgconfig"), collapse = ":"),
                       paste0("/opt/jags/lib/pkgconfig-", major))
        }
        for (path in unique(paths)) {
            Sys.setenv(PKG_CONFIG_PATH = path)
            detected <- pc("--modversion")
            if (!nzchar(detected)) next
            found <- detected
            if (as.character(package_version(found)$major) != major) next
            root <- pc("--variable=prefix")
            lib <- pc("--variable=libdir")
            mod <- pc("--variable=moduledir")
            libs <- pc("--libs")
            if (!nzchar(root) || !nzchar(lib) || !nzchar(libs))
                fail("Incomplete jags.pc for JAGS ", found)
            if (!nzchar(mod)) mod <- file.path(lib, "JAGS", paste0("modules-", major))
            return(list(root = root, lib = lib, mod = mod, cpp = pc("--cflags"),
                        libs = libs, version = found))
        }
    }
    if (nzchar(found) && !explicit)
        fail("Found JAGS ", found, "; rjags ", version, " requires JAGS ", major, ".x")
    if (!explicit && as.integer(major) >= 5L)
        fail("Cannot locate jags.pc for JAGS ", major, ".x. Set PKG_CONFIG_PATH or JAGS_PREFIX.")
    if (!nzchar(prefix)) {
        bin <- Sys.which("jags")
        if (!nzchar(bin)) fail("Set JAGS_PREFIX to the JAGS ", major, " installation.")
        prefix <- dirname(dirname(bin))
    }
    inc <- file.path(option("includedir", "JAGS_INCLUDEDIR", file.path(prefix, "include")), "JAGS")
    lib <- option("libdir", "JAGS_LIBDIR", file.path(prefix, Sys.getenv("LIBnn", "lib")))
    detected <- header.version(inc)
    if (is.na(detected) || as.character(package_version(detected)$major) != major)
        fail("Expected JAGS ", major, ".x headers in ", inc, "; found ", detected)
    list(root = prefix, lib = lib, mod = file.path(lib, "JAGS", paste0("modules-", major)),
         cpp = paste0("-I", shQuote(inc, "sh")), libs = paste0("-L", shQuote(lib, "sh"), " -ljags"),
         version = detected)
}

windows.config <- function() {
    root <- Sys.getenv("JAGS_ROOT")
    if (!nzchar(root)) {
        ## Honor JAGS_ROOT in the same site/user Makevars used by R.
        files <- c(tools::makevars_site(), tools::makevars_user())
        if (length(files)) {
            query <- system2(Sys.getenv("MAKE", "make"),
                             c("-s", paste("-f", shQuote(files)), "-f - print-jags-root"),
                             input = c("print-jags-root:", "\t@echo \"$(JAGS_ROOT)\""),
                             stdout = TRUE)
            if (!is.null(attr(query, "status"))) fail("Cannot read JAGS_ROOT from Makevars")
            root <- paste(query, collapse = "")
        }
    }
    if (!nzchar(root)) root <- Sys.getenv("JAGS_HOME")
    root <- sub("^/([A-Za-z])/", "\\1:/", chartr("\\", "/", gsub('"', "", root, fixed = TRUE)))
    bases <- if (nzchar(root)) root else
        file.path(c(Sys.getenv("ProgramFiles", "C:/Program Files"),
                    Sys.getenv("ProgramFiles(x86)", "C:/Program Files (x86)")), "JAGS")
    if (nzchar(root) && file.exists(file.path(root, "include", "version.h")))
        bases <- dirname(root)
    candidates <- unique(c(root[nzchar(root)], unlist(lapply(bases, function(base)
        Sys.glob(file.path(base, "JAGS*"))))))
    versions <- vapply(file.path(candidates, "include"), header.version, "")
    valid <- which(!is.na(versions) & sub("\\..*", "", versions) == major)
    if (!length(valid)) fail("Cannot find JAGS ", major, ".x under ",
                             paste(bases, collapse = ", "), ". Set JAGS_ROOT.")
    i <- if (nzchar(root) && 1L %in% valid) 1L else
        valid[order(package_version(versions[valid]), decreasing = TRUE)[1L]]
    root <- normalizePath(candidates[i], winslash = "/", mustWork = TRUE)
    list(root = root, cpp = paste0('-I"', root, '/include"'),
         libs = paste0('-L"', root, '$(R_ARCH)/bin" -ljags-', major), version = versions[i])
}

cfg <- if (windows) windows.config() else unix.config()
if (!windows) {
    rpath <- tail(args[args %in% c("--enable-rpath", "--enable-rpath=yes",
                                   "--disable-rpath", "--enable-rpath=no")], 1L)
    if (length(rpath) && rpath %in% c("--enable-rpath", "--enable-rpath=yes")) {
        if (Sys.info()[["sysname"]] != "Linux") fail("--enable-rpath requires Linux")
        cfg$libs <- paste(cfg$libs, "-Xlinker -rpath -Xlinker", shQuote(cfg$lib, "sh"))
    }
    startup <- readLines("R/unix/zzz.R.in")
    literal <- function(x) encodeString(unname(x), quote = '"')
    startup <- gsub('"@JAGS_ROOT@"', literal(cfg$root), startup, fixed = TRUE)
    startup <- gsub('"@JAGS_MODDIR@"', literal(cfg$mod), startup, fixed = TRUE)
    writeLines(startup, "R/unix/zzz.R")
}

## Store the downstream flags as string literals, including link options containing commas.
cstring <- function(x) encodeString(unname(x), quote = '"')
libs <- paste(cfg$libs, if (windows) "-ljrmath-0" else "-ljrmath")
if (windows) {
    parts <- strsplit(libs, "$(R_ARCH)", fixed = TRUE)[[1L]]
    libs <- paste(cstring(parts), collapse = " RJAGS_ARCH ")
} else libs <- cstring(libs)
writeLines(c(paste("#define RJAGS_EXPECTED_MAJOR", major),
             paste("#define RJAGS_ROOT", cstring(cfg$root)),
             paste("#define RJAGS_CPPFLAGS", cstring(cfg$cpp)),
             paste("#define RJAGS_LIBS", libs)), "src/rjags-build.h")

## R puts its own LDFLAGS before PKG_LIBS. Pin a native shared library when
## jags.pc requests -ljags, so another -L directory cannot substitute its ABI.
## Keep pkg-config's original linker flags for downstream package Makevars.
link <- cfg$libs
if (!windows && !nzchar(Sys.getenv("PKG_CONFIG_SYSROOT_DIR"))) {
    suffix <- if (Sys.info()[["sysname"]] == "Darwin") ".dylib" else ".so"
    shared <- file.path(cfg$lib, paste0("libjags", suffix))
    if (file.exists(shared))
        link <- sub("(?<!\\S)-ljags(?!\\S)", shQuote(shared, "sh"), link, perl = TRUE)
}
makevars <- function(file, cxx = "") {
    flags <- c(paste("PKG_CPPFLAGS =", cfg$cpp), paste("PKG_LIBS =", link),
               paste("PKG_CXXFLAGS =", cxx),
               paste0("PKG_CFLAGS = '-DRJAGS_CXXFLAGS=", cstring(cxx), "'",
                      if (windows) " '-DRJAGS_ARCH=\"$(R_ARCH)\"'"))
    ## Rebuild the callers of the generated header on an in-place reinstall.
    writeLines(c(flags, "", "all: $(SHLIB)", "jags.o parallel.o jags_abi.o: rjags-build.h",
                 if (file.exists("src/flags.c")) "flags.o: rjags-build.h"), file)
}
if (windows) {
    makevars("src/Makevars.win", if (major == "4") "-D_GLIBCXX_USE_CXX11_ABI=0" else "")
    makevars("src/Makevars.ucrt")
} else makevars("src/Makevars")
message("Configuring rjags ", version, " with JAGS ", cfg$version, " in ", cfg$root)
