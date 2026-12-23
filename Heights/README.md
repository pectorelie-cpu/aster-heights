# Aster Heights

Open **Aster-Heights.rbxl** in Roblox Studio. Press **F5** to play. The environment is built at runtime. The original Aster place remains separate.

## Your stay

- The first guest wakes in suite 303. Resetting the character replays the wake-up sequence in the same suite.
- Hold **E** at the suite door. Turn right and follow the corridor to the glass elevator. Call it with **E**, step inside and use **E** on the rear panel. Select a floor by clicking its name or pressing a number key. **X** closes the panel.
- Level 1 contains reception, the orrery, the coffee lounge and the exit to the plaza. Levels 1–5 have five suites each. Level 6 is the roof garden in a standard 25-guest build. For larger servers, the building adds guest floors and moves the roof to the last stop.
- **K** raises the wrist key for four seconds. The wall switch beside your suite entrance lowers the privacy shade.
- Visit the Lookout in the lobby and hold **E** at the telescope to track a ship. Press **Space** to return. You can also talk to staff and use the coffee machines.
- Only hotel facilities are active. The skyline buildings are scenery. The moving freighters, tugs, interceptors and liners are not player vehicles.

## Project

From the workspace root use `rojo build Heights/default.project.json -o Aster-Heights.rbxl` to build the place. Run `node Heights/verify.cjs` to exercise the room, lift, wake-up and terrain code with a simulated Roblox environment. These checks do not cover rendering, collision physics, replication or live voice playback.
