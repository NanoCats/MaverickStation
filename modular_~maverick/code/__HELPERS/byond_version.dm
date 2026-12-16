// MaverickStation needs BYOND 516.1690 or later to compile. 516.1689 and older overflow the compiler's
// variable table at about 65,468 variable definitions and report a false "invalid variable" error in some
// unrelated file (BF-3). Stop here with a clear message instead.
#if DM_BUILD < 1690 && !defined(SPACEMAN_DMM) && !defined(OPENDREAM)
#error MaverickStation needs BYOND 516.1690 or later. Install it from https://www.byond.com/download/build/516/
#endif
