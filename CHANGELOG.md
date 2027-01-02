# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## Unreleased

### Security

- The address of a model no longer accepts requests without a proxy token of your Modal workspace, so nobody else can start your GPU. Create a token, use it as the API key, and deploy each model again.

### Changed

- The installer and the scripts written by “Connect” speak English. Cards under “Connections” may show
  “Out of date” once; press “Connect” again.
- The app talks to Hugging Face and to your model servers itself and no longer needs `curl` to run (building it still does). It connects with TLS 1.3 only, checks certificates against those of your system and no longer uses a proxy from `HTTPS_PROXY`. Run `./install.sh` again.
- The app is built with Blood 0.0.30 (before: 0.0.25), and scrolling with the mouse wheel is smooth now.
  Run `blood update`, then `./install.sh` again.
- The app is now called BloodModels: window, command `bloodmodels`, menu entry, icon and config folder. An existing installation keeps its models and API key; run `./install.sh` again.
- The app is called BloodCloud everywhere: window, command `bloodcloud`, menu entry, icon and config folder. An existing installation keeps its models and API key; run `./install.sh` again.

### Added

- A website for BloodModels in English and German.
- A desktop window to deploy, start, stop and chat with your own models on Modal.
- A list of models with search on Hugging Face, costs and remaining credit.
- One-click connections for OpenCode, Claude Code and OpenAI-compatible programs.
- The app is available in English and German: a German system gets German, every other one English.
