# Native controls, measured and read (2026-12-24)

The evidence behind spec 020's key tables and accessibility rows.

## macOS, measured

macOS 26 (Darwin 25.6.0). A Swift program made each AppKit control in an `NSWindow` that was never ordered in
(`isVisible` false throughout), under activation policy `.prohibited`, gave key events straight to that window with
`sendEvent`, and read the control back. Nothing was shown and nothing was posted to the system. Limits: the window was never
key, so a control that acts only in a key window reads as "does nothing"; menus and popups were not opened; VoiceOver was not
run, so nothing here says what it speaks.

### Keys (the value after one key; each starts from the first value named)

```
slider 0..100: left=45.0 right=55.0 up=55.0 down=45.0 alt-right=55.0 shift-right=55.0 home=50.0 end=50.0 pageup=100.0 pagedown=0.0 space=50.0 return=50.0 plus=50.0 minus=50.0
slider rtl: left=55.0 right=45.0 up=55.0 down=45.0 alt-right=45.0 shift-right=45.0 home=50.0 end=50.0 pageup=100.0 pagedown=0.0 space=50.0 return=50.0 plus=50.0 minus=50.0
slider ticks5: left=25.0 right=75.0 up=75.0 down=25.0 alt-right=75.0 shift-right=75.0 home=50.0 end=50.0 pageup=100.0 pagedown=0.0 space=50.0 return=50.0 plus=50.0 minus=50.0
slider vertical: left=45.0 right=55.0 up=55.0 down=45.0 alt-right=55.0 shift-right=55.0 home=50.0 end=50.0 pageup=100.0 pagedown=0.0 space=50.0 return=50.0 plus=50.0 minus=50.0
stepper inc2: left=50.0 right=50.0 up=52.0 down=48.0 alt-right=50.0 shift-right=50.0 home=50.0 end=50.0 pageup=50.0 pagedown=50.0 space=48.0 return=50.0 plus=50.0 minus=50.0
segment any seq: space=100 right=100 space=110 right=110 space=111
switch: left=0 right=1 up=0 down=0 alt-right=1 shift-right=1 home=0 end=0 pageup=0 pagedown=0 space=1 return=0 plus=0 minus=0
radio: left=on1/focus1 right=on1/focus1 up=on1/focus1 down=on1/focus1 alt-right=on1/focus1 shift-right=on1/focus1 home=on1/focus1 end=on1/focus1 pageup=on1/focus1 pagedown=on1/focus1 space=on1/focus1 return=on1/focus1 plus=on1/focus1 minus=on1/focus1
disclosure: left=0 right=0 up=0 down=0 alt-right=0 shift-right=0 home=0 end=0 pageup=0 pagedown=0 space=1 return=0 plus=0 minus=0
date field en_US: left=2024-01-31 right=2024-01-31 up=2024-02-29 down=2023-12-31 alt-right=2024-01-31 shift-right=2024-01-31 home=2024-01-31 end=2024-01-31 pageup=2024-01-31 pagedown=2024-01-31 space=2024-01-31 return=2024-01-31 plus=2024-01-31 minus=2024-01-31
date typed:2024-01-31 right,up=0002-02-28
date calendar: left=2024-01-30 right=2024-02-01 up=2024-01-24 down=2024-02-07 alt-right=2024-02-01 shift-right=2024-02-01 home=2024-01-31 end=2024-01-31 pageup=2024-01-31 pagedown=2024-01-31 space=2024-01-31 return=2024-01-31 plus=2024-01-31 minus=2024-01-31
slider20: 20 pageup=100 pagedown=0      slider 0..8: 2 right=2.4 right=2.8 pageup=8
segments, one choice: A picked; right=A space=B right=B space=C right=C space=A left=A space=C
the same, right to left: A picked; right=A space=C right=C space=B right=B space=A left=A space=B
```

So a slider's arrow goes a twentieth of the range and Page Up goes to the end; a segmented control's arrow moves a key place that
Space picks, and it wraps; a date field's month arrow keeps the day in range and carries into the year. The radio row says
"does nothing" for every key; a window that is not key may be the cause, so spec 020 doesn't rest on it (the next section does).

### Keys in a key window (2026-12-27)

macOS 26.6.2 (25G83), Keyboard navigation on. `native-twins/macos/tools/keys-probe.swift` shows real controls in a key
window, posts each key to its own process with `CGEvent.postToPid`, and prints the state after it. This answers what the
section above could not.

| Control | Key | AppKit |
|---|---|---|
| NSPopUpButton, shut | Space, ↑, ↓, ⌥↑, ⌥↓ | opens, the picked item highlighted |
| | Return | goes on to the default button |
| | F4, Home, End, Esc | goes on |
| | a letter (A, L) | is kept, and picks nothing |
| NSPopUpButton, open | ↑ ↓, Home, End, a letter | moves the highlight, not wrapping |
| | Return, Space | picks and closes |
| | Tab | nothing: the menu stays open (the kit's closes, spec 020 R24) |
| NSButton, radio, in a column or a row | ↑ ↓ ← →, Home, End | goes on, nothing picked |
| | Space | picks the focused one |
| | Return | goes on to the default button |
| | Tab | goes to the next radio button: each is a stop |
| NSComboBox, shut | ↓ | opens, the item equal to the text highlighted |
| | ⌥↓, ↑, ⌥↑, F4 | does not open |
| | Return, Esc | the action; goes on |
| NSComboBox, open | ↑ ↓ | moves the highlight, not wrapping; the text stays |
| | Return | takes the item and closes; the next Return sends the action |
| | Esc | closes, the text stays; the next Esc goes on |
| | Tab | the focus moves on, the text stays, after an arrow too |
| NSSearchField | Esc with text | empties it and sends the action; the next Esc goes on |
| | Esc with text, beside a Cancel button with Esc as its key | the same: the button gets the second Esc |

Not measured: SwiftUI's radio group (Tab stops at it once; its arrows were not read), and whether an NSComboBox's list
closes some time after Tab (0.4 s after it, the list was still up).

NSStepper's periodic delay is 0.5 s, then every 0.1 s (`getPeriodicDelay`). NSComboBox: `completes` false, 5 visible items.

### Accessibility (role, subrole, what AppKit calls it, actions)

| Control | Role | Subrole | Described as | Value | Actions |
|---|---|---|---|---|---|
| NSSlider | AXSlider | | slider | number, min, max | AXIncrement, AXDecrement |
| NSSwitch | AXButton | AXSwitch | switch | 0 or 1 | AXPress |
| NSButton, radio | AXRadioButton | | radio button | 0 or 1 | AXPress |
| NSSegmentedControl, one | AXRadioGroup | | radio group | the chosen child | |
| its segments | AXRadioButton | AXSegment | radio button | 0 or 1 | AXPress |
| NSSegmentedControl, several | AXGroup | | group | | |
| its segments | AXCheckBox | AXSegment | checkbox | 0 or 1 | AXPress |
| NSStepper | AXIncrementor | | stepper | number, min, max | AXIncrement, AXDecrement |
| NSPopUpButton | AXPopUpButton | | pop up button | the title | AXShowMenu, AXPress |
| the same, pull-down | AXMenuButton | | menu button | | AXShowMenu, AXPress |
| NSComboBox | AXComboBox | | combo box | the text | AXShowMenu, AXConfirm |
| NSSearchField | AXTextField | AXSearchField | search text field | the text | AXShowMenu, AXConfirm |
| NSDatePicker, both styles | AXDateTimeArea | | date time area | the date | AXIncrement, AXDecrement |
| NSLevelIndicator | AXLevelIndicator | | level indicator | number, min, max | |
| NSButton, disclosure | AXDisclosureTriangle | | disclosure triangle | 0 or 1 | AXPress |
| NSTabView | AXTabGroup | | tab group | the tab | |

### The gallery's tree against the twins' (2026-12-27)

`parity-check-macos.sh`, macOS 26.6.2, `role|label` lines. The twins had no Grids section and left the list, the progress
bar, the spinner and SwiftUI's Copies field unnamed; they now have them. What is left:

| Lawh | AppKit | SwiftUI | Named in spec 020 |
|---|---|---|---|
| calendar: a group of day buttons, weekday names, month buttons | one AXDateTimeArea | the same | yes |
| search field and combo box: no button in the tree | AXButton "Search", "Font" | the same | R61 gives the combo box AXShowMenu; the missing buttons are not named |
| "Budget, edited" | "Budget": its tabs have no edited mark | the same | no |
| switch: its label is its name | the label is a text beside it too | the same, and the switch, an AXCheckBox, has no name | no |
| disclosure: its title is its name | the title is a text beside it too | as Lawh | no |
| level: AXLevelIndicator "Disk space" | the same | `Gauge` gives no line | no |
| status bar: AXGroup "Status" | a text only | the same | no |
| scroll bars, steppers: no unnamed buttons | 26 unnamed AXButtons | 14 | no |
| list: AXList | AXTable | AXOutline | no, older than 020 |
| table: AXTable, header AXCell, group row AXGroup, a cell's text is its value | AXTable, header AXButton, texts inside | AXOutline, the same | no, not a 020 control |
| icon grid: AXTable | AXList | AXScrollArea | no, not a 020 control |

A Lawh node's children come front to back (`appkit.byn`, `publish`), so the tree reads last to first; whether VoiceOver
walks it by place instead was not checked.

### Sizes (`fittingSize`, points)

Slider 16 high; switch 54 by 24; segments, popup button, combo box, search field 24 high; stepper 20 by 26; date field 26 high;
month 138.5 by 148; level 18 high; radio button 16 high; disclosure triangle 13 by 13.

### Locales (`Locale.calendar`, `Calendar.firstWeekday` with 1 for Sunday, weekend, 31 January 2024 in the short style)

| Locale | Calendar | First day | Weekend | Date |
|---|---|---|---|---|
| en_US | gregorian | 1 | 7, 1 | 1/31/24 |
| en_GB | gregorian | 2 | 7, 1 | 31/01/2024 |
| de_DE | gregorian | 2 | 7, 1 | 31.01.24 |
| ar_SA | islamic-umalqura | 1 | 6, 7 | ١٩ رجب، ١٤٤٥ هـ |
| ar_EG | gregorian | 7 | 6, 7 | ٣١‏/١‏/٢٠٢٤ |
| fa_IR | persian | 7 | 6 | ۱۴۰۲/۱۱/۱۱ |

Umm al-Qura dates to test against: 2024-01-31 is 1445-07-19, 2026-12-24 is 1448-07-15, 2027-02-08 is 1448-09-01 (Ramadan, 29
days), 1882-11-12 is 1300-01-01, 2174-11-25 is 1600-12-30.

CLDR 49 agrees but for one thing: its calendar for SA is gregorian first, `islamic-umalqura` second.

## Windows and Linux, read in the source

| Control | File |
|---|---|
| WinUI Slider, ToggleSwitch, Button | microsoft-ui-xaml `dxaml/xcp/components/controls/KeyDownUp/inc/{Slider,ToggleSwitch,ButtonBase}KeyProcess.h` |
| WinUI ComboBox | `dxaml/xcp/dxaml/lib/ComboBox_Partial.cpp`, `MainKeyDown` and `PopupKeyDown` parts |
| WinUI CalendarView | `dxaml/xcp/dxaml/lib/CalendarView_Partial_Interaction.cpp` |
| WinUI AutoSuggestBox | `dxaml/xcp/dxaml/lib/AutoSuggestBox_Partial.cpp` |
| WinUI NumberBox, RadioButtons | `controls/dev/NumberBox/NumberBox.cpp`, `controls/dev/RadioButtons/RadioButtons.cpp` |
| GTK 4 | GNOME/gtk `gtk/gtk{scale,range,spinbutton,switch,checkbutton,calendar,searchentry,popover,expander,window}.c` |
| libadwaita ToggleGroup | GNOME/libadwaita `src/adw-toggle-group.c` |

| WinUI SelectorBar, NumberBox, RadioButtons, ContentDialog, ToolTip | the pages in MicrosoftDocs/windows-dev-docs `hub/apps/develop/ui/controls/` |
| Win32 date picker | MicrosoftDocs/win32 `desktop-src/Controls/date-and-time-picker-controls.md` |
| UI Automation patterns | MicrosoftDocs/win32 `desktop-src/WinAuto/uiauto-support*controltype.md` |
| CLDR 49 | unicode-org/cldr-json 49.0.0 `cldr-core/supplemental/`, `cldr-numbers-full`, `cldr-cal-islamic-full` |
| Umm al-Qura month lengths | unicode-org/icu `icu4c/source/i18n/islamcal.cpp:88` |

The GTK, WinUI and Microsoft files were read, not run. All read from the default branches on 2026-12-24.
