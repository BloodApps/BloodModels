# BloodModels

A desktop app to deploy, control and chat with your own AI models on Modal.

[Modal](https://modal.com) is a cloud service that runs your code on rented GPUs. BloodModels is not made
or endorsed by Modal.

## Status

Early. It runs on Linux only and is written in [Blood](https://blood-lang.org/); the script that runs on
Modal is Python.

What it cannot do yet:

- The detailed manual in [dashboard/README.md](dashboard/README.md) and the scripts it writes are German only.
- There is no release; you build it yourself.

## Install

You need Blood 0.0.30, Clang 19 or newer, wgpu-native and the Modal CLI, signed in with `modal setup`.
Building also needs curl: Blood downloads AWS-LC with it.

```sh
./install.sh
```

Then start it with `bloodmodels` or from the application menu.

**Running a model costs money** on your Modal account. The manual says which actions do.

Every request to a model needs a proxy token of your Modal workspace, which is also the API key:
create it with `modal workspace proxy-tokens create`, allow it with
`modal workspace proxy-tokens allow wk-… main` and enter `wk-….ws-…` under “Settings”. Models
deployed with an earlier version stay public until you deploy them again or stop them.

The app talks to Hugging Face and to your model server itself, over TLS 1.3 with the certificates of
your system. It does not use a proxy, also not the one in `HTTPS_PROXY`.

## Website

The website is built from [site/](site) with the shared template of
[BloodTheme](https://github.com/BloodApps/BloodTheme/tree/main/web). It needs Git and Node.js:

```sh
sh site/build.sh _site
python3 -m http.server -d _site
```

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md) and [SECURITY.md](SECURITY.md). Changes are listed in the
[changelog](CHANGELOG.md).

## License

[MIT](LICENSE)

The built program contains [AWS-LC](https://github.com/aws/aws-lc), which has its own licences. Blood
downloads them with it, to `~/.cache/blood/v1/pkgs/native/`.
