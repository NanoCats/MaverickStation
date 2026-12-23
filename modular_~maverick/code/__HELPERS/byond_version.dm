// MaverickStation needs BYOND 516.1692 or later. 516.1689 and older overflow the compiler's variable
// table at about 65,468 variable definitions and report a false "invalid variable" error in some
// unrelated file (BF-3). The 516.1690 server crashes during atom setup, and the 516.1691 compiler hangs
// on this codebase. Stop here with a clear message instead.
#if DM_BUILD < 1692 && !defined(SPACEMAN_DMM) && !defined(OPENDREAM)
#error MaverickStation needs BYOND 516.1692 or later. Install it from https://www.byond.com/download/build/516/
#endif
