# redmine.wasm

Builds [Redmine](https://www.redmine.org/) to run entirely in a web browser:
Ruby runs on [ruby.wasm](https://github.com/ruby/ruby.wasm), and the database is
[PGlite](https://pglite.dev), PostgreSQL compiled to WebAssembly. There is no
server-side process; any static file server can serve it.

Try it on GitHub Pages: https://nishidayuya.github.io/redmine.wasm/, which
redirects to the directory of the latest release of Redmine, such as
https://nishidayuya.github.io/redmine.wasm/7.0/.

Sign in as `admin` with the password `admin`; Redmine then asks to change it.
Each browser keeps its own Redmine, with its own data, in IndexedDB and the
Origin Private File System. Clearing the site data of the browser resets it.

The first start downloads about 60 MB.

## Building

`bin/build` clones Redmine into a temporary directory, places the files for
WebAssembly into it, builds it, and writes the result into `dist/`:

- `dist/{major.minor}/`, such as `dist/7.0/` for Redmine 7.0.4, where Redmine
  starts.
- `dist/index.html`, which redirects to it, and `dist/redmine.html`, which
  does too for the links to where Redmine started before v0.2.0.

Requirements:

- [mise](https://mise.jdx.dev/), which installs Ruby, Node.js, Rust with its
  `wasm32-wasip1` target, and [wasi-vfs](https://github.com/kateinoigakukun/wasi-vfs)
  as `mise.toml` lists them.
- git, xz, a C compiler, make and libclang (`libclang-dev` on Debian and
  Ubuntu), for building Ruby and the gems for the host and for WebAssembly.
- Access to GitHub, rubygems.org, cache.ruby-lang.org, ftp.gnu.org and the npm
  registry.

```sh
mise exec -- bin/build
```

Options:

| Option | Default | |
|---|---|---|
| `--redmine-version=X.Y.Z` | The latest release of Redmine | The version of Redmine to build: a tag of https://github.com/redmine/redmine |
| `--ruby-version=X.Y` | The newest that the Redmine supports | The version of Ruby in ruby.wasm, by its major and minor versions |
| `--keep` | | Keep the clone of Redmine, to look into the build |

Most of the time of the first build goes to building Ruby and the extensions of
the gems for WebAssembly. They are cached in `tmp/cache`, for each version of
Redmine and of Ruby in ruby.wasm. Since the cache keeps absolute paths of the
clone, the clone is always made in `redmine-wasm/redmine` of the temporary
directory (`/tmp` or `$TMPDIR`), and only one `bin/build` runs at a time.

`dist/{major.minor}/versions.json` tells what was built: the versions of Redmine, of Ruby in
ruby.wasm and on the host, the directory of `wasm/` used, and the commit of this
repository.

To try it, serve `dist/` over HTTP, for example with WEBrick:

```sh
gem install webrick
ruby -run -e httpd dist -b 127.0.0.1 -p 8000
```

and open http://localhost:8000/, which redirects to Redmine. Service workers do not work on `file://` URLs,
nor over plain HTTP on hosts other than `localhost`.

### Versions

- Ruby that runs `bin/build`, and builds Redmine on the host, is that of
  `mise.toml`. It must satisfy the `ruby` requirement of the Gemfile of the
  Redmine to build.
- Ruby in ruby.wasm is chosen among the versions that ruby.wasm can build, as
  [wasmify-rails](https://github.com/palkan/wasmify-rails) patches them: by
  default the newest that satisfies the `ruby` requirement of the Gemfile of
  Redmine. It is written into `config/wasmify.yml` of the clone.

### Files for each version of Redmine

`wasm/{version}/` has the files used for the versions of Redmine up to
`{version}`: `bin/build` uses the directory of the smallest version not older
than the Redmine to build, or `wasm/latest/` when there is none.

- `files/`: copied into the clone of Redmine as they are.
- `patches/`: applied to the clone of Redmine with `git apply`, in the order of
  their names.

`wasm/latest/files/wasm/README.md` tells how Redmine runs in the browser and how
`wasm/build.rb` builds it.

## Tests

```sh
mise exec -- bundle install
mise exec -- bundle exec ruby test/redmine_wasm/versions_test.rb
```

To check the build in a browser with Playwright, build with `--keep`, serve
`dist/` as above, and run the test in the clone, which has Playwright installed:

```sh
mise exec -- bin/build --keep
BROWSER_PATH=/usr/bin/chromium mise exec -- node /tmp/redmine-wasm/redmine/wasm/test/browser.mjs chromium http://127.0.0.1:8000/7.0/
```

It signs in, creates a project and an issue with an attachment, reloads, and
checks them.

## Publishing

Pushing a tag starting with `v` runs `.github/workflows/pages.yml`, which builds
the latest release of Redmine with `bin/build` and publishes `dist/` on GitHub
Pages. Each deployment replaces the whole site, so only the directory of the
version built is published.

The workflow also builds on `main`, when it is pushed to and every Monday,
without publishing. GitHub Actions restores caches only from the same ref or
the default branch: this keeps the cache of the build on `main`, so that a new
tag builds in a few minutes instead of building Ruby and the gems for
WebAssembly again.

## History

The files for WebAssembly come from
[nishidayuya/redmine#2](https://github.com/nishidayuya/redmine/pull/2).

## Limitations

- There is no network and there are no external commands: no email, no
  repositories, no LDAP, no thumbnails or PNG export with ImageMagick.
- Where the Origin Private File System is not available, as in private browsing
  of Safari, attachments are kept in memory only, until the page is reloaded.
