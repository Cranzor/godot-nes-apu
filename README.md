# Godot NES APU
A standalone NES APU emulator made in Godot with GDScript.

Use the included Lua script with MesenCE to get APU write data from a game. (Instructions are included in the top of that file.) Then, drag and drop the created file onto the piano display window while the project is running.

Note that all data is processed before being played back, and the processing can take a while.

No AI was used for any aspect of this project.

## Known Issues
- The simplest form of resampling is used (for the sake of efficiency), which results in poor audio quality, especially with certain games
- The piano display desyncs from the audio after some time
- The Lua script with Mesen was tested on Linux. I tried it once on Windows, but the audio ended up playing back at a slow speed (for some reason)