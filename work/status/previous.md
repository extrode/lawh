# Previous Task

The wrong frame in full-screen transitions (Midad): the program draws at the new size before AppKit's animation, both ways.
Recorded with Midad 2026-12-23. Before it: the tab bar's unsaved mark (`ui.setTabEdited`), and release 0.3.0.
