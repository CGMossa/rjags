#include <version.h>
#include "rjags-build.h"

// Before JAGS 4, version.h declared jags_version() without a major macro.
#if (defined(JAGS_MAJOR) || RJAGS_EXPECTED_MAJOR >= 4) && JAGS_MAJOR != RJAGS_EXPECTED_MAJOR
#error The JAGS headers selected by the C++ compiler do not match this rjags major version
#endif
