# examples

Small apps written as an app outside Lawh is (a path dependency in each `package.byn`), to compare app-API designs
side by side (docs/architecture/019-app-api-design.md). Each runs headless with `--fake-host <keys>`;
`scripts/demo-check.sh` diffs them with `testdata/demo/api-today.txt`.

- `api-today/`: the two-screen app on today's API.
- `api-a/`: the same app on option (a), a prototype layer (`plus.byn`) over today's `Ui`. Not part of the kit.
