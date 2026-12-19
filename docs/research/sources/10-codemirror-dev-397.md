Source: https://github.com/codemirror/dev/issues/397
Title: RTL visual order for arrow key movement is not working as expected · Issue #397 · codemirror/dev · GitHub
Fetched: 2026-12-19T06:51:57.038Z

This repository was archived by the owner on Apr 15, 2026. It is now read-only.

## Repository navigation

This repository was archived by the owner on Apr 15, 2026. It is now read-only.

# RTL visual order for arrow key movement is not working as expected #397

Copy link Open activity panel

Copy link Open activity panel

Closed

Closed

[RTL visual order for arrow key movement is not working as expected](https://github.com/codemirror/dev/issues/397#top)#397

Copy link Open activity panel

## Description

[Alaboudi1](https://github.com/Alaboudi1)

opened [on Feb 17, 2021](https://github.com/codemirror/dev/issues/397#issue-809804324)

Issue body actions

First, thanks for supporting RTL text! I used the rtl mode in CM 5 and worked great. However, I migrate to CM because it offers better support for touch screens. The rtl works out of the box but the visual order for arrow key movement is not working as expected. The cursor location does not reflect the actual location in the text.

## Comments

Sort comments: Oldest

-

### marijnh commented on Feb 17, 2021

[marijnh](https://github.com/marijnh)

[on Feb 17, 2021](https://github.com/codemirror/dev/issues/397#issuecomment-780374003)

Member

More actions

You're going to have to provide a more detailed description of what you're doing, what happens, and what you were expecting.

-

### Alaboudi1 commented on Feb 18, 2021

[Alaboudi1](https://github.com/Alaboudi1)

[on Feb 18, 2021](https://github.com/codemirror/dev/issues/397#issuecomment-780987569)

Author

More actions

Here is the sandbox [https://codesandbox.io/s/react-codemirror-72-n8tzd-forked-8xsz6?file=/src/cm6.js](https://codesandbox.io/s/react-codemirror-72-n8tzd-forked-8xsz6?file=/src/cm6.js)

Try to move the cursor in cm5 and cm6 and then press enter or insert a char at the cursor position. You will see that in cm6, the insertion is not aligned with the original cursor position.

It is a very weird bug, here are some observations:

- If I remove this CSS code `.cm-wrap { height: 100% } .cm-scroller { overflow: auto }`, the bug is fixed.

- If I remove the first empty line in the string source code, the bug is fixed.

In cm5, everything works as expected with no changes.

-

### marijnh commented on Feb 18, 2021

[marijnh](https://github.com/marijnh)

[on Feb 18, 2021](https://github.com/codemirror/dev/issues/397#issuecomment-781363850)

Member

More actions

The problem appears to be that the cursor is drawn in the wrong place. Looking into it.

-

### marijnh commented on Feb 18, 2021

[marijnh](https://github.com/marijnh)

[on Feb 18, 2021](https://github.com/codemirror/dev/issues/397#issuecomment-781372596)

Member

More actions

I can't reproduce this in a simpler setup. Could you try to create a page that shows the problem without relying on React?

-

### Alaboudi1 commented on Feb 18, 2021

[Alaboudi1](https://github.com/Alaboudi1)

[on Feb 18, 2021](https://github.com/codemirror/dev/issues/397#issuecomment-781373762)

Author

More actions

Sure, will look at it later today 👍

-

### Alaboudi1 commented on Feb 21, 2021

[Alaboudi1](https://github.com/Alaboudi1)

[on Feb 21, 2021](https://github.com/codemirror/dev/issues/397#issuecomment-782892749)

Author

More actions

Sorry, I got busy. Here is a link for simple setup [https://codesandbox.io/s/bold-wildflower-r8z2n?file=/index.html](https://codesandbox.io/s/bold-wildflower-r8z2n?file=/index.html)

I still thinkk that the css `.cm-wrap { height: 100% } .cm-scroller { overflow: auto }` has something to do with the bug

Note: you may need to refresh the iframe inside the codesandbox to make the example work.

-

[marijnh](https://github.com/marijnh)
added a commit that references this issue [on Feb 22, 2021](https://github.com/codemirror/dev/issues/397#event-4359974153)

[Fix selection drawing in RTL mode when there's a scrollbar](https://github.com/codemirror/view/commit/87c64821ee20e75318ba8954caed18f8f1352d00)

[87c6482](https://github.com/codemirror/view/commit/87c64821ee20e75318ba8954caed18f8f1352d00)

-

### marijnh commented on Feb 22, 2021

[marijnh](https://github.com/marijnh)

[on Feb 22, 2021](https://github.com/codemirror/dev/issues/397#issuecomment-783411007)

Member

More actions

The problem was that the scrollbar width was causing the drawn selection to be positioned incorrectly. Attached patch should help.

Reacted by Abdulaziz Alaboudi

-

### Alaboudi1 commented on Feb 22, 2021

[Alaboudi1](https://github.com/Alaboudi1)

[on Feb 22, 2021](https://github.com/codemirror/dev/issues/397#issuecomment-783413919)

Author

More actions

Thanks! I suppose that patch is now in npm as well?

-

### marijnh commented on Feb 22, 2021

[marijnh](https://github.com/marijnh)

[on Feb 22, 2021](https://github.com/codemirror/dev/issues/397#issuecomment-783429331)

Member

More actions

It is now (`@codemirror/view` 0.17.10)

-

[marijnh](https://github.com/marijnh)
closed this as [completed](https://github.com/codemirror/dev/issues?q=is%3Aissue%20state%3Aclosed%20archived%3Afalse%20reason%3Acompleted)[on Feb 22, 2021](https://github.com/codemirror/dev/issues/397#event-4360129048)

[Sign up for free](https://github.com/signup?return_to=https://github.com/codemirror/dev/issues/397)**to join this conversation on GitHub.** Already have an account? [Sign in to comment](https://github.com/login?return_to=https://github.com/codemirror/dev/issues/397)

## Metadata

## Metadata

### Assignees

No one assigned

### Labels

No labels

No labels

### Type

No type

### Projects

No projects

### Milestone

No milestone

### Relationships

None yet

### Development

No branches or pull requests

## Issue actions

-