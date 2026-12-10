#include <version.h>
#include "rjags-build.h"

#if JAGS_MAJOR != RJAGS_EXPECTED_MAJOR
#error The JAGS headers selected by the C++ compiler do not match this rjags major version
#endif
