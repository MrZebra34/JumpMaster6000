# JumpMaster6000

A compact jump tracker for **World of Warcraft: Forever** (interface 16001).

**Work in progress**

JumpMaster6000 is under ~~active~~… some sort of development. It has a themed full panel and a minimal text-only view.

- **Character jumps** and **Account jumps** accumulate from the time you enable the addon. The account total combines all characters tracked in the same Forever account's local WoW settings.
- **Session jumps** and **Jumps per hour** start over at login or `/reload`. The hourly figure projects the session's average pace, including idle time.
- **Time without a jump** starts at `00:00` and resets when a jump is counted. It switches to `HH:MM:SS` at one hour. During a credit pause the clock stays at zero and idle reminders are silent. Both restart when credit resumes.

Hover **Account jumps** for a character breakdown, **Session jumps** for your current character's last 10 completed sessions, or the **Jumps per hour** value for that character's average across recorded sessions.

## Install

In WowUp CF/Wago, select **WoW Forever**, open **Get Addons → Install from URL**, and paste `https://github.com/MrZebra34/JumpMaster6000`. WowUp uses the repository's releases to check for updates.

For a manual install, download the `-forever.zip` asset from the [latest release](https://github.com/MrZebra34/JumpMaster6000/releases/latest), extract `JumpMaster6000/` into Forever's `Interface/AddOns/`, and /reload or restart the game.

## Use

Click **−** next to the close button for the borderless view, or **+** to restore the full panel. Drag the title bar in full mode or the first row in minimal mode to move it.

The minimal view fits its widest row as your counts and timers change. Right-click either view and choose **Minimal font size** to pick a size from 7 to 22 or restore **Default**. WoW saves this setting across characters. The themed panel keeps its own fonts.

The full panel expands inward from the minimal view's position. Place it in the bottom right to expand up and left. Minimizing returns it to its compact position.

The full panel has artwork for all 27 Forever specializations. It follows the talent tree with the most spent points in the active build. A tie or a build with no spent points uses the original Shadow Priest panel. The largest tile shows character jumps. Account and session jumps sit to its right, with pace and the timer along the bottom.

Right-click anywhere on the full or minimal tracker to open the theme selector, or use **`/jm6k themes`**. Pick a class and specialization to apply that theme for the current session, choose **Original Shadow Priest**, or select **Automatic** to follow your talents.

Use the close button to hide the panel and `/jm6k` or `/jumpmaster6000` to bring it back. Tracking continues with the panel hidden. WoW saves your totals, panel position, and display mode on normal logout, exit, or UI reload.

On land, a jump input can earn one credit when WoW reports a new takeoff. A sampled landing allows the next jump to count immediately while moving. Extra presses during the same flight earn no additional credit.

Moving jumps on land draw from a reserve of ten credits that refills at 100 per minute. Jumping at a normal pace never runs it dry. Faster jumping, such as a quick run up a slope, earns full credit until the reserve runs out, then earns at most 100 jumps per minute however fast you jump. Sustained spam of 30 takeoffs on land within 11 seconds, standing or moving, pauses all jump credit across your account, after a chat warning at 22. The first pause lasts one minute; further pauses within ten minutes after the preceding pause ends last five, five, then ten minutes, capped at ten. After ten minutes without another pause, the sequence resets. A fast uphill run can reach the warning threshold without triggering a pause.

Within 0.7 yards of the first takeoff in a streak, up to ten jumps earn credit, at least 0.25 seconds apart. Move outside the radius to start a new streak.

Jumps from the water's surface can earn credit when Forever reports a clear airborne exit after a tap or held jump input. Each re-hop needs a fresh water contact. Surface jumps retain their 0.25-second minimum spacing and a separate reserve of 1.7 credits refilling at 1.3 per second.

A transparent Shadow Priest overlay appears after more than 1.5 seconds of uninterrupted airtime. The timer sits between Longest Air Time and Total Air Time. The diamond ornament fills toward your previous airtime record and stays full if you pass it. The final reading holds for up to three seconds after landing. A new takeoff clears it and starts its own timer. Longest and total are saved per character for jumps and falls with more than 1.5 seconds of dry airtime, including falls that end in water. A Water Walking surface jump can start Air Time once the character leaves the water. Flight paths, active flying, and vehicle travel are excluded.

The minimal view shows Total Air Time and Longest Air Time. In the full view, hover over **Jumps per hour** to see both values. Open WoW's **Edit Mode** to preview and drag **Air Time**. Its position saves when you drop it and is shared across characters.

A fall that starts at nearly the same time as a jump press can be misclassified. If WoW skips a landing between frames, two short hops can look like one fall with a midair tap. After repeated short jump intervals, the timer waits for more than 1.5 seconds of continued falling before restoring the original start time. The panel uses bundled artwork and WoW's built-in fonts.
