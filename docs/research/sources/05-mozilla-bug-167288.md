Source: https://bugzilla.mozilla.org/show_bug.cgi?id=167288
Title: 167288 - Caret movement should match platform convention (Logical for Win32 and QT, Visual for GTK and Mac OS X)
Fetched: 2026-12-19T06:51:47.178Z

-
Markdown

-
Markdown (bug number)

-
Plain Text

-
HTML

-
Reset Sections

-
Expand All Sections

-
Collapse All Sections

-

-
History

-

-
[JSON](https://bugzilla.mozilla.org/rest/bug/167288)

-
[XML](https://bugzilla.mozilla.org/show_bug.cgi?ctype=xml&id=167288)

-
[Markdown](https://bugzilla.mozilla.org/show_bug.cgi?ctype=md&id=167288)

Closed

[Bug 167288](https://bugzilla.mozilla.org/show_bug.cgi?id=167288)

Opened 24 years ago
Closed 6 years ago

# Caret movement should match platform convention (Logical for Win32 and QT, Visual for GTK and Mac OS X)

*
[Summary:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#short_desc)

Caret movement should match platform convention (Logical for Win32 and QT, Visual for GTK and Mac OS X)

## Categories

### (Core :: Layout: Text and Fonts, defect)

[Product:](https://bugzilla.mozilla.org/describecomponents.cgi?product=Core)

Core
▾

[Component:](https://bugzilla.mozilla.org/describecomponents.cgi?product=Core&component=Layout%3A%20Text%20and%20Fonts#Layout%3A%20Text%20and%20Fonts)

Layout: Text and Fonts
▾

[Version:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#version)

Trunk

[Platform:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#rep_platform)

All

All

[Type:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#bug_type)

defect

[Priority:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#priority)

Not set

[Severity:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#bug_severity)

normal

Points:

---

## Tracking

### ()

[Status:](https://wiki.mozilla.org/BMO/UserGuide/BugStatuses)

RESOLVED
DUPLICATE
of [bug 1638240](https://bugzilla.mozilla.org/show_bug.cgi?id=1638240)

[Status:](https://wiki.mozilla.org/BMO/UserGuide/BugStatuses)

RESOLVED

DUPLICATE

of

[Milestone:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#target_milestone)

---

Iteration:

---

[Project Flags:](https://wiki.mozilla.org/BMO/UserGuide#Project_Flags)

| a11y-review | |
| --- | --- |
| Accessibility Severity | |
| Performance Impact | |
| Size Estimate | |
| Webcompat Priority | |
| Webcompat Score | |

[Tracking Flags:](https://wiki.mozilla.org/BMO/UserGuide#Tracking_Flags)

| | Tracking | Status |
| --- | --- | --- |
| relnote-firefox | | |
| thunderbird_esr115 | | |
| thunderbird_esr153 | | |
| firefox-esr115 | | |
| firefox-esr153 | | |
| firefox162 | | |
| firefox163 | | |
| firefox164 | | |

## People

### (Reporter: ilya.konstantinov+future, Unassigned)

[Assignee:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#assigned_to)

Unassigned

[Assignee:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#assigned_to)

Reset Assignee to default

[Mentors:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#bug_mentor)

---

[QA Contact:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#qa_contact)

Reset QA Contact to default

[Reporter:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#reporter)

[ilya.konstantinov+future](https://bugzilla.mozilla.org/user_profile?user_id=20814)

[Triage Owner:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#triage_owner)

[jfkthame](https://bugzilla.mozilla.org/user_profile?user_id=329583)

[CC:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#cc)

14 people

## References

### (Blocks 1 open bug)

[Depends on:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#dependson)

---

[Blocks:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#blocks)

[BidiCaret](https://bugzilla.mozilla.org/show_bug.cgi?id=265070), [330175](https://bugzilla.mozilla.org/show_bug.cgi?id=330175)

Dependency [tree](https://bugzilla.mozilla.org/showdependencytree.cgi?id=167288&hide_resolved=1)
/ [graph](https://bugzilla.mozilla.org/showdependencygraph.cgi?id=167288)

[Regressions:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#regresses)

---

[Regressed by:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#regressed_by)

---

[Duplicates:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#duplicates)

[426277](https://bugzilla.mozilla.org/show_bug.cgi?id=426277), [452956](https://bugzilla.mozilla.org/show_bug.cgi?id=452956)

[URL:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#bug_file_loc)

[See Also:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#see_also)

---

## Details

[Alias:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#alias)

---

[Keywords:](https://bugzilla.mozilla.org/describekeywords.cgi)

---

[Whiteboard:](https://wiki.mozilla.org/BMO/UserGuide/Whiteboard)

---

QA Whiteboard:

---

Has STR:

---

Change Request:

---

[Votes:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#votes)

6

Bug Flags:

| | behind-pref | |
| --- | --- | --- |
| | firefox-backlog | |
| | sec-bounty | |
| | sec-bounty-hof | |
| | in-qa-testsuite | |
| | in-testsuite | |
| | qe-verify | |

## Crash Data

Signature:

None

[URL:](https://wiki.mozilla.org/BMO/UserGuide/BugFields#crash_data_url)

## Security

### (public)

This bug is publicly visible.

## User Story

```

```

-
Reset

-
Reset

-

-
Collapse All

-
Expand All

-
Comments Only

| | Ilya Konstantinov Reporter | |
| --- | --- | --- |
| Description &bull; 24 years ago |

The cursor in Bidi input fields, both single line and multi line, seems to be
positioned and moved visually. e.g.:

In a direction:left input field:
1. Enter "SHALOM hello" (SHALOM being a Hebrew word).
2. Press the BACK key repeatedly.
Result: We're moving through the word SHALOM visually, SHIN first, then LAMED etc.

Same happens in direction:right fields, just this time the movement thru "hello"
is visual ("h" first, then "e"...).

This doesn't make any sense for bidi editing.

On 2002-09-05-22.

| | Simon Montagu :smontagu | |
| --- | --- | --- |
| Comment 1 &bull; 24 years ago |

This behaviour is by design. I know that many people are used to logical cursor
movement from other applications, but we consider it more important to maintain
a consistent meaning for right arrow moving right and left arrow moving left.
WONTFIX.

Status: UNCONFIRMED &rarr; RESOLVED

Closed: 24 years ago

Resolution: --- &rarr; WONTFIX

| | Simon Montagu :smontagu | |
| --- | --- | --- |
| Comment 2 &bull; 24 years ago |

[http://bugzilla.abisource.com/show_bug.cgi?id=2658](http://bugzilla.abisource.com/show_bug.cgi?id=2658) makes an interesting
counterpoint to this bug report.

| | Ilya Konstantinov Reporter | |
| --- | --- | --- |
| Comment 3 &bull; 24 years ago |

Your point seems correct too, and the Abiword bug proves there's user demand for
your way, but don't we also see it a bit problematic behaving differently from
other desktop software? Windows has logical cursor everywhere (including
visual-centric word-processor Word), Qt has logical cursor, GTK has visual
cursor. How do Macs work?

| | Prognathous | |
| --- | --- | --- |
| Updated &bull; 22 years ago |

Blocks: [BidiCaret](https://bugzilla.mozilla.org/show_bug.cgi?id=265070)

| | Eyal Rozenberg | |
| --- | --- | --- |
| Comment 4 &bull; 22 years ago |

Visual cursor movement is very annoying and counter-intuitive AFAIC, especially
when you're used to working with a logical cursor. This _must_ be a pref, and
the default should be changed to logical, or to the default of the platform
(logical for Win,Qt; visual for GTK, etc).

I am not sure whether the fact that I have editbugs means I also have the right
to countermand Simon's WONTFIX, so I'll do it tentatively and if you (Simon)
feels it's out of line for me to do so than accept my apology.

Status: RESOLVED &rarr; UNCONFIRMED

Resolution: WONTFIX &rarr; ---

| | Prognathous | |
| --- | --- | --- |
| Comment 5 &bull; 22 years ago |

Changing the summary to a more specific one. Hardware & OS -> All.

I agree that this should be a pref. Personally, I like Visual caret movement,
even in Windows, but I can see why others don't want it, especially when Mozilla
itself uses *Logical* text selection (see [Bug 195909](https://bugzilla.mozilla.org/show_bug.cgi?id=195909)).

Prog.

OS: Linux &rarr; All

Hardware: PC &rarr; All

Summary: Cursor moves visually &rarr; Caret movement should match platform convention (Logical for Win32 and QT, Visual for GTK and Mac OS X)

| | Asaf Romano (gone) | |
| --- | --- | --- |
| Updated &bull; 22 years ago |

Status: UNCONFIRMED &rarr; NEW

Ever confirmed: true

| | Uri Bernstein | |
| --- | --- | --- |
| Updated &bull; 20 years ago |

Blocks: [330175](https://bugzilla.mozilla.org/show_bug.cgi?id=330175)

| | Tony Mechelynck [:tonymec] | |
| --- | --- | --- |
| Comment 6 &bull; 18 years ago |

(In reply to [comment #5](https://bugzilla.mozilla.org/show_bug.cgi?id=167288#c5))
> Changing the summary to a more specific one. Hardware & OS -> All.
>
> I agree that this should be a pref. Personally, I like Visual caret movement,
> even in Windows, but I can see why others don't want it, especially when Mozilla
> itself uses *Logical* text selection (see [Bug 195909](https://bugzilla.mozilla.org/show_bug.cgi?id=195909)).
>
> Prog.

I prefer logical caret movement, even under GTK, so let's make it a pref, and if possible not only in about:config but also in Edit -> Preferences. Pretty please? (and BTW, what about apps compiled with GTK2 but running under a KDE winmanager, or Qt apps running under Gnome?)

| | timeless | |
| --- | --- | --- |
| Updated &bull; 18 years ago |

Component: Layout: BiDi Hebrew & Arabic &rarr; Layout: Text

QA Contact: zach &rarr; layout.fonts-and-text

| | Simon Montagu :smontagu | |
| --- | --- | --- |
| Comment 8 &bull; 18 years ago |

I should have thought of this long ago: now that we have the bidi.edit.caret_movement_style pref, isn't this trivial to fix?

I am assuming that the correct platform defaults are 0 for Windows, 1 for GTK and 2 for OSX, is this correct?

| | beseg7 | |
| --- | --- | --- |
| Comment 10 &bull; 18 years ago |

For Windows it's surely correct. :)

| | Uri Bernstein | |
| --- | --- | --- |
| Comment 11 &bull; 18 years ago |

(In reply to [comment #8](https://bugzilla.mozilla.org/show_bug.cgi?id=167288#c8))
> I should have thought of this long ago: now that we have the
> bidi.edit.caret_movement_style pref, isn't this trivial to fix?
>

It's only trivial to "fix" if you actually consider it "broken" :-)

I'm pretty sure (although I can't find evidence) that we discussed this at the time, and I mentioned that it's now easy to fix, but that I won't do so myself because I believed that "logical caret movement" is inherently broken. I expected someone to go ahead and do this anyway (and was pretty happy that nobody did).
I also had the theory that people don't like visual movement just because the implementation had so many bugs, and I wanted to give the community an opportunity to use less-broken visual movement, and fall in love with it. Whether that happened is questionable.
The fact that I spent so much time fixing those visual-movement bugs also made me somewhat emotionally involved, I guess.

Anyway, I don't feel as strongly about this now as I did then (but I still won't supply the patch myself :-).

> I am assuming that the correct platform defaults are 0 for Windows, 1 for GTK
> and 2 for OSX, is this correct?

Correct for Windows and OS X, I'm not sure about GTK, but probably correct there too.

| | Tony Mechelynck [:tonymec] | |
| --- | --- | --- |
| Comment 12 &bull; 18 years ago |

Hm. Does the GTK vs. Qt distinction mean "compiled with GTK" vs. "compiled with Qt" or "running under Gnome" vs. "running under KDE"? I suppose the former would be easier to implement but rather pointless if the intent is to behave the same way as the other apps typical of the current desktop. OTOH the latter might mean loss of a pref setting if a given user, having set the pref, switches back and forth between a Gnome desktop and a KDE desktop with the same profile (unless of course he sets the value explicitly in user.js rather than "only" in about:config).

| | Mike Kaply [:mkaply] | |
| --- | --- | --- |
| Updated &bull; 15 years ago |

Assignee: mozilla &rarr; nobody

| | Lina Kemmel | |
| --- | --- | --- |
| Comment 13 &bull; 11 years ago |

(In reply to Simon Montagu :smontagu from [comment #8](https://bugzilla.mozilla.org/show_bug.cgi?id=167288#c8))
> I should have thought of this long ago: now that we have the
> bidi.edit.caret_movement_style pref, isn't this trivial to fix?
>
This pref doesn't seem to work any longer. I can only have the "hybrid" option (i.e. visual caret movement, logical selection) work. Values other than '2' have no effect. I am using Firefox 39.0.

| | Kagami Rosylight 🏳️‍🌈🏳️‍⚧️ [:saschanaz] (they/them) (PTO until 2026-12-27) | |
| --- | --- | --- |
| Updated &bull; 6 years ago |

Status: NEW &rarr; RESOLVED

Closed: 24 years ago &rarr; 6 years ago

Resolution: --- &rarr; DUPLICATE

You need to [log in](https://bugzilla.mozilla.org/show_bug.cgi?id=167288&GoAheadAndLogIn=1)
before you can comment on or make changes to this bug.