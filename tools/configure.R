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

## Accept both configure spellings: --host=TRIPLE and --host TRIPLE.
triplet <- function(name, default) {
    key <- paste0("--", name)
    i <- tail(which(args == key | startsWith(args, paste0(key, "="))), 1L)
    if (!length(i)) return(default)
    value <- if (args[i] == key) args[i + 1L] else substring(args[i], nchar(key) + 2L)
    if (is.na(value) || !nzchar(value) || startsWith(value, "-"))
        fail(key, " requires a platform triplet")
    value
}

platform <- function(x) {
    x <- sub("^arm64-", "aarch64-", x)
    x <- sub("-(pc|unknown)-linux", "-linux", x)
    sub("-darwin[0-9.]+$", "-darwin", x)
}

build <- triplet("build", R.version$platform)
host <- triplet("host", build)
cross <- !Sys.getenv("PKG_CONFIG_SYSROOT_DIR") %in% c("", "/") ||
    platform(host) != platform(build)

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
    if (is.na(parts[["MAJOR"]])) return(NA_character_)
    if (!any(is.na(parts))) return(paste(parts, collapse = "."))
    ## JAGS 4 headers contain just JAGS_MAJOR. Windows installers name
    ## their installation directory JAGS-x.y.z, which orders sibling installs.
    directory <- basename(dirname(include))
    pattern <- paste0("^JAGS-(", parts[["MAJOR"]], "\\.\\d+\\.\\d+)$")
    if (grepl(pattern, directory)) sub(pattern, "\\1", directory) else parts[["MAJOR"]]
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
        ## Include system -L directories in the order declared by jags.pc.
        Sys.setenv(PKG_CONFIG_ALLOW_SYSTEM_LIBS = "1")
        original <- Sys.getenv("PKG_CONFIG_PATH")
        paths <- original
        if (mac && !cross) {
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
            ## JAGS 2 used its full version in the installed module directory.
            ## Old jags.pc files sometimes report an unversioned directory.
            module.version <- if (as.integer(major) < 3L) found else major
            versioned <- file.path(lib, "JAGS", paste0("modules-", module.version))
            if (!nzchar(mod) || (mod == file.path(lib, "JAGS", "modules") && dir.exists(versioned)))
                mod <- versioned
            ## pkg-config emits -L paths with spaces escaped. xargs decodes
            ## those words without executing them as shell commands.
            search <- pc("--libs-only-L")
            dirs <- character()
            if (nzchar(search)) {
                words <- system2("xargs", c("-n", "1", "printf", shQuote("%s\\n")),
                                 input = search, stdout = TRUE)
                if (!is.null(attr(words, "status"))) fail("Invalid search paths in jags.pc")
                dirs <- sub("^-L", "", words[grepl("^-L.", words)])
            }
            return(list(root = root, lib = lib, search = unique(c(dirs, lib)),
                        mod = mod, cpp = pc("--cflags"),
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
    lib <- option("libdir", "JAGS_LIBDIR")
    if (!nzchar(lib)) {
        libnn <- Sys.getenv("LIBnn")
        if (!nzchar(libnn))
            libnn <- system2(file.path(R.home("bin"), "R"), c("CMD", "config", "LIBnn"), stdout = TRUE)
        lib <- file.path(prefix, libnn)
    }
    detected <- header.version(inc)
    ## JAGS 2 and 3 declare the version function without a major macro.
    ## Only the selected installation can supply the missing version.
    pcdir <- file.path(lib, "pkgconfig")
    if (is.na(detected) && as.integer(major) < 4L && file.exists(file.path(inc, "version.h")) &&
        file.exists(file.path(pcdir, "jags.pc")) && nzchar(Sys.which(pkg))) {
        Sys.setenv(PKG_CONFIG_PATH = pcdir, PKG_CONFIG_LIBDIR = pcdir)
        detected <- pc("--modversion")
    }
    if (is.na(detected) || !nzchar(detected))
        fail("Cannot determine the JAGS version from ", inc, " or ", file.path(pcdir, "jags.pc"))
    if (sub("\\..*", "", detected) != major)
        fail("Expected JAGS ", major, ".x headers in ", inc, "; found ", detected)
    module.version <- if (as.integer(major) < 3L) detected else major
    list(root = prefix, lib = lib, search = lib, mod = file.path(lib, "JAGS", paste0("modules-", module.version)),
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
        valid[order(numeric_version(versions[valid]), decreasing = TRUE)[1L]]
    root <- normalizePath(candidates[i], winslash = "/", mustWork = TRUE)
    list(root = root, cpp = paste0('-I"', root, '/include"'),
         version = versions[i])
}

## Resolve JAGS link inputs in the order specified by its .pc file. R places
## user LDFLAGS before PKG_LIBS, so a bare -l can otherwise select a different ABI.
## Preserve other linker arguments, including any grouping or loader options.
library.file <- function(name, directories) {
    suffixes <- if (Sys.info()[["sysname"]] == "Darwin") c(".dylib", ".tbd", ".a") else c(".so", ".a")
    files <- unlist(lapply(directories, file.path, paste0("lib", name, suffixes)), use.names = FALSE)
    files[file.exists(files)][1L]
}

pin.library <- function(flags, name, file) {
    token <- paste0("(?<!\\S)-l", name, "(?!\\S)")
    if (!grepl(token, flags, perl = TRUE)) return(flags)
    if (is.na(file)) fail("Cannot find lib", name, " in the selected JAGS library directories: ",
                          paste(cfg$search, collapse = ", "))
    regmatches(flags, regexpr(token, flags, perl = TRUE)) <- shQuote(file, "sh")
    flags
}

cfg <- if (windows) windows.config() else unix.config()
cstring <- function(x) encodeString(unname(x), quote = '"')
if (!windows) {
    jags.file <- if (cross) NA_character_ else library.file("jags", cfg$search)
    ## Each loadable module must register with the same shared JAGS engine.
    archived <- !is.na(jags.file) && endsWith(jags.file, ".a") &&
        grepl("(^|[[:space:]])-ljags($|[[:space:]])", cfg$libs)
    if (archived ||
        grepl("(^|[/ :])libjags[.]a([[:space:]'\"]|$)", cfg$libs))
        fail("A shared libjags is required to load JAGS modules; found a static archive in ",
             paste(cfg$search, collapse = ", "))
    rpath <- tail(args[args %in% c("--enable-rpath", "--enable-rpath=yes",
                                   "--disable-rpath", "--enable-rpath=no")], 1L)
    if (length(rpath) && rpath %in% c("--enable-rpath", "--enable-rpath=yes")) {
        if (Sys.info()[["sysname"]] != "Linux") fail("--enable-rpath requires Linux")
        runtime.dir <- if (is.na(jags.file)) cfg$lib else dirname(jags.file)
        cfg$libs <- paste(cfg$libs, "-Xlinker -rpath -Xlinker", shQuote(runtime.dir, "sh"))
    }
    startup <- readLines("R/unix/zzz.R.in")
    startup <- gsub('"@JAGS_ROOT@"', cstring(cfg$root), startup, fixed = TRUE)
    for (token in c('"@JAGS_MODDIR@"', '"@JAGS_MODULES@"'))
        startup <- gsub(token, cstring(cfg$mod), startup, fixed = TRUE)
    writeLines(startup, "R/unix/zzz.R")
}

if (windows) {
    ## Use the DLLs from the selected installation. Windows .onLoad
    ## substitutes the runtime JAGS root in the public module flags.
    dll <- function(name) paste0('"', cfg$root, '$(R_ARCH)/bin/lib', name, '.dll"')
    link <- dll(paste0("jags-", major))
    libs <- paste(link, dll("jrmath-0"))
} else {
    link <- cfg$libs
    libs <- paste(link, "-ljrmath")
    if (!cross) {
        link <- pin.library(link, "jags", jags.file)
        libs <- link
        if (file.exists("src/flags.c"))
            libs <- pin.library(paste(link, "-ljrmath"), "jrmath", library.file("jrmath", cfg$search))
    }
}
if (windows) {
    parts <- strsplit(libs, "$(R_ARCH)", fixed = TRUE)[[1L]]
    libs <- paste(cstring(parts), collapse = ' "/" RJAGS_ARCH ')
} else libs <- cstring(libs)
writeLines(c(paste("#define RJAGS_EXPECTED_MAJOR", major),
             paste("#define RJAGS_ROOT", cstring(cfg$root)),
             paste("#define RJAGS_CPPFLAGS", cstring(cfg$cpp)),
             paste("#define RJAGS_LIBS", libs)), "src/rjags-build.h")

makevars <- function(file, cxx = "") {
    flags <- c(paste("PKG_CPPFLAGS =", cfg$cpp), paste("PKG_LIBS =", link),
               paste("PKG_CXXFLAGS =", cxx),
               paste0("PKG_CFLAGS = '-DRJAGS_CXXFLAGS=", cstring(cxx), "'",
                      if (windows) " '-DRJAGS_ARCH=\"$(subst /,,$(R_ARCH))\"'"))
    ## Rebuild the callers of the generated header on an in-place reinstall.
    writeLines(c(flags, "", "all: $(SHLIB)", "jags.o parallel.o jags_abi.o: rjags-build.h",
                 if (file.exists("src/flags.c")) "flags.o: rjags-build.h"), file)
}
if (windows) {
    makevars("src/Makevars.win", if (major == "4") "-D_GLIBCXX_USE_CXX11_ABI=0" else "")
    makevars("src/Makevars.ucrt")
} else makevars("src/Makevars")
message("Configuring rjags ", version, " with JAGS ", cfg$version, " in ", cfg$root)
