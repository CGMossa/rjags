# rjagslitmus

A standalone downstream test for the `build/rewrite` branch of rjags.
It builds a JAGS module with the installed package’s compiler and linker
flags, loads its DLL, deactivates the module, then reactivates it by name.
The model calls the module’s JRmath function on each draw. The test checks
both chains against R’s `dnorm()` and checks thread assignment on the same
model. A serial JAGS build can use one thread for both chains.

Install JAGS 5 and the matching rjags from CGMossa’s R-universe.

```r
install.packages("rjags", type = "source",
                 repos = c("https://cgmossa.r-universe.dev", "https://cloud.r-project.org"))
```

Build and check the package from a shell.

```sh
git clone --branch test/litmus --single-branch https://github.com/CGMossa/rjags.git rjagslitmus
R CMD build rjagslitmus
R CMD check --no-manual rjagslitmus_0.1.0.tar.gz
```

To run the same check in an R session after `R CMD INSTALL rjagslitmus`, call
`rjagslitmus::check_jags()`. It returns the JAGS version invisibly on success.
