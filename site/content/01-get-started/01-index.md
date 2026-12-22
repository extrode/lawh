# Install

Lawh is a Bayān library. You need Bayān itself, a checkout of Lawh, and a Mac to open windows. Linux builds Lawh and runs its headless tests, Windows builds only the core so far; neither opens a window yet.

## 1. Get Lawh and Bayān

Lawh builds against one Bayān release, **v0.5.6**. The repo has a script that downloads it for your OS, checks its hash and prints its path:

```sh
git clone https://github.com/extrode/lawh && cd lawh
git checkout v0.1.0
export BAYAN=$(bash scripts/install-bayan.sh)   # Bayān v0.5.6 in tmp/bayan/
```

On Windows, install Bayān v0.5.6 from its [releases page](https://github.com/ikhbat-org/bayan/releases/tag/v0.5.6) by hand.

An older Bayān will not build Lawh. If your app was written for 0.5.5, run `bayan format --input-forms src` (and the same for `tests`) once when you move up.

## 2. Add Lawh to your app

Put your app beside the Lawh checkout and name Lawh in your `package.byn`:

```swift
Package {
    name: "local/hello",
    version: "0.1.0",
    edition: 2027,
    kind: .app,
    deps: [Dep { name: "local/lawh", path: "../lawh", rev: "v0.1.0" }],
}
```

`path` is relative to your `package.byn`. `rev` pins the release: the build refuses a Lawh tree at any other commit, so a stray `git pull` in the checkout cannot change your app under you. Drop `rev` only when you need an unreleased commit.

Lawh's own tests are never compiled into your app.

## 3. Import what you use

Every Lawh module sits under the prefix `lawh`. The ones an app usually needs:

| Import | Gives you |
|---|---|
| `lawh.kit.platform` | `Platform`, `PlatformEvent`, `PlatformOptions` (the `--size`, `--title`, `--ui-script`, `--snapshot` flags) |
| `lawh.kit.platform.macos` | `NativePlatform.open(ref options)`: the AppKit window |
| `lawh.kit.ui.control` | `Ui` and every control, `handle`, `frame` |
| `lawh.kit.ui.node` | `NodeId`, the handle every control call returns |
| `lawh.kit.ui.access` | `Access.key(node)`: tells you which control posted an event |
| `lawh.kit.ui.render.contract` | `GlyphSource.synthetic()` for `Ui.makeDefault` |
| `lawh.kit.locale` | `Text`, catalogs, switching language |
| `lawh.kit.ui.run` | `UiLoop` (time budget and hang watchdog) and tasks |
| `lawh.kit.ui.testkit`, `lawh.kit.ui.testkit.el` | UI tests: `UiTest.live` and the `el` finder |
| `lawh.kit.ui.text`, `lawh.kit.ui.edit` | Shaping, BiDi and editing commands without the controls |

Next: [your first window](02-first-window.md).
