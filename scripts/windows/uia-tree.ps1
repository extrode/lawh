# what: read and drive a Lawh window from another process through UI Automation (spec 022 T20-T22, R45-R50): -ProcessId or -Title,
#       -Action tree|focus|tab|setfocus|invoke|toggle|expand|collapse|select|value|text. Windows only, .NET's UIAutomationClient.
#       tree      every element: control type, name, id, box in screen pixels, focus, patterns and their state (-Raw: raw view)
#       focus     prints each change of the focused element for -Seconds
#       tab       presses Tab -Count times and prints where the focus goes; fails when it never moves
#       setfocus, invoke, toggle, expand, collapse, select, value (-Value)   act on the element -Id, -Name, -Type name, and
#                 fail when its state does not follow within 2 s (invoke has no state to check)
#       text      L052 through TextPattern: walks characters, words and lines; each walk must give the whole text, each
#                 character must lie in its line, the selection must be the text at its offsets. -Expect compares the
#                 text with a UTF-8 file
# use:  powershell -NoProfile -ExecutionPolicy Bypass -File uia-tree.ps1 -Title "Lawh*" [-Action tree]
#       ... -ProcessId 1234 -Action toggle -Name "Wrap long lines" -Type CheckBox
#       ... -ProcessId 1234 -Action text -Id notes -Expect notes.txt
#       Run it in the session that shows the window: an ssh session sees no windows. Exits 1 on any failure.
param(
    [int]$ProcessId,
    [string]$Title,
    [ValidateSet('tree', 'focus', 'tab', 'setfocus', 'invoke', 'toggle', 'expand', 'collapse', 'select', 'value', 'text')]
    [string]$Action = 'tree',
    [string]$Id,
    [string]$Name,
    [string]$Type,
    [string]$Value,
    [string]$Expect,
    [int]$Count = 10,
    [int]$Seconds = 10,
    [switch]$Raw
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, WindowsBase, System.Windows.Forms

# The pattern object of `$element`, or nothing when it has no such pattern.
function Get-Pattern($element, $pattern) {
    $found = $null
    if ($element.TryGetCurrentPattern($pattern, [ref]$found)) { $found }
}

# One line of text with its control characters escaped.
function Format-Text([string]$text) {
    '"' + $text.Replace('\', '\\').Replace("`r", '\r').Replace("`n", '\n').Replace("`t", '\t').Replace('"', '\"') + '"'
}

function Format-Box($box) {
    if ($box.IsEmpty) { return '[no box]' }
    '[{0:0},{1:0} {2:0}x{3:0}]' -f $box.X, $box.Y, $box.Width, $box.Height
}

function Format-Element($element) {
    try {
        $now = $element.Current
        $line = '{0} {1} {2}' -f $now.ControlType.ProgrammaticName.Replace('ControlType.', ''), (Format-Text $now.Name), (Format-Box $now.BoundingRectangle)
        if ($now.AutomationId) { $line += " id=$($now.AutomationId)" }
        if ($now.HasKeyboardFocus) { $line += ' focused' } elseif ($now.IsKeyboardFocusable) { $line += ' focusable' }
        if (-not $now.IsEnabled) { $line += ' disabled' }
        if ($now.IsOffscreen) { $line += ' offscreen' }
        $patterns = @($element.GetSupportedPatterns() | ForEach-Object { [System.Windows.Automation.Automation]::PatternName($_) })
        if ($patterns) { $line += " {$($patterns -join ' ')}" }
        $p = Get-Pattern $element ([System.Windows.Automation.TogglePattern]::Pattern)
        if ($p) { $line += " toggle=$($p.Current.ToggleState)" }
        $p = Get-Pattern $element ([System.Windows.Automation.ExpandCollapsePattern]::Pattern)
        if ($p) { $line += " expand=$($p.Current.ExpandCollapseState)" }
        $p = Get-Pattern $element ([System.Windows.Automation.SelectionItemPattern]::Pattern)
        if ($p) { $line += " selected=$($p.Current.IsSelected)" }
        $p = Get-Pattern $element ([System.Windows.Automation.ValuePattern]::Pattern)
        if ($p) { $line += " value=$(Format-Text $p.Current.Value)" }
        $p = Get-Pattern $element ([System.Windows.Automation.RangeValuePattern]::Pattern)
        if ($p) { $line += " range=$($p.Current.Value) of $($p.Current.Minimum)..$($p.Current.Maximum)" }
        $line
    } catch [System.Windows.Automation.ElementNotAvailableException] {
        '(gone)'
    }
}

function Write-Tree($element, [int]$depth) {
    ('  ' * $depth) + (Format-Element $element)
    $child = $walker.GetFirstChild($element)
    while ($child) {
        Write-Tree $child ($depth + 1)
        $child = $walker.GetNextSibling($child)
    }
}

# A program shows its window only after its first frame, so wait up to 10 s for a match.
function Find-Window {
    $root = [System.Windows.Automation.AutomationElement]::RootElement
    $until = (Get-Date).AddSeconds(10)
    while ($true) {
        $all = @($root.FindAll([System.Windows.Automation.TreeScope]::Children, [System.Windows.Automation.Condition]::TrueCondition))
        $hits = @($all | Where-Object {
            try {
                (-not $ProcessId -or $_.Current.ProcessId -eq $ProcessId) -and (-not $Title -or $_.Current.Name -like $Title)
            } catch [System.Windows.Automation.ElementNotAvailableException] { $false }
        })
        if ($hits.Count -gt 0 -or (Get-Date) -ge $until) { break }
        Start-Sleep -Milliseconds 100
    }
    if ($hits.Count -ne 1) {
        # With no match, show what this session does have.
        $(if ($hits) { $hits } else { $all }) | ForEach-Object {
            try { Write-Host "  pid $($_.Current.ProcessId) $(Format-Element $_)" } catch [System.Windows.Automation.ElementNotAvailableException] { }
        }
        $where = "session $([Diagnostics.Process]::GetCurrentProcess().SessionId)"
        if (-not [Environment]::UserInteractive) { $where += ', which shows no windows: run it in the logged-on session' }
        throw "uia-tree.ps1: $($hits.Count) windows match, want 1 ($where)"
    }
    $hits[0]
}

# The one element of the window that -Id, -Name and -Type name.
function Find-Target {
    $hits = @($window.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition) | Where-Object {
        (-not $Id -or $_.Current.AutomationId -ceq $Id) -and (-not $Name -or $_.Current.Name -ceq $Name) -and
        (-not $Type -or $_.Current.ControlType.ProgrammaticName -eq "ControlType.$Type") -and
        ($Action -ne 'text' -or (Get-Pattern $_ ([System.Windows.Automation.TextPattern]::Pattern)))
    })
    if ($hits.Count -ne 1) {
        $hits | ForEach-Object { Write-Host "  $(Format-Element $_)" }
        throw "uia-tree.ps1: $($hits.Count) elements match, want 1; narrow with -Id, -Name, -Type"
    }
    $hits[0]
}

function Get-RequiredPattern($element, $pattern) {
    $p = Get-Pattern $element $pattern
    if (-not $p) { throw "uia-tree.ps1: no $([System.Windows.Automation.Automation]::PatternName($pattern)) pattern on $(Format-Element $element)" }
    $p
}

# The window answers S_OK at once and acts on its next turn (R49), so wait for the state.
function Wait-State([scriptblock]$reached) {
    for ($i = 0; $i -lt 40; $i++) {
        if (& $reached) { return }
        Start-Sleep -Milliseconds 50
    }
    throw "uia-tree.ps1: $Action had no effect after 2 s: $(Format-Element $target)"
}

function Test-Text($element) {
    $units = [System.Windows.Automation.Text.TextUnit]
    $start = [System.Windows.Automation.Text.TextPatternRangeEndpoint]::Start
    $end = [System.Windows.Automation.Text.TextPatternRangeEndpoint]::End
    $pattern = Get-RequiredPattern $element ([System.Windows.Automation.TextPattern]::Pattern)
    $document = $pattern.DocumentRange
    $text = $document.GetText(-1)
    "text: $($text.Length) UTF-16 units"
    # String.Equals is ordinal; -ceq skips characters with no weight, such as bidi marks.
    if ($Expect) {
        $want = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $Expect).ProviderPath, [Text.Encoding]::UTF8)
        if ([string]::Equals($text, $want)) { "ok   text equals $Expect" }
        else { $script:failed++; "FAIL text differs from $Expect ($($want.Length) UTF-16 units)" }
    }
    foreach ($unit in $units::Character, $units::Word, $units::Line) {
        $range = $document.Clone()
        $range.MoveEndpointByRange($end, $document, $start)
        $range.ExpandToEnclosingUnit($unit)
        $joined = New-Object Text.StringBuilder
        $steps = 0
        $outside = 0
        while ($text.Length -gt 0) {
            $steps++
            [void]$joined.Append($range.GetText(-1))
            if ($unit -eq $units::Line) {
                $boxes = @($range.GetBoundingRectangles() | ForEach-Object { Format-Box $_ })
                "  line $steps $(Format-Text $range.GetText(-1)) $($boxes -join ' ')"
            }
            if ($unit -eq $units::Character) {
                $line = $range.Clone()
                $line.ExpandToEnclosingUnit($units::Line)
                if ($line.CompareEndpoints($start, $range, $start) -gt 0 -or $line.CompareEndpoints($end, $range, $end) -lt 0) { $outside++ }
            }
            # A walk that gives more than the text would never end.
            if ($joined.Length -gt $text.Length -or $range.Move($unit, 1) -eq 0) { break }
        }
        if ([string]::Equals($joined.ToString(), $text)) { "ok   $steps x $unit give the whole text" }
        else { $script:failed++; "FAIL $steps x $unit give $($joined.Length) UTF-16 units, not the text" }
        if ($outside) { $script:failed++; "FAIL $outside characters lie outside their line" }
    }
    foreach ($selection in $pattern.GetSelection()) {
        $before = $document.Clone()
        $before.MoveEndpointByRange($end, $selection, $start)
        $at = $before.GetText(-1).Length
        $selected = $selection.GetText(-1)
        if ($at + $selected.Length -le $text.Length -and [string]::Equals($text.Substring($at, $selected.Length), $selected)) {
            "ok   selection $at+$($selected.Length) $(Format-Text $selected)"
        } else { $script:failed++; "FAIL selection $at+$($selected.Length) $(Format-Text $selected) is not the text there" }
    }
}

if (-not $ProcessId -and -not $Title) { throw 'uia-tree.ps1: give -ProcessId or -Title' }
$failed = 0
$walker = if ($Raw) { [System.Windows.Automation.TreeWalker]::RawViewWalker } else { [System.Windows.Automation.TreeWalker]::ControlViewWalker }
$window = Find-Window

if ($Action -eq 'tree') {
    Write-Tree $window 0
} elseif ($Action -eq 'focus') {
    $last = $null
    $until = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $until) {
        $focus = [System.Windows.Automation.AutomationElement]::FocusedElement
        if ($focus -and -not ($last -and [System.Windows.Automation.Automation]::Compare($focus, $last))) {
            "pid $($focus.Current.ProcessId) $(Format-Element $focus)"
            $last = $focus
        }
        Start-Sleep -Milliseconds 50
    }
} elseif ($Action -eq 'tab') {
    $owner = $window.Current.ProcessId
    [void](New-Object -ComObject WScript.Shell).AppActivate($owner)
    Start-Sleep -Milliseconds 300
    $first = [System.Windows.Automation.AutomationElement]::FocusedElement
    "start $(Format-Element $first)"
    $moved = $false
    for ($i = 1; $i -le $Count; $i++) {
        # Never type into another program.
        if ([System.Windows.Automation.AutomationElement]::FocusedElement.Current.ProcessId -ne $owner) { throw 'uia-tree.ps1: the window does not have the focus' }
        [System.Windows.Forms.SendKeys]::SendWait('{TAB}')
        Start-Sleep -Milliseconds 200
        $focus = [System.Windows.Automation.AutomationElement]::FocusedElement
        if (-not [System.Windows.Automation.Automation]::Compare($focus, $first)) { $moved = $true }
        "tab $i $(Format-Element $focus)"
    }
    if (-not $moved) { throw 'uia-tree.ps1: the focus never moved' }
} elseif ($Action -eq 'text') {
    $target = Find-Target
    Format-Element $target
    Test-Text $target
} else {
    if (-not $Id -and -not $Name) { throw "uia-tree.ps1: $Action needs -Id or -Name" }
    $target = Find-Target
    "before $(Format-Element $target)"
    switch ($Action) {
        'setfocus' {
            $target.SetFocus()
            Wait-State { $target.Current.HasKeyboardFocus }
        }
        'invoke' {
            (Get-RequiredPattern $target ([System.Windows.Automation.InvokePattern]::Pattern)).Invoke()
            Start-Sleep -Milliseconds 300
        }
        'toggle' {
            $p = Get-RequiredPattern $target ([System.Windows.Automation.TogglePattern]::Pattern)
            $was = $p.Current.ToggleState
            $p.Toggle()
            Wait-State { $p.Current.ToggleState -ne $was }
        }
        'expand' {
            $p = Get-RequiredPattern $target ([System.Windows.Automation.ExpandCollapsePattern]::Pattern)
            $p.Expand()
            Wait-State { $p.Current.ExpandCollapseState -eq 'Expanded' }
        }
        'collapse' {
            $p = Get-RequiredPattern $target ([System.Windows.Automation.ExpandCollapsePattern]::Pattern)
            $p.Collapse()
            Wait-State { $p.Current.ExpandCollapseState -eq 'Collapsed' }
        }
        'select' {
            $p = Get-RequiredPattern $target ([System.Windows.Automation.SelectionItemPattern]::Pattern)
            $p.Select()
            Wait-State { $p.Current.IsSelected }
        }
        'value' {
            $p = Get-RequiredPattern $target ([System.Windows.Automation.ValuePattern]::Pattern)
            $p.SetValue($Value)
            Wait-State { [string]::Equals($p.Current.Value, $Value) }
        }
    }
    "after  $(Format-Element $target)"
}
if ($failed) { exit 1 }
