/// Loadout placement choice: wear the loadout, and put the job items it pushed out in a case.
#define LOADOUT_OVERRIDE_JOB_CASE "Move job to case"
/// Loadout placement choice: like "Move job to case", and the items quirks hand out at spawn go in the case too.
#define LOADOUT_OVERRIDE_DECLUTTER "Move job and quirk items to case"
/// Whether a loadout placement choice packs displaced job items into a case.
#define LOADOUT_USES_JOB_CASE(choice) (choice == LOADOUT_OVERRIDE_JOB_CASE || choice == LOADOUT_OVERRIDE_DECLUTTER)
