# BloodCloud

A desktop app to deploy, control and chat with your own AI models on Modal.

[Modal](https://modal.com) is a cloud service that runs your code on rented GPUs. BloodCloud is not made
or endorsed by Modal.

## Status

Early. It runs on Linux only and is written in [Blood](https://blood-lang.org/); the script that runs on
Modal is Python.

What it cannot do yet:

- The interface and the detailed manual in [dashboard/README.md](dashboard/README.md) are German only.
- Inside the app and in the installed files it is still called "Modal".
- There is no release; you build it yourself.

## Install

You need Blood 0.0.25, Clang 19 or newer, wgpu-native, curl and the Modal CLI, signed in with `modal setup`.

```sh
./install.sh
```

Then start it with `modal-app` or from the application menu.

**Running a model costs money** on your Modal account. The manual says which actions do.
