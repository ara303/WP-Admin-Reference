# STATUS: WIP

This fork aims to make the WP-Admin-Reference repo from BracketSpace work indefinitely by running it locally as a full LAMP (or similar) stack but compiling to a static site for permanent hosting. 

It is a work-in-progress project at the moment.

[View the static WP-Admin Reference site.](https://ara303.github.io/WP-Admin-Reference)

## Static site builds

Start the DDEV project before building. The build script gets its URL directly from DDEV, so no hostname configuration is needed:

```sh
./build-static.sh
```

The generated site is written to `static/`. Cache-busting query strings are removed from generated asset filenames and references.

To regenerate and stage `static/` automatically before every commit, enable the tracked Git hooks once after cloning:

```sh
git config core.hooksPath .githooks
```

With the hook enabled, a normal `git commit` runs the build and includes the generated changes. DDEV must be running; a failed build stops the commit. As with other Git hooks, `git commit --no-verify` bypasses it when necessary.
