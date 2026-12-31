// TF toolgun modes
#define TF_TOOLGUN_SAMPLE "sample"
#define TF_TOOLGUN_TRANSFORM "transform"
#define TF_TOOLGUN_RESTORE "restore"

/// How far the TF toolgun reaches
#define TF_TOOLGUN_RANGE 7
/// Time between TF toolgun uses
#define TF_TOOLGUN_COOLDOWN (2 SECONDS)
/// How long the transformation animation runs
#define TF_TOOLGUN_TRANSFORM_TIME (10 SECONDS)
/// Stamina the change drains each second while it takes hold
#define TF_TOOLGUN_STAMINA_PER_SECOND 12
/// Time between wobbles when someone in an object tries to move
#define OBJECT_TF_WOBBLE_COOLDOWN (2 SECONDS)
/// Filter name for the glow while someone turns into an object
#define TF_TOOLGUN_GLOW_FILTER "tf_toolgun_glow"

// Liquid Latex growth. Existing breasts, butt and penis grow up to these sizes. It never shrinks a bigger size.
/// Breast size. 14 is an N cup.
#define LIQUID_LATEX_BREAST_MAX 14
/// Butt size.
#define LIQUID_LATEX_BUTT_MAX 3
/// Penis length. 21 is where the large sprite starts.
#define LIQUID_LATEX_PENIS_MAX 21
/// Testicle size cap.
#define LIQUID_LATEX_TESTICLES_MAX 5
