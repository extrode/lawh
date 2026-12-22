# Lawh

<div class="hero">
<p class="hero-name"><span lang="ar" dir="rtl">لوح</span> Lawh</p>
<p class="hero-pitch">A native UI kit for <a href="https://github.com/ikhbat-org/bayan">Bayān</a>, built for Arabic as much as English.</p>
<p class="hero-sub">Real AppKit windows from Bayān code. Nothing runs while the app is idle, and only what changed is redrawn. Right-to-left text, localization and accessibility are built in, not added later.</p>
<p class="hero-links"><a class="hero-btn primary" href="get-started.html">Get started</a> <a class="hero-btn" href="controls.html">See the controls</a> <a class="hero-btn" href="https://github.com/extrode/lawh">GitHub</a></p>
</div>

![The controls gallery in English](../../docs/assets/screens/gallery-en.png)

## A window in twenty lines

A text field, a button, and a label that answers. Your app owns the loop: take an event, hand it to `ui.handle`, act on what the controls post, draw.

```swift
public void run(ref Platform p) uses alloc, console, suspend {
    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
    let page = ui.column(to: ui.root)
    let name = ui.textField(Text.verbatim("Name"), to: page, text: "world")
    let greet = ui.button(Text.verbatim("Greet"), to: page)
    let answer = ui.label(Text.verbatim(""), to: page)

    var loop = UiLoop.make()
    while true {
        loop.endTurn()
        let e = loop.next(ref p, busy: false)
        break if e.kind == .quit
        let _ = ui.handle(e, to: ref p)
        if e.kind == .control && e.key == "press" && e.source == Access.key(greet) {
            ui.setText(answer, to: Text.verbatim($"Hello, {ui.text(name)}!"))
        }
        loop.frame()
        ui.frame(to: ref p)
    }
    loop.flush(ref p)
}
```

![The hello window after pressing Greet](../../docs/assets/screens/hello.png)

[Your first window](01-get-started/02-first-window.md) walks through it line by line.

## What you get

<div class="feature-grid">
<a class="feature" href="get-started-first-window.html"><strong>Native macOS windows</strong><span>AppKit and CoreText through Bayān's FFI. No web view, no helper process.</span></a>
<a class="feature" href="guides-text-and-bidi.html"><strong>Arabic and Hebrew</strong><span>Unicode BiDi, shaping, and a caret that moves visually through mixed text.</span></a>
<a class="feature" href="guides-localization.html"><strong>Localization</strong><span>Fluent catalogs, CLDR plurals and numbers, XLIFF, mirrored layout, pseudo-locales.</span></a>
<a class="feature" href="guides-accessibility.html"><strong>Accessibility</strong><span>Every control is in the accessibility tree. VoiceOver basics work.</span></a>
<a class="feature" href="guides-responsiveness.html"><strong>A UI thread that never waits</strong><span>Handlers run on a time budget with a hang watchdog. Slow work goes to a task.</span></a>
<a class="feature" href="guides-testing.html"><strong>UI tests</strong><span>Drive your app headless in a unit test, or a real window from a script.</span></a>
<a class="feature" href="controls.html"><strong>The controls</strong><span>Buttons, checkbox, text field and area, a 100k-row list, scroll and split views, overlays and more.</span></a>
<a class="feature" href="guides-layout-and-styles.html"><strong>CSS you can trust</strong><span>A strict CSS subset, compiled ahead of time. Logical properties only, so layouts mirror.</span></a>
<a class="feature" href="releases.html"><strong>Linux and Windows</strong><span>The library and its headless tests build and pass on Linux; on Windows only the core does so far. No window opens yet.</span></a>
</div>

## Status

> [!WARNING]
> 0.1.0 is a **macOS developer preview**. The API can change in any 0.x release, and the UI test kit is the newest part.

Lawh is source-available under the [ISL-NC 1.2 license](05-license/01-index.md): free for personal, study and non-profit use; commercial use needs a license from Extrode. The Midad editor and the Dalil file browser are built on it.
