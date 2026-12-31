// AMAS answers to the bridge: requests for help sent to Central Command or the Terran Government from the communications console

/// Departments a request can go to
#define AMAS_AID_SECURITY "security"
#define AMAS_AID_MEDICAL "medical"
#define AMAS_AID_ENGINEERING "engineering"

/// Who answers a request
#define AMAS_AID_CENTCOM "Central Command"
#define AMAS_AID_TERRAGOV "Terran Government"

/// Teams the bridge can ask for. The first four are on the console's support menu, the last three answer the 911 buttons.
#define AMAS_AID_TEAM_SWAT "swat"
#define AMAS_AID_TEAM_ERT "ert"
#define AMAS_AID_TEAM_PARAMEDICS "paramedics"
#define AMAS_AID_TEAM_ENGINEERS "engineers"
#define AMAS_AID_TEAM_MARSHALS "marshals"
#define AMAS_AID_TEAM_EMTS "emts"
#define AMAS_AID_TEAM_ATMOS "atmos"

/// Roles on a medical or engineering team
#define AMAS_AID_ERT_MEDIC "ERT Medic"
#define AMAS_AID_ERT_ENGINEER "ERT Engineer"
#define AMAS_AID_ERT_ATMOS "ERT Atmos Tech"
#define AMAS_AID_EMT "EMT"
#define AMAS_AID_TG_ATMOS "Atmos Tech"

/// What CentCom decides. A downgrade sends a smaller team than the one asked for.
#define AMAS_AID_SEND "send"
#define AMAS_AID_DOWNGRADE "downgrade"
#define AMAS_AID_DENY "deny"
/// The Terran Government found nothing on record: a denial with a fine
#define AMAS_AID_FALSE_CALL "false_call"

/// A suspect with this many stars or more gets a SWAT team on request
#define AMAS_AID_SWAT_STARS 3
/// With security letting trouble go unanswered, a SWAT team comes for this many stars
#define AMAS_AID_SWAT_STARS_FAILING 2
/// A suspect with this many stars or more gets a lethal team (ERT or Marshals) on request
#define AMAS_AID_LETHAL_STARS AMAS_STARS_LETHAL
/// Casualties on the station before CentCom sends medics on request
#define AMAS_AID_CASUALTIES 2
/// Rooms the station alerts show losing air or burning before CentCom sends engineers on request
#define AMAS_AID_DAMAGED_ROOMS 2
/// Hull tiles needing work before CentCom sends engineers on request
#define AMAS_AID_HULL_FAULTS 5

/// How long a requested security team stays before pulling out, unless the hunt has reached five stars
#define AMAS_AID_SECURITY_STAY (20 MINUTES)
/// How long a requested medical or engineering team stays before pulling out
#define AMAS_AID_RELIEF_STAY (30 MINUTES)
/// How long the problem must stay solved before the team goes home
#define AMAS_AID_SOLVED_TIME (2 MINUTES)
/// How long a department waits after a refusal before asking again
#define AMAS_AID_DENIED_COOLDOWN (5 MINUTES)
/// How long a department waits after its team leaves before asking again
#define AMAS_AID_TEAM_COOLDOWN (15 MINUTES)
/// How long ghosts get to sign up for a team before automatons fill the rest
#define AMAS_AID_POLL_TIME (20 SECONDS)
/// How long a medical or engineering team takes to set off
#define AMAS_AID_RELIEF_MUSTER (1 MINUTES)
/// What the Terran Government fines the station for a false 911 call, from the cargo budget
#define AMAS_AID_FALSE_CALL_FINE 20000
/// Longest reason the console takes
#define AMAS_AID_REASON_LENGTH 300

/// The three 911 calls, as Skyrat's terragov.dm names them
#define AMAS_AID_911_POLICE "WOOP WOOP THAT'S THE SOUND OF THE POLICE"
#define AMAS_AID_911_ATMOS "DISCO INFERNO"
#define AMAS_AID_911_EMT "AAAAAUGH, I'M DYING, I NEEEEEEEEEED A MEDIC BAG"
/// A request whose team never set off or never showed up is given up on after this long
#define AMAS_AID_STALE_TIME (10 MINUTES)
