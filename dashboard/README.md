# BloodModels: manual

A small desktop window for the language model deployed on Modal, without a command line.

The side bar is on the left: the six pages, the state of the server (colour and text) and the buttons that fit that state (“Deploy”, “Start”, “Stop”, “Cancel deploying”; the progress while stopping). “Stop” has its fixed place at the top and can be used while a container runs or is being woken. Errors and progress are at the top of every page.

| Page | Content |
|---|---|
| Chat | chat with the model; the answer appears while it is written (newest message at the bottom, the model on the left, you on the right; the reasoning of the model on request; “Cancel” while a request runs; “New chat” empties the history once no answer is outstanding); above it the status, the cost today and this month and the credit left; live figures beside it in wide windows |
| Models | manage the models, see “Models” |
| Status | containers, running time, hourly rate and where it comes from, estimated cost, requests, tokens, response time |
| Usage & credit | credit left and usage according to Modal, by app and resource; “Refresh”, “Open usage at Modal” |
| Connections | “Connect”, “Test” (costs money) and “Disconnect” for OpenCode, Claude Code (unofficial, not tested against this server) and OpenAI-compatible programs |
| Settings | set up the API key; below it the other values in effect and the variables that change them (view only) |

The window is at least 900 × 600.

The app is available in English and German: a German system gets German, every other one English.

**Running containers:** As soon as one runs, the top of every page lists the containers of all watched apps: end of the container ID, GPU, model, running time, “ready” or “still starting” and the estimated cost so far, above that their number and the hourly rate of all together. From two containers on the list has a yellow frame; a long list scrolls inside it. What is unknown is written as a word, not as 0. “probably” before the GPU means that it comes from the model entry, because it is not certain what the container was deployed with. The app cannot notice a deploy made outside it, for example in a terminal; the GPU shown can then be wrong. A container counts as “ready” when its log shows it or when it is the only one that can have answered; “being checked” when a server has answered but maybe another one (the app then reads the logs one after the other, and after three tries each only every 5 minutes). Without a start time it says “waiting to start”. If there is also an error message in the chat and little height, one line of the list remains to scroll. Every line has its own “Stop”, see below; a short note about it is then in the title line.

**Stopping single containers:** The “Stop” of a line only runs `modal container stop <id> --yes` for that container (without `--graceful`); the app and the other containers keep running. Requests the container is working on break off (Modal may pass them to another one), and if more requests arrive, Modal can start a new one at once; that also holds for the app's own requests while “Start” or a message is waiting. A container that appears within 2 minutes after an accepted command is marked “new” for 3 minutes. A failed command is shown below the line with the message from Modal. While a command runs, further ones wait (“Waiting …”). 30 seconds after an accepted command the button can be pressed again if the container is still listed; if the list could not be read, the app says that it does not know whether the container has ended. Stopping a single container is never repeated by itself and never leads to `modal app stop`. To switch everything off: “Stop” in the side bar (active model) or in the line of the other model at the top of the page.

## Requirements

- Blood 0.0.30 and Clang 16 or newer
- curl, for building only: Blood downloads AWS-LC with it. The app does not need it to run.
- wgpu-native: `paru -S wgpu-native`
- the Modal CLI, signed in
- an API key (see “API key”)
- `secret-tool` (package `libsecret`) and a keyring such as KWallet or GNOME Keyring; without them the key is saved in a file
- `xdg-open` for the button “Open usage at Modal”

Optional:

| Variable | Meaning |
|---|---|
| `VLLM_API_KEY` | API key. Takes precedence over the saved one. |
| `DASHBOARD_USD_PER_HOUR` | Hourly rate for the cost estimate. Takes precedence over the rate from `modal billing rates`. If neither is available, 2.0 applies. |
| `DASHBOARD_USD_CREDITS` | Free credit per month in USD, default 30. |
| `DASHBOARD_PROJECT_DIR` | Data folder with `serve.py` and `models.json`. Without it `~/bloodmodels` applies, and only this folder (see “Data folder”). |
| `LLM_CONTEXT` | Context size in tokens, a positive whole number; with anything else nothing is deployed. Without it the value of the model in `models.json` applies. `serve.py` reads it while deploying; the dashboard reads the same variable for “Connections”. It holds for every model. If you deployed with another value, it has to be set here too. |

The value of 131072 tokens for `qwen4-35b` rests on an estimate with `llama-fit-params` (about 26 of 48 GB of graphics memory). It has not been measured on the L40S.

While deploying and downloading, the dashboard sets `MODEL_ID` to the chosen model itself; a `MODEL_ID` from the environment does not count. In a terminal, `MODEL_ID=<id> modal deploy serve.py`, run in the data folder, picks another model than the active one.

## Installing

In the repo (where `install.sh` is):

```sh
./install.sh
```

Then the app starts with `bloodmodels` or from the application menu as “BloodModels”.

The script checks the requirements and says what is missing and how to get it. It calls neither `sudo` nor Modal and installs no system packages. It builds the program in `dashboard/`, sets up the data folder and creates:

- `~/.local/bin/bloodmodels`: a start script
- `~/.local/share/applications/bloodmodels.desktop` (or under `$XDG_DATA_HOME`): the menu entry
- `~/.local/share/icons/hicolor/scalable/apps/bloodmodels.svg` (likewise): the icon, if the repo holds `assets/bloodmodels.svg`

The app still needs the program in the repo: run the script in the main folder, not in a Git worktree, and again after moving the repo.

If `~/.local/bin` is not in PATH, run once in fish:

```sh
fish_add_path ~/.local/bin
```

A start from the menu does not see variables that only your shell sets (such as `VLLM_API_KEY`, `LLM_CONTEXT`, `HF_TOKEN`). So better set up the API key under “Settings”.

### Data folder

The data folder holds `serve.py` and `models.json` with your models. It is separate from the repo: what you add in the app never ends up in the repo. The default is `~/bloodmodels`. Choose another one while installing, with an absolute path outside the repo:

```sh
env DASHBOARD_PROJECT_DIR=$HOME/other-folder ./install.sh
```

The script remembers the folder in the start script; later runs without the variable use it again. A `DASHBOARD_PROJECT_DIR` set when the app starts takes precedence.

In a terminal, run Modal in the data folder:

```sh
cd ~/bloodmodels
modal deploy serve.py
modal run serve.py::download
```

### Running it again

You can run `./install.sh` again at any time, for example after `git pull`:

- The program is built again; start script, menu entry and icon are written again.
- `serve.py` in the data folder is brought to the state of the repo. If it differed, the previous one is kept as `serve.py.bak` (further ones as `serve.py.bak2` and so on; none is overwritten). So take your own changes to `serve.py` back from there.
- `models.json` is taken from the repo only while the data folder has none. After that it is never overwritten, also when it is broken. If you choose another data folder later, your models do not move along: copy `models.json` there yourself.
- Files that do not come from `install.sh` (also a foreign `serve.py`) are not overwritten; the script then stops before it changes anything.
- The files of earlier versions (`~/.local/bin/bloodcloud` with menu entry and icon, `~/.local/bin/modal-app`, `applications/modal-app.desktop` with icon, before that `modell-dashboard`) are removed if they come from their `install.sh`.

### Uninstalling

Delete `~/.local/bin/bloodmodels`, `applications/bloodmodels.desktop` and the icon. The data folder holds your models: delete it only if you no longer need them.

## Building and starting

By hand, without installing, in the folder `dashboard`:

```sh
blood pkg fetch   # the first time only
blood build -o bloodmodels
./bloodmodels
```

Without `DASHBOARD_PROJECT_DIR` this program uses `~/bloodmodels` too; `serve.py` and `models.json` have to be there. Another folder: `env DASHBOARD_PROJECT_DIR=/path ./bloodmodels`. If the variable points into the repo, the app writes there.

## Models

The page “Models” shows the list from `models.json` in the data folder: name, GPU with hourly price (with memory and CPU once Modal has named its rates), state, files in storage and the mark “active”. The active model is the one the chat talks to and that the side bar and “Connections” refer to.

| Button | Effect |
|---|---|
| Activate | the window switches to this model. A running server of the previous one keeps running and costs money |
| Download / Download again / Cancel download | loads the files from Hugging Face into the volume `modelle`, one model at a time. Again is always possible; what is there already is not transferred again |
| Deploy / Cancel deploying | `modal deploy` for this model, also again; needed after changes |
| Start | makes the model active first and wakes the server. Costs money |
| Stop | ends the running containers of this model |
| Edit | name, repo, revision, files, GPU, context, idle time |
| Remove | takes the model off the list after asking. Downloaded files stay in the volume; the dashboard never deletes anything there. A deployed app stays at Modal (to end it: `modal app stop <app>`) |

What is not possible just now is said, with the reason, below the buttons. If several models run, every page shows a line with “Stop” for the ones that are not active; “Status” and “Usage & credit” list all running ones with estimated cost.

**Where the files come from:** While downloading, the Hugging Face library notes the commit beside each file in the volume. The dashboard reads that note and warns when it does not fit the revision of the model or is missing. So after changing the repo or revision use “Download again”; otherwise the server keeps using the old files.

**Deployed and entered:** The dashboard remembers in `~/.config/bloodmodels/apps.json` (or under `$XDG_CONFIG_HOME`) with which files, GPU, context and idle time it last deployed each app, and shows also after a restart when deploying again is needed. No keys or tokens are stored there. If it does not know, for example after a deploy in a terminal, the card says so. Once the dashboard has deployed an app itself, it does not notice a later deploy with other values made in a terminal.

**Removed models:** If the app of a removed model is still deployed, the dashboard keeps an eye on it, also after a restart. If somebody wakes it, it appears with “Stop” until it ends. A model can only be removed once it is certain that nothing runs: not shortly after an attempt to wake it and only 5 minutes after a “Stop”.

**`models.json`:** If the file is suddenly missing, the dashboard changes nothing instead of creating a new list. If a model was changed elsewhere while the form was open here, nothing is saved. There is no lock between several windows: if two save at the same moment, the last change wins.

**Adding:** search on Hugging Face or paste the address of a repo and choose a GGUF file, take a suggestion or enter everything by hand. For split models one part or a pattern such as `name-*-of-00004.gguf` is enough. Preselected is the cheapest GPU that model and context fit on even by the low estimate with a margin; if one that fits safely costs at most 1.3 times as much, it is that one. Without known prices the order from cheap to expensive applies. A tight choice is marked “tight”, with the extra price of the cheapest GPU that fits safely. While editing, the GPU stays until you change it (“Choose suggestion”); a changed one is shown with the old and new price before saving. If the model fits none, none is preselected. Whether something fits is estimated from file size and context, not measured.

**Hugging Face token:** only for gated or private repos whose terms you have accepted on huggingface.co. A typed token stays in memory only, until the window is closed or “Remove” is pressed; otherwise `HF_TOKEN` applies. The input is readable while typing. While downloading it only goes to the download, not to the deployed app.

**One app per model:** Every model has its own Modal app with its own address, instead of one app being switched over. So models stay deployed independently and switching needs no new deploy. In return, several can run at the same time and cost money.

## API key

Only Modal checks the key; the server itself has none and needs no Modal secret. The dashboard takes the first one it finds:

1. the environment variable `VLLM_API_KEY`
2. the system keyring
3. the file `~/.config/bloodmodels/key` (or under `$XDG_CONFIG_HOME`), which only you can read. It is created only when the keyring cannot be reached or is locked, and moves into the keyring by itself once that is no longer so. If the keyring held another key, that one joins the previous ones. Before every change the dashboard checks with a trial entry whether the keyring is really open; it may then ask for the password.

The key is a **proxy token** of your Modal workspace. Modal turns down every request without it before a container starts. Create it like this:

```sh
modal workspace proxy-tokens create --name bloodmodels
```

Enter both parts joined by a dot: `wk-….ws-…`. Modal shows the secret only when it is created. Then allow it for the environment once, otherwise Modal answers with 401: `modal workspace proxy-tokens allow wk-… main`. You can only revoke it at Modal (`modal workspace proxy-tokens delete`).

**If you have deployed before:** Old deployments stay open until you deploy each model again or stop its app (`modal app stop <app>`). Enter the token first and then deploy again.

It is set up under “Settings”: type it and press “Apply” (the input is readable while typing). “Show” shows it for a minute at most, “Copy” puts it on the clipboard. “Reload” asks the keyring again, for example after unlocking it. “Remove key here” deletes the saved keys on this computer, not the one at Modal. If the keyring cannot be reached then, the window says that a key may still be there. If the key is missing or the server refuses it, a button on every other page leads there. Whatever replaces a key or deletes the saved ones has to be confirmed a second time.

A new key is only noted at first; the present one stays in use until you press “Use this key”. The replaced key joins the previous ones, as does a noted one that a newer one supersedes. “Use again” swaps one of them with the present one. Previous keys stay until you delete them one by one or with “Remove key here”. The dashboard never overwrites a saved key that is not stored in another place too.

Good to know:

- Several dashboard windows can share the keys. Only one can change them at a time; if another one has changed them in the meantime, the window reads them again and does nothing.
- Only a chat answer shows whether the key is right.
- If `VLLM_API_KEY` is set, a key saved here is used only after the variable is removed and the dashboard restarted.

## Connections

One card each for OpenCode, Claude Code and OpenAI-compatible programs. It shows the state (not installed, not connected, connected to a model, out of date, a foreign file in the way), its own command and, if an action is not possible, the reason. Agent tools keep the server awake and cost money while they work.

- **“Connect”** shows a preview first: every file, whether it is created, changed or deleted, the text that comes in and goes, the place of the backup and warnings. Only “Change now” writes; “Cancel” changes nothing. If a file or the model has changed since the preview, nothing is written and a new preview is shown. After switching models the card says “Out of date”: connect again.
- **“Test”** starts the installed command and sends a real request (“Reply with only OK”): for OpenCode and Claude Code the program itself, for the command for OpenAI-compatible programs the app, with the values the command sets. **It wakes the server and costs money.** If the server is not ready, it is started first. The test runs in an empty folder, for 10 minutes at most, and can be cancelled; a server that was started keeps running. The end of the answer or of the error is shown. “Test” only works when the connection fits the active model and a key is saved or `VLLM_API_KEY` is set.
- **“Disconnect”** removes, after the same preview, only what the dashboard has created: its scripts, for OpenCode its entry and the change to the menu entry of OpenCode Desktop. Your own later changes to the configuration stay. A file that holds nothing else is deleted.

Only these files are written:

| Program | File | Call |
|---|---|---|
| OpenCode | `~/.local/bin/opencode-modal`, plus the provider `modal-dashboard` in `~/.config/opencode/opencode.jsonc` (if there is one) or `opencode.json`; with OpenCode Desktop also `~/.local/bin/opencode-desktop-modal` and the `Exec` lines in `~/.local/share/applications/opencode-desktop.desktop` or `ai.opencode.desktop.desktop` | `opencode-modal`; it starts with `modal-dashboard/<id>`, the default model stays. “Test” uses your own OpenCode settings, saves a session and may repeat requests |
| Claude Code (unofficial) | `~/.local/bin/claude-modal` | `claude-modal`; its own configuration folder `~/.config/bloodmodels/claude`, `~/.claude` stays untouched |
| OpenAI-compatible | `~/.local/bin/modal-openai` | `modal-openai PROGRAM [ARGUMENTS]` sets `OPENAI_BASE_URL`, `OPENAI_API_KEY` and `OPENAI_MODEL` |

Before every change to the OpenCode configuration and the menu entry, a backup `<name>.bloodmodels-backup-<time>` is made beside it (readable by you only). Files and entries of the same name that do not come from the dashboard are never changed. The key is in none of these files: the scripts fetch it when they start, from `VLLM_API_KEY`, else from the keyring or the key file. If `~/.local/bin` is not in `PATH`, the card warns.

**Reasoning level in OpenCode:** You can choose `low`, `medium`, `high` and `xhigh`. `medium` sends `high`, because the model has no medium level.

**OpenCode Desktop:** A start from the application menu does not know `VLLM_API_KEY`. If there is `opencode-desktop.desktop` or `ai.opencode.desktop.desktop` in `~/.local/share/applications` (or under `$XDG_DATA_HOME`), “Connect” creates the script `~/.local/bin/opencode-desktop-modal` and puts it in front of the command in the `Exec` lines; the previous line is kept above as a comment, and the file is backed up first. “Disconnect” restores it byte for byte. An `Exec` line changed by hand is not overwritten. If only the comment line is missing (KDE removes comments when saving), “Disconnect” still takes the script out of the line. If “Disconnect” finds no menu entry to restore, the script stays. Without a menu entry this step is left out; system-wide entries are not touched.

After “Connect” and “Disconnect”, quit OpenCode Desktop completely and start it again. The script always starts the app. Without a key a message appears. If the background service `opencode-cli serve --service` still runs without the present key, the script ends it only when no other process of yours has “opencode” in its name or command line (the mount process of the AppImage does not count); otherwise it asks you to quit OpenCode completely (in terminals too). The cause can also be an unrelated program, such as an editor with a file whose name contains “opencode”.

Install Claude Code with `paru -S claude-code`. Anthropic does not support models other than Claude.

## Network

The app asks Hugging Face and the model servers itself, with TLS from Blood (AWS-LC, built into the program).

- TLS 1.3 only. Certificate and host name are checked against the certificates of the system; this cannot be switched off.
- Nothing goes out without TLS, except to 127.0.0.1.
- No proxy: `HTTPS_PROXY` and the settings of the system are not read.
- The app follows redirects only within the API of huggingface.co. The Hugging Face token only goes to huggingface.co, the API key only to the model server.
- A message is not sent a second time by itself, unless the server reports that it is still loading (HTTP 503).
- Resolving a name and setting up a connection cannot be interrupted. If the window is closed just then, ending the app can take until that step is done (20 seconds at most for the connection).

## Good to know

What costs money:

- **Every request to the server wakes it and costs money.** That holds for every chat message and for “Start”.
- Loading a model can take several minutes. Meanwhile the top shows how long it has been running and what an hour costs.
- “Start” asks `/health` again and again (about 5 seconds after the last answer each time) until the server is ready, for 15 minutes at most.
- **Closing the window does not stop the server.** If a “Stop” is under way, also of a single container, it is still carried out for the containers already known. A container that only appears afterwards is not stopped any more. The whole app is stopped too if that is still outstanding, if a start or a message was waiting at the time of “Stop”, if a cancelled or unanswered message could still wake the server (also within the 5 minutes after it) or if a container had already come back.
- A download running while you close is cancelled as with Ctrl-C, so that it also ends at Modal. Ending the app then takes up to five seconds. Files that are already complete may stay in the volume.
- Ctrl-C (likewise `kill` or closing the terminal) ends the app cleanly, like closing the window. With `kill -9` this cleanup does not happen.
- “Stop” ends the running containers. The app stays deployed on Modal and starts again at the next request.
- **If a container comes back, the whole app is stopped.** If a new container appears during a “Stop”, or within the 5 minutes after it within about 60 seconds of an accepted stop command (for example because requests are still waiting at Modal), the app runs `modal app stop`, with the id of the deployed app, else with its name. A single late wake-up is only ended with `modal container stop`; if another one comes after that, even later, `modal app stop` follows. The same happens if the stop commands for the containers only fail for 60 seconds. If containers still run afterwards, they are stopped one by one again. “Stop” also cancels a running deploy of this app, and a new deploy ends the 5 minutes. After that it says “Not deployed”, and “Deploy” brings the app back. If the command fails, the error is shown with the command to run yourself, and it is repeated. Containers whose owner was unclear never trigger this.
- If a container keeps running although Modal has accepted the stop command, the app repeats the command about every 10 seconds until no container is listed any more. After 2 minutes you can end that with “Stop waiting”; the server may then keep running and cost money. If you close the window before, the command is sent only once more.
- After “Stop”, every newly appearing container is stopped for 5 minutes, even if another client woke it (see above: if it comes again, the whole app). This only holds while the app runs, and ends as soon as you press “Start” or “Stop waiting” here or send a message.

Display:

- The status comes from `modal container list`, completed by the answers of the server and its log. “Unknown” means that the list could never be read yet.
- “Was woken” means that a request went out but no container is listed yet. So one may still start and cost money. The note ends when the container appears, with “Stop” or after 15 minutes.
- Unclear ownership means that containers run under the name of an app, but Modal does not say just now whether it is the server or a download. The status is then “Unknown”. “Stop” is noted and carried out once it is certain that it is the server; a download is never stopped. If you close the window before, nothing is stopped. By hand: `modal container stop <id>`.
- “Not deployed” means that `modal app list` shows no deployed app of the active model. “Deploy” then runs `modal deploy serve.py` in the data folder. The app notices a deploy in a terminal by itself within about 30 seconds. Until then it sends nothing to the server.
- “Cancel deploying” or closing the window ends a running deploy. A running server is not affected.
- If “Start” or a message fails, the reason is shown in a red box at the top of every page, and small in red on the page “Chat” (for a message, in the history itself).
- The cost of the session is an estimate: running time of the containers times hourly rate. Every container counts with the rate of the GPU the app was deployed with when it appeared; a change in the list does not alter that. The running time includes the time a container ran before the window was opened; containers that ended earlier are missing. The page “Status” says where the rate comes from.
- The credit left is calculated (free credit minus usage), because Modal offers no command for it.
- Modal's billing data may be delayed.
- GPU load is deliberately not shown.

Chat:

- The view stays at the newest text, also while the answer grows. Scrolled up with the mouse wheel it stays where you read; scrolled to the bottom or with “To the newest” it follows again, also when there is nothing further below the place you read (for example in a wider window). There is no scroll bar and no scrolling with the keyboard.
- Answers of the model are formatted as Markdown, also while they appear: headings, bold and italic, lists (also numbered and nested), quotes, code and code blocks, tables. A code block that is still open already counts as one, half-arrived marks are held back or, for code and bold, closed for the time being; single asterisks stay. Your messages, the reasoning and errors stay text as it arrives.
- Limits of the display: links cannot be clicked (the target is shown in grey after them, nothing is loaded, also no images), text cannot be selected or copied, code has no syntax colours and no background within a line, struck-through text is grey, quotes are indented and grey without a bar. Italic needs the font “Noto Sans”; without it the text stands upright. Colour emojis and Chinese, Japanese or Korean characters appear as empty boxes (`ui` has only one fallback font on Linux).
- Errors are small and red in the history.
- The answer appears as it is written. If the model thinks first, “Thinking …” with the waiting time is shown below.
- The reasoning is an extra and folded at first: “Show reasoning” opens it for this one answer, above the answer, “Hide reasoning” closes it again, also while the model is still thinking. It stays open until you close it or choose “New chat”. If the conversation does not fit into the window, the view stays where it is when opening and closing, and the text unfolds downwards; only for the answer being written that the view follows does it keep following. If only reasoning came and no answer, the bubble says “No answer received.” The reasoning is not sent along with later messages.
- Until the first character, the window shows how long it has been waiting. If the server is still loading the model (HTTP 503), the message is tried again about every 5 seconds, for 15 minutes at most. Every try is a request to the server.
- “Cancel” ends the request; what is there already stays. A message still waiting for the app list returns to the input field. “Cancel” does not stop the server.
- If the answer breaks off with an error, what has arrived stays, with the reason below. A request takes 15 minutes at most.
- Every message sends the whole conversation along. A long conversation can exceed the context limit (131072 tokens for `qwen4-35b`); the server then refuses the request. “New chat” starts over.
