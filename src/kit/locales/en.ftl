## Edit menu

# Edit menu item: take the selection out and put it on the clipboard. Appears in the Edit menu; up to 12 characters.
edit-cut = Cut

# Edit menu item: put a copy of the selection on the clipboard. Appears in the Edit menu; up to 12 characters.
edit-copy = Copy

# Verb: put the clipboard contents at the caret. Appears in the Edit menu; up to 12 characters.
edit-paste = Paste

# Edit menu item: take back the last change. Appears in the Edit menu; up to 12 characters.
edit-undo = Undo

# Edit menu item: redo the change that Undo took back. Appears in the Edit menu; up to 12 characters.
edit-redo = Redo

# Edit menu item: select all the text of the focused field. Appears in the Edit menu; up to 16 characters.
edit-select-all = Select All

# Edit menu item: delete the selection without using the clipboard. Appears in the Edit menu; up to 12 characters.
edit-delete = Delete

## Status bar

# Accessibility name of the status bar, read by a screen reader when focus is near it. Not drawn; one or two words.
status-bar-name = Status

## Tab bar

# Accessibility name of a tab whose document has unsaved changes, read by a screen reader; $title is the tab's title.
# Not drawn; the title and one or two words.
tab-edited = { $title }, edited

# Accessibility name of the × on a tab, and of the action a screen reader lists for the tab. Not drawn; two or three words.
close-tab = Close tab

# Accessibility custom action on a tab or grid column header: moves it one slot to the left. Not drawn; two words.
move-left = Move Left

# Accessibility custom action on a tab or grid column header: moves it one slot to the right. Not drawn; two words.
move-right = Move Right

# Accessibility custom action on a grid column header: resizes the column to fit its contents. Not drawn; two words.
fit-width = Fit Width

## Dialog buttons

# Dialog button: accept and close the dialog. Appears at the bottom of a dialog; up to 10 characters.
dialog-ok = OK

# Dialog button: close the dialog and discard the change. Appears at the bottom of a dialog; up to 10 characters.
dialog-cancel = Cancel

## Search field

# Shown in gray in an empty search field, by its magnifying glass; up to 12 characters.
search-hint = Search

# Accessibility name of the round × in a search field that empties it. Not drawn; one or two words.
search-clear = Clear

## Announcements

# Announced by a screen reader when the app's language changes while it runs; $name is the new language named in itself
# (العربية, Deutsch). Not drawn; one short sentence.
language-changed = Language changed to { $name }

# Announced by a screen reader when a background job that ran 3 seconds or more succeeds; $name is the job's name. Not drawn; one short phrase.
job-done = { $name }, done

# Announced by a screen reader when a background job that ran 3 seconds or more fails; $name is the job's name. Not drawn; one short phrase.
job-failed = { $name }, failed

# Announced by a screen reader when a progress bar of known length reaches a quarter (25%, 50%, 75%, 100%); $percent is the whole number. Not drawn.
progress-quarter = { NUMBER($percent) }%

# Announced by a screen reader when a named progress bar of known length reaches a quarter (25%, 50%, 75%, 100%); $name is the bar's name, $percent the whole number. Not drawn.
progress-named-quarter = { $name }, { NUMBER($percent) }%

## Progress sheet

# Progress sheet label: shown over a window that waits for a save or other unfinished work before it closes or the
# app quits. Appears beside a spinning progress indicator; up to 40 characters.
busy-finishing = Finishing before closing…

## Menu bar

# Menu bar, app menu item: opens the app's About panel; $app is the app's name. Appears in the app menu; up to 30 characters.
menu-about = About { $app }

# Menu bar, app menu item: opens the app's settings window. Appears in the app menu; up to 20 characters, ends in an ellipsis.
menu-settings = Settings…

# Menu bar, app menu submenu: other apps' services (the OS fills it). Appears in the app menu; up to 16 characters.
menu-services = Services

# Menu bar, app menu item: hides the app's windows; $app is the app's name. Appears in the app menu; up to 30 characters.
menu-hide = Hide { $app }

# Menu bar, app menu item: hides every other app's windows. Appears in the app menu; up to 20 characters.
menu-hide-others = Hide Others

# Menu bar, app menu item: shows every hidden app again. Appears in the app menu; up to 16 characters.
menu-show-all = Show All

# Menu bar, app menu item: quits the app; $app is the app's name. Appears in the app menu; up to 30 characters.
menu-quit = Quit { $app }

# Menu bar title of the menu with Undo, Cut, Copy and Paste. Appears in the menu bar; up to 12 characters.
menu-edit = Edit

# Menu bar title of the menu that lists the app's windows. Appears in the menu bar; up to 12 characters.
menu-window = Window

# Menu bar title of the Help menu, where macOS puts its search field. Appears in the menu bar; up to 12 characters.
menu-help = Help

# Menu bar, Window menu item: shrinks the window into the Dock. Appears in the Window menu; up to 16 characters.
menu-minimize = Minimize

# Menu bar, Window menu item: toggles the window between its size and one that fits its content. Appears in the Window menu; up to 16 characters.
menu-zoom = Zoom

# Menu bar, Window menu item: brings all of the app's windows in front of other apps'. Appears in the Window menu; up to 30 characters.
menu-bring-all-to-front = Bring All to Front

# Menu bar, View menu item: gives the window the whole screen. Appears in the View menu; up to 30 characters.
menu-full-screen = Enter Full Screen

## Tag colours

# Accessibility name of a Finder tag colour dot in a file's context menu (a row of seven); picking it tags the file. Not drawn; one word.
tag-red = Red

# Accessibility name of a Finder tag colour dot in a file's context menu (a row of seven); picking it tags the file. Not drawn; one word.
tag-orange = Orange

# Accessibility name of a Finder tag colour dot in a file's context menu (a row of seven); picking it tags the file. Not drawn; one word.
tag-yellow = Yellow

# Accessibility name of a Finder tag colour dot in a file's context menu (a row of seven); picking it tags the file. Not drawn; one word.
tag-green = Green

# Accessibility name of a Finder tag colour dot in a file's context menu (a row of seven); picking it tags the file. Not drawn; one word.
tag-blue = Blue

# Accessibility name of a Finder tag colour dot in a file's context menu (a row of seven); picking it tags the file. Not drawn; one word.
tag-purple = Purple

# Accessibility name of a Finder tag colour dot in a file's context menu (a row of seven); picking it tags the file. Not drawn; one word.
tag-gray = Gray

# Accessibility name of the row of Finder tag colour dots in a file's context menu. Not drawn; one or two words.
tag-colors = Tags

# What an assistive app says for a level indicator, how full something is. $percent is a whole number. Not drawn.
level-spoken = { NUMBER($percent) }%

## Calendar

# Accessibility name of the arrow that goes to the month before in a calendar. Not drawn; two words.
previous-month = Previous month

# Accessibility name of the arrow that goes to the month after in a calendar. Not drawn; two words.
next-month = Next month

# What an assistive app says for today in a calendar. $date is the whole date, "Thursday, 24 December 2026". Not drawn.
today = { $date }, today

# Accessibility name of the list of months in a calendar, and of the month in a date field. Not drawn; one word.
month = Month

# Accessibility name of the field for the year in a calendar, and of the year in a date field. Not drawn; one word.
year = Year

# Accessibility name of the button that opens a date field's calendar. Not drawn; two words.
show-calendar = Show calendar

# Accessibility name of the day in a date field. Not drawn; one word.
day = Day

# Accessibility name of the hour in a time field. Not drawn; one word.
hour = Hour

# Accessibility name of the minutes in a time field. Not drawn; one word.
minute = Minute

# Accessibility name of the seconds in a time field. Not drawn; one word.
second = Second

# Accessibility name of the half of the day, AM or PM, in a time field. Not drawn; one or two words.
day-period = AM or PM

# What an assistive app says when the user goes to a part of a date or time field: "month, 7". $name is the part, $value what it shows.
segment-spoken = { $name }, { $value }

# Stands where the day was in a date field while the user types another. Two letters: the first of the word "day", twice.
day-placeholder = dd

# Stands where the month was in a date field while the user types another. Two letters: the first of the word "month", twice.
month-placeholder = mm

# Stands where the year was in a date field while the user types another. Four letters: the first of the word "year", four times.
year-placeholder = yyyy

## Text scale

# View menu command: makes the window's text and controls larger. Appears in the View menu; up to 20 characters.
view-text-larger = Larger Text

# View menu command: makes the window's text and controls smaller. Appears in the View menu; up to 20 characters.
view-text-smaller = Smaller Text

# View menu command: returns the window's text and controls to their default size (1.0). Appears in the View menu; up to 20 characters.
view-text-reset = Actual Size

## Accessibility state

# What an assistive app says for a busy control or indeterminate progress bar (AXValueDescription). One word, lowercase.
busy-state = busy

# Default error message shown and announced when a grid cell edit is refused without a specific reason. Up to 30 characters.
invalid-value = Invalid value
