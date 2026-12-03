# macOS tasks for a new Mac

`chezmoi apply` cannot do the tasks in this runbook. Do the tasks in the sequence that this runbook gives.

## Before the first `chezmoi apply`

1. Enter `xcode-select --install`.

2. Do not continue until the installer window shows that the installation is complete.

3. Enter this command to install Homebrew:

   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

4. Enter `eval "$(/opt/homebrew/bin/brew shellenv)"`.

5. In System Settings, sign in to your Apple Account.

6. Make sure that the KeePassXC database is at the path that `.chezmoi.toml.tmpl` gives.

7. Enter `brew install chezmoi`.

8. Enter `chezmoi init --apply webdavis`.

Note: iCloud Drive and the App Store use the Apple Account. iCloud Drive contains the KeePassXC database.

Note: chezmoi tells you to select the machine name and to enter the KeePassXC database password. Then chezmoi tells you
to enter your macOS password one time for the scripts that use `sudo`.

## After the first `chezmoi apply`

### Login shell

`chezmoi apply` sets Homebrew bash as the login shell. The terminal window that you used continues to use zsh. Open a
new terminal window.

### Privacy permissions

In System Settings > Privacy & Security, give these permissions:

| Permission       | App                         |
| ---------------- | --------------------------- |
| Full Disk Access | Ghostty, Karabiner-Elements |
| Accessibility    | Karabiner-Elements          |
| Input Monitoring | Karabiner-Elements          |

### OverSight notifications

OverSight sends its alerts only as notifications. If notifications are off, OverSight cannot tell you that the
microphone or the camera is on.

1. Enter `open -a OverSight`.
2. When macOS shows the notification prompt, click "Allow".
3. Open System Settings > Notifications > OverSight.
4. Make sure that "Allow notifications" is on.
5. Select the "Alerts" style.
6. Enter `pgrep -x -U "$(id -u)" OverSight`.
7. Make sure that the command shows a process ID.

Note: A notification in the "Alerts" style stays on the screen until you close it.

### LuLu system extension approval

1. Enter `open -a LuLu`.
2. Obey the instructions that LuLu shows.
3. Open System Settings > General > Login Items & Extensions > Network Extensions.
4. Set LuLu to on.
5. If macOS shows "System Extension Blocked", click "Allow".
6. When macOS shows "LuLu would like to Filter Network Content", click "Allow".
7. Enter `systemextensionsctl list`.
8. Make sure that the line for `com.objective-see.lulu.extension` shows `[activated enabled]`.

### LuLu rule creation

Make the rules in the LuLu Rules window. To open the window, click the LuLu menu bar icon. Then click "Rules".

1. Make an "Allow" rule for `/usr/local/bin/tailscaled`.
2. Enter `readlink -f ~/.hermes/hermes-agent/venv/bin/python`.
3. Make an "Allow" rule for the path that the command shows.
4. In `.chezmoidata/posture_controls.yaml`, set `enabled` to `true` for `lulu_extension`, `lulu_rule_tailscaled`, and
   `lulu_rule_hermes_gateway`.
5. Enter `just apply`.

If the `lulu_rule_hermes_gateway` control sends an alert, do steps 2 and 3 again. The path changes when you upgrade
Python.

Do not make an "Allow" rule for these programs, because many processes use them:

- `/usr/bin/curl`
- `/bin/bash`
- `/usr/bin/ssh`
- `node`
- `python3`

LuLu uses a rule for each process that uses the program.

Note: Homebrew, npm, nix, and gh have no rule, because their paths change when you upgrade them. LuLu shows a prompt
when one of them connects.

### LuLu preference changes

`.chezmoidata/macos_defaults.yaml` records six LuLu preferences. To change one of them, do these steps:

1. Click the LuLu menu bar icon. Then click "Preferences".
2. Change the preference.
3. In `.chezmoidata/macos_defaults.yaml`, change the `value` of the record to agree with the LuLu app.

Do not use `defaults write` to change a LuLu preference. LuLu writes its preference file from memory and removes your
change.

### SSH reload

`chezmoi apply` installs the sshd configuration file, `/etc/ssh/sshd_config.d/000-ssh-hardening.conf`. It does not start
sshd again. `posture ssh reload` starts sshd again and makes sure that SSH connects.

To start sshd again on a Mac that is not near you, do these steps:

1. Keep one SSH session open until a new SSH session connects.
2. Make sure that Screen Sharing through the tailnet operates correctly.
3. Enter `posture ssh reload`.
4. If Remote Login is off, enter `posture ssh verify` after you set Remote Login to on.

Note: If Remote Login is off, `posture ssh reload` does not start sshd.

If `posture ssh reload` shows an error, or a new SSH session cannot connect, do these steps:

1. Use the keyboard of the Mac, or use Screen Sharing through the tailnet.
2. Enter `posture ssh rollback`.
3. In System Settings > General > Sharing, set Remote Login to off.
4. Set Remote Login to on.

Note: `posture ssh rollback` removes the configuration file. Then sshd lets you connect with a password.

The configuration file lets SSH connect only through the tailnet or through loopback. To make sure of this, do these
steps on the Mac:

1. Enter `ssh "$USER@$(tailscale ip -4)" true`.
2. Make sure that the command shows no error.
3. Enter `ssh -o BatchMode=yes "$USER@$(ipconfig getifaddr en0)" true`.
4. Make sure that the output contains `Connection closed`.

If a phone Shortcut uses a local network address, change it to the tailnet address.

Note: Each change to the configuration file causes one file-integrity alert for that path.

### Tailscale

1. Enter `sudo tailscale up --accept-dns=true`.
2. In the Tailscale admin console, set "Disable Key Expiry" to on for this Mac.

Note: `chezmoi apply` shows a message about these steps until you complete them.

### Repository Git hooks

The hooks in the `.githooks/` directory of a repository do not operate until you set `hooks.trusted` for that clone. In
each clone that must use the hooks, enter `git config --local hooks.trusted true`.

## Checks

1. Enter `defaults read com.apple.dock mru-spaces`.
2. Make sure that the command shows `0`.
3. Enter `pgrep -x AeroSpace`.
4. Make sure that the command shows a process ID.
