/**
 * MaverickStation build version, shown in the Status tab and on the lobby desktop.
 * Same scheme as Minecraft Java Edition: year.drop.hotfix.
 *
 * - A drop is a group of playtest batches that ship together. 26.1 is the first drop of 2026.
 * - Each playtest build is a snapshot of the next drop: "26.1-snapshot-6". Count up per build.
 *   Use "26.1-pre-1" or "26.1-rc-1" for a build that is only waiting on a final check.
 * - When a batch is signed off and merged, the version becomes the drop: "26.1".
 * - A fix after that is a hotfix: "26.1.1". The next drop's snapshots start at 26.2-snapshot-1.
 * - The first drop in a new year starts at year.1, like 27.1.
 *
 * The short commit shows next to it, so a build that was never bumped still tells you which code it runs.
 */
#define MAVERICK_VERSION "26.1-snapshot-155"
