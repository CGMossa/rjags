#!/bin/sh
# Usage: sh tools/test-versions.sh EXPECTED-JAGS-VERSION GIT-REVISION...
# Select the matching JAGS installation with PKG_CONFIG_PATH or JAGS_PREFIX.
set -eu
[ "$#" -ge 2 ] || { echo "usage: $0 JAGS-VERSION REVISION..." >&2; exit 2; }
expected=$1
shift
repo=$(git rev-parse --show-toplevel)
work=$(mktemp -d "${TMPDIR:-/tmp}/rjags-matrix.XXXXXX")
echo "Version test files: $work"
platform=$(Rscript --vanilla -e 'cat(R.version$platform)')
i=0
for ref do
    i=$((i + 1))
    dir=$work/$i
    mkdir -p "$dir/src" "$dir/library"
    revision=$(git -C "$repo" rev-parse --verify "$ref^{commit}")
    echo "Testing $revision ($ref) with JAGS $expected"
    git -C "$repo" archive -o "$dir/source.tar" "$revision"
    tar -xf "$dir/source.tar" -C "$dir/src"
    (
        cd "$dir/src"
        # Replace just the build machinery in the historical checkout.
        rm -f configure.ac src/Makevars.in src/Makevars.win.in src/Makevars.ucrt.in \
              src/Makevars.win src/Makevars.ucrt
        mkdir -p tools
        cp "$repo/configure" "$repo/configure.win" "$repo/cleanup" "$repo/cleanup.win" .
        cp "$repo/tools/configure.R" tools/
        cp "$repo/src/jags_abi.cc" src/
        if [ -f src/flags.c ]; then cp "$repo/src/flags.c" src/; fi
    )
    (
        cd "$dir"
        R CMD build --no-manual src > build.log 2>&1 || { cat build.log; exit 1; }
        R CMD INSTALL --configure-args="--host=$platform" -l "$dir/library" rjags_*.tar.gz > install.log 2>&1 ||
            { cat install.log; exit 1; }
        RJAGS_LINK_TEST_DIR="$dir" RJAGS_TESTS="$repo/tests" EXPECTED_JAGS="$expected" RJAGS_TEST_LIB="$dir/library" Rscript --vanilla - <<'RSCRIPT'
.libPaths(c(Sys.getenv("RJAGS_TEST_LIB"), .libPaths()))
library(rjags)
version <- if ("jags.version" %in% getNamespaceExports("rjags")) {
    jags.version()
} else if (is.loaded("get_version", PACKAGE = "rjags")) {
    .Call("get_version", PACKAGE = "rjags")
} else {
    ## The JAGS 2 wrappers identify the full release in the loaded module path.
    module <- getLoadedDLLs()[["basemod"]][["path"]]
    sub("^modules-", "", basename(dirname(module)))
}
stopifnot(as.character(version) == Sys.getenv("EXPECTED_JAGS"),
          all(c("basemod", "bugs") %in% list.modules()))
model <- jags.model(textConnection("model { x ~ dnorm(0, 1) }"),
                    n.chains = 1, n.adapt = 0)
draws <- coda.samples(model, "x", n.iter = 20)
stopifnot(coda::niter(draws) == 20L, all(is.finite(as.matrix(draws))))
if ("pkg.compile.flags" %in% getNamespaceExports("rjags"))
    source(file.path(Sys.getenv("RJAGS_TESTS"), "test_link.R"))
cat("PASS rjags", as.character(packageVersion("rjags")), "/ JAGS", as.character(version), "\n")
RSCRIPT
    )
done
